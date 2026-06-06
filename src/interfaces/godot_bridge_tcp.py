from __future__ import annotations

import argparse
import socket
import sys
from typing import TextIO

from interfaces.godot_bridge import GodotBridge


def _make_text_streams(connection: socket.socket) -> tuple[TextIO, TextIO]:
    read_stream = connection.makefile("r", encoding="utf-8", newline="\n")
    write_stream = connection.makefile("w", encoding="utf-8", newline="\n")
    return read_stream, write_stream


def serve(host: str, port: int) -> None:
    """Écoute en boucle : une connexion Godot à la fois, protocole JSON lines."""
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind((host, port))
    server.listen(1)
    print(f"Queen bridge TCP en attente sur {host}:{port}", file=sys.stderr)

    try:
        while True:
            connection, address = server.accept()
            print(f"Client connecté: {address}", file=sys.stderr)

            read_stream, write_stream = _make_text_streams(connection)
            try:
                GodotBridge(output_stream=write_stream, input_stream=read_stream).serve_forever()
            except OSError as error:
                print(f"Connexion interrompue: {error}", file=sys.stderr)
            finally:
                for stream in (write_stream, read_stream):
                    try:
                        stream.close()
                    except OSError:
                        pass
                try:
                    connection.close()
                except OSError:
                    pass
                print(
                    "Client déconnecté — en attente d'une nouvelle connexion.",
                    file=sys.stderr,
                )
    finally:
        server.close()


def main() -> None:
    parser = argparse.ArgumentParser(description="Bridge Queen pour Godot via TCP.")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    serve(args.host, args.port)


if __name__ == "__main__":
    main()
