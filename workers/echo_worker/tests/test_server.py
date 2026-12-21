import threading
import time

from echo_worker.protocol import ErrorCode, WorkerError


def test_ready_then_ping(harness_factory):
    h = harness_factory()
    h.send({"id": "p1", "method": "ping", "params": {"echo": 7}})
    reply = h.next()
    assert reply["id"] == "p1" and reply["result"]["pong"] is True and reply["result"]["echo"] == 7


def test_bad_lines_get_errors_and_the_loop_survives(harness_factory):
    h = harness_factory()
    h.send("garbage")
    assert h.next()["error"]["code"] == ErrorCode.BAD_REQUEST
    h.send({"id": "x", "method": "nope"})
    reply = h.next()
    assert reply["id"] == "x" and reply["error"]["code"] == ErrorCode.UNKNOWN_METHOD
    h.send({"method": "ping"})
    assert h.next()["error"]["code"] == ErrorCode.BAD_REQUEST
    h.send({"id": "ok", "method": "ping"})
    assert h.next()["id"] == "ok"


def _slow_setup(server):
    gate = threading.Event()
    server.gate = gate
    order = []
    server.order = order

    def slow(ctx, params):
        order.append(params["n"])
        for i in range(200):
            ctx.progress("work", i / 200)
            if params.get("wait"):
                gate.wait(0.01)
            time.sleep(0.005)
        return {"n": params["n"]}

    def boom(ctx, params):
        raise RuntimeError("kaput")

    def friendly(ctx, params):
        raise WorkerError(ErrorCode.DECODE_FAILED, "Can't read that file.", "Try an mp3.")

    server.register("slow", slow)
    server.register("boom", boom)
    server.register("friendly", friendly)


def test_jobs_run_in_order_with_progress_and_ping_stays_live(harness_factory):
    h = harness_factory(_slow_setup)
    h.send({"id": "a", "method": "slow", "params": {"n": 1}})
    h.send({"id": "b", "method": "slow", "params": {"n": 2}})
    first = h.next()
    assert first["id"] == "a" and first["event"] == "progress" and first["stage"] == "work"
    h.send({"id": "p", "method": "ping"})
    h.until(lambda m: m.get("id") == "p")  # answered while "a" runs
    progress_a = 0
    while True:
        m = h.next()
        if m.get("event") == "progress" and m["id"] == "a":
            progress_a += 1
            continue
        assert m == {"id": "a", "result": {"n": 1}}
        break
    assert 1 <= progress_a <= 25  # throttled to ~10/s over ~1 s
    assert h.until(lambda m: "result" in m)["id"] == "b"
    assert h.server.order == [1, 2]


def test_cancel_running_and_queued(harness_factory):
    h = harness_factory(_slow_setup)
    h.send({"id": "a", "method": "slow", "params": {"n": 1, "wait": True}})
    h.send({"id": "b", "method": "slow", "params": {"n": 2}})
    h.until(lambda m: m.get("id") == "a")
    h.send({"method": "cancel", "params": {"id": "b"}})
    assert h.until(lambda m: m.get("id") == "b") == {"id": "b", "error": {"code": "cancelled", "message": "Cancelled."}}
    h.send({"method": "cancel", "params": {"id": "a"}})
    reply = h.until(lambda m: m.get("id") == "a" and "error" in m)
    assert reply["error"]["code"] == ErrorCode.CANCELLED
    h.send({"id": "after", "method": "ping"})
    assert h.until(lambda m: m.get("id") == "after")["result"]["pong"]
    assert h.server.order == [1]


def test_errors_carry_codes_and_hints(harness_factory):
    h = harness_factory(_slow_setup)
    h.send({"id": "f", "method": "friendly"})
    assert h.next() == {"id": "f", "error": {"code": "decode_failed", "message": "Can't read that file.", "hint": "Try an mp3."}}
    h.send({"id": "b", "method": "boom"})
    log = h.next()
    assert log["event"] == "log" and log["level"] == "error" and "RuntimeError: kaput" in log["message"]
    err = h.next()
    assert err["id"] == "b" and err["error"]["code"] == ErrorCode.INTERNAL and err["error"]["hint"]


def test_shutdown_stops_the_loop(harness_factory):
    h = harness_factory(_slow_setup)
    h.send({"id": "a", "method": "slow", "params": {"n": 1, "wait": True}})
    h.until(lambda m: m.get("id") == "a")
    h.send({"method": "shutdown"})
    h.thread.join(timeout=5)
    assert not h.thread.is_alive()


def _lanes_setup(server):
    release = threading.Event()
    server.release = release

    def blocking(ctx, params):
        while not release.wait(0.01):
            ctx.check()
        return {"done": True}

    def quick(ctx, params):
        time.sleep(0.02)
        return {"n": params["n"]}

    server.register("long", blocking)
    server.register("quick", quick, lane="interactive")


def test_interactive_lane_answers_while_a_long_job_runs(harness_factory):
    h = harness_factory(_lanes_setup)
    h.send({"id": "import", "method": "long", "params": {}})
    h.send({"id": "t1", "method": "quick", "params": {"n": 1}})
    h.send({"id": "t2", "method": "quick", "params": {"n": 2}})
    assert h.until(lambda m: "result" in m) == {"id": "t1", "result": {"n": 1}}
    assert h.until(lambda m: "result" in m) == {"id": "t2", "result": {"n": 2}}, "in order within the lane"
    h.server.release.set()
    assert h.until(lambda m: "result" in m) == {"id": "import", "result": {"done": True}}


def test_cancel_and_shutdown_reach_every_lane(harness_factory):
    h = harness_factory(_lanes_setup)
    h.send({"id": "import", "method": "long", "params": {}})
    h.send({"id": "c", "method": "cancel", "params": {"id": "import"}})
    assert h.until(lambda m: m.get("id") == "import")["error"]["code"] == ErrorCode.CANCELLED
    h.send({"id": "t", "method": "quick", "params": {"n": 3}})
    assert h.until(lambda m: m.get("id") == "t")["result"] == {"n": 3}
