from __future__ import annotations

import json
import os
import queue
import threading
from typing import Any

import pytest

from echo_worker.server import Server


@pytest.fixture(autouse=True)
def isolated_data(tmp_path, monkeypatch):
    monkeypatch.setenv("ECHO_DATA_DIR", str(tmp_path / "data"))
    yield tmp_path / "data"


class _Sink:
    def __init__(self) -> None:
        self.lines: "queue.Queue[dict[str, Any]]" = queue.Queue()
        self._buf = b""

    def write(self, data: bytes) -> int:
        self._buf += data
        while b"\n" in self._buf:
            line, self._buf = self._buf.split(b"\n", 1)
            self.lines.put(json.loads(line))
        return len(data)

    def flush(self) -> None:
        pass


class Harness:
    """Runs a Server on a thread; send() writes a request, next() reads a reply."""

    def __init__(self, server_setup=None) -> None:
        r, w = os.pipe()
        self._w = os.fdopen(w, "wb", buffering=0)
        self.sink = _Sink()
        self.server = Server(os.fdopen(r, "rb"), self.sink)
        if server_setup:
            server_setup(self.server)
        self.thread = threading.Thread(target=self.server.serve, daemon=True)
        self.thread.start()

    def send(self, message: dict[str, Any] | str) -> None:
        text = message if isinstance(message, str) else json.dumps(message)
        self._w.write(text.encode() + b"\n")

    def next(self, timeout: float = 5.0) -> dict[str, Any]:
        return self.sink.lines.get(timeout=timeout)

    def until(self, pred, timeout: float = 5.0) -> dict[str, Any]:
        while True:
            msg = self.next(timeout)
            if pred(msg):
                return msg

    def close(self) -> None:
        try:
            self._w.close()
        except OSError:
            pass
        self.thread.join(timeout=5)


@pytest.fixture
def harness_factory():
    made: list[Harness] = []

    def make(setup=None) -> Harness:
        h = Harness(setup)
        made.append(h)
        assert h.next()["event"] == "ready"
        return h

    yield make
    for h in made:
        h.close()
