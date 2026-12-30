import socket, sys, time
port = int(sys.argv[1])
first = socket.create_connection(("127.0.0.1", port))
first.sendall(b"GET / HTTP/1.1\r\nhost: x\r\n\r\n")
print("first response:", first.recv(1000)[:15])
socks = []
for i in range(int(sys.argv[2])):
    try:
        s = socket.create_connection(("127.0.0.1", port), timeout=2)
        socks.append(s)
    except Exception as e:
        print("connect", i, "failed:", e); break
time.sleep(2)
try:
    first.sendall(b"GET / HTTP/1.1\r\nhost: x\r\n\r\n")
    print("first after flood:", first.recv(1000)[:15])
except Exception as e:
    print("first after flood error:", e)
try:
    s = socket.create_connection(("127.0.0.1", port), timeout=2)
    s.sendall(b"GET / HTTP/1.1\r\nhost: x\r\n\r\n")
    print("new conn after flood:", s.recv(1000)[:15])
except Exception as e:
    print("new conn after flood error:", e)
