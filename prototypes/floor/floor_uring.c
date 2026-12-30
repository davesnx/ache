#include "common.h"
#include <linux/io_uring.h>
#include <sys/mman.h>
#include <sys/syscall.h>

#define ENTRIES 4096
#define RBUF 16384

static unsigned *sq_head, *sq_tail, *sq_mask, *sq_array;
static unsigned *cq_head, *cq_tail, *cq_mask;
static struct io_uring_sqe *sqes;
static struct io_uring_cqe *cqes;
static unsigned sq_local_tail, to_submit;
static int ring;
static char *bufs[MAXFD];
static int pend[MAXFD];

enum { OP_ACCEPT = 1, OP_RECV = 2, OP_SEND = 3 };
#define UD(op, fd) (((unsigned long long)(op) << 32) | (unsigned)(fd))

static int enter(unsigned submit, unsigned wait, unsigned flags) {
  return syscall(__NR_io_uring_enter, ring, submit, wait, flags, NULL, 0);
}

static struct io_uring_sqe *get_sqe(void) {
  unsigned head = __atomic_load_n(sq_head, __ATOMIC_ACQUIRE);
  if (sq_local_tail - head >= ENTRIES) {
    __atomic_store_n(sq_tail, sq_local_tail, __ATOMIC_RELEASE);
    enter(to_submit, 0, 0);
    to_submit = 0;
  }
  unsigned idx = sq_local_tail & *sq_mask;
  sq_array[idx] = idx;
  sq_local_tail++;
  to_submit++;
  struct io_uring_sqe *s = &sqes[idx];
  memset(s, 0, sizeof *s);
  return s;
}

static void prep_recv(int fd) {
  struct io_uring_sqe *s = get_sqe();
  s->opcode = IORING_OP_RECV;
  s->fd = fd;
  s->addr = (unsigned long)bufs[fd];
  s->len = RBUF;
  s->user_data = UD(OP_RECV, fd);
}

static void prep_send(int fd, int len, int link) {
  struct io_uring_sqe *s = get_sqe();
  s->opcode = IORING_OP_SEND;
  s->fd = fd;
  s->addr = (unsigned long)out_tmpl;
  s->len = len;
  s->flags = link ? IOSQE_IO_LINK : 0;
  s->user_data = UD(OP_SEND, fd);
}

static void prep_accept(int lfd) {
  struct io_uring_sqe *s = get_sqe();
  s->opcode = IORING_OP_ACCEPT;
  s->fd = lfd;
  s->ioprio = IORING_ACCEPT_MULTISHOT;
  s->user_data = UD(OP_ACCEPT, lfd);
}

int main(int argc, char **argv) {
  int port = port_arg(argc, argv);
  int lfd = listen_on(port);
  struct io_uring_params p = {0};
  p.flags = IORING_SETUP_SINGLE_ISSUER | IORING_SETUP_DEFER_TASKRUN |
            IORING_SETUP_COOP_TASKRUN | IORING_SETUP_CQSIZE;
  p.cq_entries = 4 * ENTRIES;
  ring = syscall(__NR_io_uring_setup, ENTRIES, &p);
  if (ring < 0) { perror("io_uring_setup"); return 1; }
  size_t sqsz = p.sq_off.array + p.sq_entries * sizeof(unsigned);
  size_t cqsz = p.cq_off.cqes + p.cq_entries * sizeof(struct io_uring_cqe);
  if (cqsz > sqsz) sqsz = cqsz;
  char *sq = mmap(0, sqsz, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_POPULATE,
                  ring, IORING_OFF_SQ_RING);
  char *cq = sq; /* IORING_FEAT_SINGLE_MMAP on 6.12 */
  sqes = mmap(0, p.sq_entries * sizeof(struct io_uring_sqe),
              PROT_READ | PROT_WRITE, MAP_SHARED | MAP_POPULATE, ring,
              IORING_OFF_SQES);
  sq_head = (void *)(sq + p.sq_off.head);
  sq_tail = (void *)(sq + p.sq_off.tail);
  sq_mask = (void *)(sq + p.sq_off.ring_mask);
  sq_array = (void *)(sq + p.sq_off.array);
  cq_head = (void *)(cq + p.cq_off.head);
  cq_tail = (void *)(cq + p.cq_off.tail);
  cq_mask = (void *)(cq + p.cq_off.ring_mask);
  cqes = (void *)(cq + p.cq_off.cqes);
  sq_local_tail = *sq_tail;

  refresh_date();
  prep_accept(lfd);
  for (;;) {
    __atomic_store_n(sq_tail, sq_local_tail, __ATOMIC_RELEASE);
    int r = enter(to_submit, 1, IORING_ENTER_GETEVENTS);
    if (r < 0 && errno != EINTR) { perror("enter"); return 1; }
    to_submit = 0;
    refresh_date();
    unsigned head = *cq_head;
    unsigned tail = __atomic_load_n(cq_tail, __ATOMIC_ACQUIRE);
    for (; head != tail; head++) {
      struct io_uring_cqe *c = &cqes[head & *cq_mask];
      int op = c->user_data >> 32, fd = (int)(unsigned)c->user_data;
      int res = c->res;
      if (op == OP_ACCEPT) {
        if (res >= 0) {
          int one = 1;
          setsockopt(res, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one);
          if (!bufs[res]) bufs[res] = malloc(RBUF);
          pend[res] = 0;
          prep_recv(res);
        }
        if (!(c->flags & IORING_CQE_F_MORE)) prep_accept(lfd);
      } else if (op == OP_RECV) {
        if (res <= 0) { close(fd); continue; }
        int k = count_heads(bufs[fd], res, &pend[fd]);
        served += k;
        /* depth <= ~140 fits one send of out_tmpl */
        if (k > 0) prep_send(fd, k * resp_len, 1);
        prep_recv(fd);
      } else if (op == OP_SEND) {
        if (res < 0 && res != -ECANCELED) shutdown(fd, SHUT_RDWR);
      }
    }
    __atomic_store_n(cq_head, head, __ATOMIC_RELEASE);
  }
}
