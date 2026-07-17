#!/usr/bin/env python3
"""GrayWire tiny TCP banner service.

Listens on a port and, on every connection, sends a fixed message then closes.
Used by two levels:
  * Level 03  -> a hidden listening service you find with `ss` and read with `nc`.
  * Level 07  -> a service whose banner is captured by `nmap -sV`.

Usage: banner_service.py <port> <message...>
"""
import socket
import sys
import threading


def serve(port: int, message: bytes) -> None:
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("0.0.0.0", port))
    srv.listen(16)
    while True:
        try:
            conn, _ = srv.accept()
        except OSError:
            continue
        threading.Thread(target=_handle, args=(conn, message), daemon=True).start()


def _handle(conn: socket.socket, message: bytes) -> None:
    try:
        conn.sendall(message)
    except OSError:
        pass
    finally:
        try:
            conn.close()
        except OSError:
            pass


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit("usage: banner_service.py <port> <message...>")
    serve(int(sys.argv[1]), (" ".join(sys.argv[2:]) + "\n").encode())
