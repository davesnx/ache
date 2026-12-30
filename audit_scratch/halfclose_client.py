import socket, sys, time
port = int(sys.argv[1]); SIZE = 16*1024*1024
def body_len(raw, chunked):
    if not chunked: return len(raw)
    n = 0; i = 0
    while True:
        j = raw.find(b"\r\n", i)
        if j < 0: return n
        sz = int(raw[i:j].split(b";")[0], 16)
        if sz == 0: return n
        if j + 2 + sz > len(raw): return n + (len(raw) - j - 2)
        n += sz; i = j + 2 + sz + 2
for target in ["/string", "/stream", "/chunked"]:
    for name, req in [("keep-alive", "GET %s HTTP/1.1\r\nHost: a\r\n\r\n"),
                      ("connection: close", "GET %s HTTP/1.1\r\nHost: a\r\nconnection: close\r\n\r\n"),
                      ("HTTP/1.0", "GET %s HTTP/1.0\r\n\r\n")]:
        s = socket.create_connection(("127.0.0.1", port))
        s.sendall((req % target).encode()); s.shutdown(socket.SHUT_WR); time.sleep(0.5)
        s.settimeout(10); data = b""; end = "EOF"
        try:
            while True:
                b = s.recv(1 << 20)
                if not b: break
                data += b
        except socket.timeout: end = "timeout"
        except ConnectionResetError: end = "RST"
        h, _, raw = data.partition(b"\r\n\r\n")
        status = h.split(b"\r\n")[0].decode() if h else "-"
        chunked = b"chunked" in h.lower()
        n = body_len(raw, chunked)
        print("%-9s %-18s %-24s body=%9d %s %s" % (target, name, status, n, "FULL" if n == SIZE else "SHORT", end))
        s.close()
