import hashlib
import http.server
import threading

import pytest

from echo_worker import models
from echo_worker.protocol import Cancelled, ErrorCode, WorkerError

BIG = bytes((i * 7919) % 251 for i in range(3 * (1 << 20) + 12345))
SMALL = b'{"hello": "world"}\n'


def _git_oid(data: bytes) -> str:
    return hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()


class _Handler(http.server.BaseHTTPRequestHandler):
    files: dict[str, bytes] = {}
    fail_after: dict[str, int] = {}  # path -> drop the connection after this many bytes, once
    honor_range = True
    requests: list[tuple[str, str | None]] = []

    def log_message(self, *args):
        pass

    def do_GET(self):
        path = self.path.split("/resolve/", 1)[1].split("/", 1)[1]
        self.requests.append((path, self.headers.get("Range")))
        data = self.files.get(path)
        if data is None:
            self.send_error(404)
            return
        start = 0
        rng = self.headers.get("Range")
        if rng and self.honor_range:
            start = int(rng.split("=")[1].split("-")[0])
            self.send_response(206)
            self.send_header("Content-Range", f"bytes {start}-{len(data) - 1}/{len(data)}")
        else:
            self.send_response(200)
        body = data[start:]
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        cut = self.fail_after.pop(path, None)
        if cut is not None:
            self.wfile.write(body[:cut])
            self.wfile.flush()
            self.connection.shutdown(2)
            return
        self.wfile.write(body)


@pytest.fixture
def hub(monkeypatch):
    _Handler.files = {"big.bin": BIG, "conf/small.json": SMALL}
    _Handler.fail_after = {}
    _Handler.honor_range = True
    _Handler.requests = []
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), _Handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    monkeypatch.setenv("ECHO_HF_ENDPOINT", f"http://127.0.0.1:{srv.server_address[1]}")
    monkeypatch.setattr(models, "time", type("T", (), {"sleep": staticmethod(lambda s: None)}))
    yield _Handler
    srv.shutdown()


def _spec(big_hash=None, small_oid=None):
    return models.ModelSpec(
        id="test-model",
        repo="org/test",
        revision="abc123",
        files=(
            models.ModelFile("big.bin", len(BIG), sha256=big_hash or hashlib.sha256(BIG).hexdigest()),
            models.ModelFile("conf/small.json", len(SMALL), git_oid=small_oid or _git_oid(SMALL)),
        ),
        license="MIT",
        purpose="Testing",
    )


def test_registry_is_pinned():
    for spec in models.REGISTRY.values():
        assert len(spec.revision) == 40
        for f in spec.files:
            assert f.size > 0 and (f.sha256 or f.git_oid)
            assert len(f.sha256 or "") in (0, 64) and len(f.git_oid or "") in (0, 40)


def test_download_verifies_and_reports(hub):
    spec = _spec()
    assert models.status(spec)["state"] == "missing"
    seen = []
    result = models.download(spec, progress=lambda d, t: seen.append((d, t)))
    assert result["state"] == "installed" and result["bytes"] == spec.size
    assert spec.path("big.bin").read_bytes() == BIG
    assert spec.path("conf/small.json").read_bytes() == SMALL
    assert seen[-1] == (spec.size, spec.size)
    assert all(a[0] <= b[0] for a, b in zip(seen, seen[1:]))
    assert not list(spec.directory.rglob("*.part"))
    # Already installed: nothing is fetched again.
    hub.requests.clear()
    models.download(spec)
    assert hub.requests == []


def test_interrupted_download_resumes_with_range(hub):
    spec = _spec()
    hub.fail_after["big.bin"] = 1_500_000
    models.download(spec)
    ranges = [r for p, r in hub.requests if p == "big.bin"]
    assert ranges[0] is None and ranges[1] == "bytes=1500000-"
    assert spec.path("big.bin").read_bytes() == BIG


def test_partial_file_from_earlier_run_resumes(hub):
    spec = _spec()
    part = spec.path("big.bin").with_name("big.bin.part")
    part.parent.mkdir(parents=True)
    part.write_bytes(BIG[:1000])
    st = models.status(spec)
    assert st["state"] == "partial" and st["bytes"] == 1000
    models.download(spec)
    assert ("big.bin", "bytes=1000-") in hub.requests
    assert spec.path("big.bin").read_bytes() == BIG


def test_server_ignoring_range_restarts_cleanly(hub):
    spec = _spec()
    hub.honor_range = False
    part = spec.path("big.bin").with_name("big.bin.part")
    part.parent.mkdir(parents=True)
    part.write_bytes(BIG[:1000])
    models.download(spec)
    assert spec.path("big.bin").read_bytes() == BIG


def test_checksum_mismatch_is_rejected_and_part_removed(hub):
    spec = _spec(big_hash="0" * 64)
    with pytest.raises(WorkerError) as e:
        models.download(spec)
    assert e.value.code == ErrorCode.CHECKSUM and e.value.hint
    assert not spec.path("big.bin").exists()
    assert not spec.path("big.bin").with_name("big.bin.part").exists()


def test_git_oid_mismatch_is_rejected(hub):
    spec = _spec(small_oid="1" * 40)
    with pytest.raises(WorkerError) as e:
        models.download(spec)
    assert e.value.code == ErrorCode.CHECKSUM


def test_missing_file_is_a_network_error_with_hint(hub):
    del hub.files["conf/small.json"]
    with pytest.raises(WorkerError) as e:
        models.download(_spec())
    assert e.value.code == ErrorCode.NETWORK and "404" in e.value.message


def test_cancel_keeps_the_partial_file(hub):
    spec = _spec()
    calls = {"n": 0}

    def cancelled():
        calls["n"] += 1
        return calls["n"] > 2

    with pytest.raises(Cancelled):
        models.download(spec, cancelled=cancelled)
    assert models.status(spec)["state"] == "partial"


def test_require_names_the_model_and_size():
    with pytest.raises(WorkerError) as e:
        models.require("whisper-small.en")
    assert e.value.code == ErrorCode.MODEL_MISSING and "486 MB" in e.value.hint


def test_download_method_over_the_protocol(hub, harness_factory, monkeypatch):
    from echo_worker.methods import register_all

    spec = _spec()
    monkeypatch.setitem(models.REGISTRY, spec.id, spec)
    h = harness_factory(register_all)
    h.send({"id": "l", "method": "models.list"})
    listed = {m["id"]: m for m in h.next()["result"]["models"]}
    assert listed["test-model"]["state"] == "missing" and "whisper-small.en" in listed
    h.send({"id": "d", "method": "models.download", "params": {"model": "test-model"}})
    progress = []
    while True:
        m = h.next()
        if m.get("event") == "progress":
            progress.append(m)
            continue
        break
    assert m["id"] == "d" and m["result"]["state"] == "installed"
    assert progress and progress[-1]["fraction"] == 1.0 and progress[-1]["model"] == "test-model"
    h.send({"id": "bad", "method": "models.download", "params": {}})
    assert h.next()["error"]["code"] == ErrorCode.BAD_REQUEST
