"""`python -m echo_worker`: serve the protocol on stdin/stdout."""

from __future__ import annotations

import os
import sys


def _claim_stdout():
    """Keep the real stdout for protocol messages only.

    Libraries (and native code under them) sometimes print. Anything written to
    fd 1 or sys.stdout after this goes to stderr, which the host logs.
    """
    protocol_fd = os.dup(1)
    os.dup2(2, 1)
    sys.stdout = sys.stderr
    return os.fdopen(protocol_fd, "wb", buffering=0)


def main() -> int:
    out = _claim_stdout()
    inp = sys.stdin.buffer

    from .methods import register_all
    from .server import Server

    server = Server(inp, out)
    register_all(server)
    server.serve()
    return 0


if __name__ == "__main__":
    sys.exit(main())
