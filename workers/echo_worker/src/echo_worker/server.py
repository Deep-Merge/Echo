"""The request loop: stdin on the main thread, one job thread for real work."""

from __future__ import annotations

import collections
import threading
import time
import traceback
from dataclasses import dataclass, field
from typing import Any, BinaryIO, Callable

from . import PROTOCOL_VERSION, __version__
from .protocol import Cancelled, ErrorCode, WorkerError, decode, encode

Handler = Callable[["JobContext", dict[str, Any]], dict[str, Any]]

_PROGRESS_INTERVAL_S = 0.1


class JobContext:
    """What a handler gets: progress reporting and cancellation."""

    def __init__(self, server: "Server", request_id: str):
        self._server = server
        self.request_id = request_id
        self.cancel_event = threading.Event()
        self._last_stage: str | None = None
        self._last_sent = 0.0

    @property
    def cancelled(self) -> bool:
        return self.cancel_event.is_set()

    def check(self) -> None:
        if self.cancel_event.is_set():
            raise Cancelled()

    def progress(self, stage: str, fraction: float | None = None, message: str | None = None, **extra: Any) -> None:
        """Report progress; throttled to 10/s within a stage. Raises if cancelled."""
        self.check()
        now = time.monotonic()
        final = fraction is not None and fraction >= 1.0
        if stage == self._last_stage and not final and now - self._last_sent < _PROGRESS_INTERVAL_S:
            return
        self._last_stage, self._last_sent = stage, now
        msg: dict[str, Any] = {"id": self.request_id, "event": "progress", "stage": stage}
        if fraction is not None:
            msg["fraction"] = round(max(0.0, min(1.0, fraction)), 4)
        if message:
            msg["message"] = message
        msg.update(extra)
        self._server.send(msg)

    def log(self, level: str, message: str) -> None:
        self._server.send({"event": "log", "level": level, "message": message, "id": self.request_id})


@dataclass
class _Job:
    request_id: str
    method: str
    params: dict[str, Any]
    context: JobContext
    queued_at: float = field(default_factory=time.monotonic)


class Server:
    def __init__(self, inp: BinaryIO, out: BinaryIO):
        self._in = inp
        self._out = out
        self._write_lock = threading.Lock()
        self._handlers: dict[str, Handler] = {}
        self._inline: set[str] = set()
        # One thread per lane, jobs in order within a lane. "job" runs long
        # imports; "interactive" answers the Studio while an import runs.
        self._lane_of: dict[str, str] = {}
        self._queues: dict[str, collections.deque[_Job]] = {"job": collections.deque()}
        self._current: dict[str, _Job | None] = {"job": None}
        self._queue_cv = threading.Condition()
        self._stopping = False
        self.register("ping", _ping, inline=True)

    # -- registration --------------------------------------------------------

    def register(self, method: str, handler: Handler, *, inline: bool = False, lane: str = "job") -> None:
        """Inline handlers run on the reader thread and must be quick; others
        run in order on their lane's thread."""
        self._handlers[method] = handler
        if inline:
            self._inline.add(method)
            return
        self._lane_of[method] = lane
        self._queues.setdefault(lane, collections.deque())
        self._current.setdefault(lane, None)

    # -- output --------------------------------------------------------------

    def send(self, message: dict[str, Any]) -> None:
        data = encode(message)
        with self._write_lock:
            try:
                self._out.write(data)
                self._out.flush()
            except (BrokenPipeError, OSError, ValueError):
                # Host is gone; nothing useful left to do.
                self._stopping = True

    def _reply_error(self, request_id: Any, err: WorkerError) -> None:
        msg: dict[str, Any] = {"error": err.to_json()}
        if request_id is not None:
            msg["id"] = request_id
        self.send(msg)

    # -- main loop -----------------------------------------------------------

    def serve(self) -> None:
        workers = [
            threading.Thread(target=self._job_loop, args=(lane,), name=f"echo-{lane}", daemon=True) for lane in self._queues
        ]
        for w in workers:
            w.start()
        self.send({"event": "ready", "version": __version__, "protocol": PROTOCOL_VERSION})
        try:
            for raw in self._in:
                if self._stopping:
                    break
                line = raw.strip()
                if not line:
                    continue
                self._handle_line(line)
                if self._stopping:
                    break
        finally:
            # stdin closed or shutdown: cancel everything and let the job thread go.
            self._stop()
            for w in workers:
                w.join(timeout=5)

    def _handle_line(self, line: bytes) -> None:
        request_id: Any = None
        try:
            msg = decode(line)
            request_id = msg.get("id")
            method = msg["method"]
            params = msg["params"]
            if method == "shutdown":
                self._stopping = True
                return
            if method == "cancel":
                self._cancel(params.get("id"))
                return
            if request_id is None or not isinstance(request_id, (str, int)):
                raise WorkerError(ErrorCode.BAD_REQUEST, f"`{method}` needs an `id`.")
            handler = self._handlers.get(method)
            if handler is None:
                raise WorkerError(ErrorCode.UNKNOWN_METHOD, f"Unknown method `{method}`.")
            if method in self._inline:
                self._run(request_id, handler, params, JobContext(self, request_id))
                return
            job = _Job(request_id, method, params, JobContext(self, request_id))
            with self._queue_cv:
                self._queues[self._lane_of.get(method, "job")].append(job)
                self._queue_cv.notify_all()
        except WorkerError as e:
            self._reply_error(request_id, e)

    def _cancel(self, request_id: Any) -> None:
        with self._queue_cv:
            for current in self._current.values():
                if current is not None and current.request_id == request_id:
                    current.context.cancel_event.set()
                    return
            for queue in self._queues.values():
                for job in list(queue):
                    if job.request_id == request_id:
                        queue.remove(job)
                        self._reply_error(request_id, Cancelled())
                        return

    def _stop(self) -> None:
        with self._queue_cv:
            self._stopping = True
            for current in self._current.values():
                if current is not None:
                    current.context.cancel_event.set()
            for queue in self._queues.values():
                for job in queue:
                    self._reply_error(job.request_id, Cancelled())
                queue.clear()
            self._queue_cv.notify_all()

    def _job_loop(self, lane: str) -> None:
        queue = self._queues[lane]
        while True:
            with self._queue_cv:
                while not queue and not self._stopping:
                    self._queue_cv.wait()
                if self._stopping:
                    return
                job = queue.popleft()
                self._current[lane] = job
            try:
                self._run(job.request_id, self._handlers[job.method], job.params, job.context)
            finally:
                with self._queue_cv:
                    self._current[lane] = None

    def _run(self, request_id: Any, handler: Handler, params: dict[str, Any], ctx: JobContext) -> None:
        try:
            result = handler(ctx, params)
            ctx.check()
            self.send({"id": request_id, "result": result if result is not None else {}})
        except WorkerError as e:
            self._reply_error(request_id, e)
        except Exception as e:  # noqa: BLE001 - every failure must reach the host
            detail = "".join(traceback.format_exception(e)).rstrip()
            self.send({"event": "log", "level": "error", "message": detail, "id": request_id})
            self._reply_error(
                request_id,
                WorkerError(ErrorCode.INTERNAL, f"{type(e).__name__}: {e}", "This is a bug in Echo. The log has details."),
            )


def _ping(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    return {"pong": True, "echo": params.get("echo"), "version": __version__}
