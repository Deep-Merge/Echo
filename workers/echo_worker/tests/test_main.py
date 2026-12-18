import json
import os
import subprocess
import sys

_BOOT = (
    "import runpy\n"
    "import echo_worker.methods as m\n"
    "orig = m.register_all\n"
    "def patched(server):\n"
    "    orig(server)\n"
    "    def noisy(ctx, params):\n"
    "        print('stray print from a library')\n"
    "        os_write = __import__('os').write\n"
    "        os_write(1, b'native code writing to fd 1' + bytes([10]))\n"
    "        return {'ok': True}\n"
    "    server.register('noisy', noisy)\n"
    "m.register_all = patched\n"
    "runpy.run_module('echo_worker', run_name='__main__')\n"
)


def test_subprocess_protocol_end_to_end(tmp_path):
    proc = subprocess.Popen(
        [sys.executable, "-c", _BOOT],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env={**os.environ, "ECHO_DATA_DIR": str(tmp_path)},
    )

    def ask(line: bytes) -> dict:
        proc.stdin.write(line + b"\n")
        proc.stdin.flush()
        return json.loads(proc.stdout.readline())

    try:
        ready = json.loads(proc.stdout.readline())
        assert ready["event"] == "ready" and ready["protocol"] == 1
        assert ask(b'{"id":"1","method":"ping"}')["result"]["pong"]
        assert ask(b'{"id":"2","method":"noisy"}') == {"id": "2", "result": {"ok": True}}
        proc.stdin.write(b'{"method":"shutdown"}\n')
        proc.stdin.flush()
        assert proc.wait(timeout=30) == 0
        rest = proc.stdout.read()
        assert rest == b""  # nothing but protocol messages on stdout
        err = proc.stderr.read()
        assert b"stray print from a library" in err and b"native code writing to fd 1" in err
    finally:
        proc.kill()


def test_stdin_eof_exits(tmp_path):
    proc = subprocess.run(
        [sys.executable, "-m", "echo_worker"],
        input=b"",
        capture_output=True,
        timeout=60,
        env={**os.environ, "ECHO_DATA_DIR": str(tmp_path)},
    )
    assert proc.returncode == 0
    assert json.loads(proc.stdout.splitlines()[0])["event"] == "ready"
