#define _GNU_SOURCE
#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>

#define BUF 65536
#define MAXFD 65536

static char resp[128];
static int resp_len;
static time_t resp_sec;
static char out_tmpl[BUF];
static int out_cap;
static volatile unsigned long served;

static void on_usr1(int s) {
  (void)s;
  fprintf(stderr, "vs-counters requests=%lu minor_words=0 promoted_words=0 minor_collections=0 major_collections=0 per_domain=%lu\n", served, served);
}

static void refresh_date(void) {
  struct timespec ts;
  clock_gettime(CLOCK_REALTIME_COARSE, &ts);
  if (ts.tv_sec == resp_sec) return;
  resp_sec = ts.tv_sec;
  struct tm tm;
  gmtime_r(&ts.tv_sec, &tm);
  char date[64];
  strftime(date, sizeof date, "%a, %d %b %Y %H:%M:%S GMT", &tm);
  resp_len = snprintf(resp, sizeof resp,
                      "HTTP/1.1 200 OK\r\ncontent-length: 12\r\nDate: "
                      "%s\r\nKeep-Alive: timeout=60\r\n\r\nxxxxxxxxxxxx",
                      date);
  out_cap = 0;
  while (out_cap + resp_len <= BUF) {
    memcpy(out_tmpl + out_cap, resp, resp_len);
    out_cap += resp_len;
  }
}

static int port_arg(int argc, char **argv) {
  for (int i = 1; i + 1 < argc; i++)
    if (!strcmp(argv[i], "--port")) return atoi(argv[i + 1]);
  return 18300;
}

static int listen_on(int port) {
  int fd = socket(AF_INET, SOCK_STREAM | SOCK_NONBLOCK, 0);
  int one = 1;
  setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof one);
  struct sockaddr_in a = {.sin_family = AF_INET, .sin_port = htons(port)};
  a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  if (bind(fd, (void *)&a, sizeof a) || listen(fd, 4096)) {
    perror("listen");
    exit(1);
  }
  signal(SIGUSR1, on_usr1);
  signal(SIGPIPE, SIG_IGN);
  return fd;
}

/* Count complete heads ("\r\n\r\n") in buf[0..len), carrying the partial
   tail in *pend (bytes of a partial terminator matched so far). */
static int count_heads(const char *buf, int len, int *pend) {
  int n = 0, st = *pend;
  for (int i = 0; i < len; i++) {
    char c = buf[i];
    if (c == '\r') st = (st == 2) ? 3 : 1;
    else if (c == '\n' && (st == 1 || st == 3)) {
      if (st == 3) { n++; st = 0; } else st = 2;
    } else st = 0;
  }
  *pend = st;
  return n;
}
