#include "common.h"
#include <sys/epoll.h>

static char inbuf[BUF];
static int pend[MAXFD];

int main(int argc, char **argv) {
  int port = port_arg(argc, argv);
  int lfd = listen_on(port);
  int ep = epoll_create1(0);
  struct epoll_event ev = {.events = EPOLLIN, .data.fd = lfd};
  epoll_ctl(ep, EPOLL_CTL_ADD, lfd, &ev);
  struct epoll_event evs[256];
  refresh_date();
  for (;;) {
    int n = epoll_wait(ep, evs, 256, -1);
    refresh_date();
    for (int i = 0; i < n; i++) {
      int fd = evs[i].data.fd;
      if (fd == lfd) {
        int c;
        while ((c = accept4(lfd, NULL, NULL, SOCK_NONBLOCK)) >= 0) {
          int one = 1;
          setsockopt(c, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one);
          pend[c] = 0;
          struct epoll_event e = {.events = EPOLLIN, .data.fd = c};
          epoll_ctl(ep, EPOLL_CTL_ADD, c, &e);
        }
        continue;
      }
      ssize_t r = read(fd, inbuf, BUF);
      if (r <= 0) {
        if (r < 0 && errno == EAGAIN) continue;
        close(fd);
        continue;
      }
      int k = count_heads(inbuf, r, &pend[fd]);
      if (k == 0) continue;
      served += k;
      /* One write per read; loopback buffers are large enough that a short
         write does not happen at these sizes. */
      while (k > 0) {
        int m = k < out_cap / resp_len ? k : out_cap / resp_len;
        ssize_t w = write(fd, out_tmpl, (size_t)m * resp_len);
        if (w != (ssize_t)m * resp_len) { close(fd); break; }
        k -= m;
      }
    }
  }
}
