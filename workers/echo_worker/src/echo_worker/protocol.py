"""JSON-lines protocol between the Echo app (host) and this worker.

Every message is one UTF-8 JSON object on one line.

Host -> worker
  {"id": "r1", "method": "align", "params": {...}}   start a request
  {"method": "cancel", "params": {"id": "r1"}}       cancel a queued or running request
  {"method": "shutdown"}                              finish nothing, exit now

Worker -> host
  {"event": "ready", "version": "0.1.0", "protocol": 1}
  {"id": "r1", "event": "progress", "stage": "asr", "fraction": 0.4, "message": "..."}
  {"id": "r1", "result": {...}}
  {"id": "r1", "error": {"code": "model_missing", "message": "...", "hint": "..."}}
  {"event": "log", "level": "warning", "message": "..."}

Requests run one at a time, in arrival order. `ping`, `cancel`, `shutdown`
and `models.status` are answered at once, even while a job runs.
"""

from __future__ import annotations

import json
import math
from typing import Any


class ErrorCode:
    BAD_REQUEST = "bad_request"
    UNKNOWN_METHOD = "unknown_method"
    CANCELLED = "cancelled"
    MODEL_MISSING = "model_missing"
    NETWORK = "network"
    CHECKSUM = "checksum"
    DISK_FULL = "disk_full"
    DECODE_FAILED = "decode_failed"
    NO_SPEECH = "no_speech"
    INTERNAL = "internal"


class WorkerError(Exception):
    """An error the host can show: a stable code, a message, and what to do."""

    def __init__(self, code: str, message: str, hint: str | None = None):
        super().__init__(message)
        self.code = code
        self.message = message
        self.hint = hint

    def to_json(self) -> dict[str, Any]:
        out: dict[str, Any] = {"code": self.code, "message": self.message}
        if self.hint:
            out["hint"] = self.hint
        return out


class Cancelled(WorkerError):
    def __init__(self) -> None:
        super().__init__(ErrorCode.CANCELLED, "Cancelled.")


def _clean(value: Any) -> Any:
    # JSON has no NaN/Infinity; send null so every host parser accepts it.
    if isinstance(value, float) and not math.isfinite(value):
        return None
    if isinstance(value, dict):
        return {k: _clean(v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return [_clean(v) for v in value]
    return value


def encode(message: dict[str, Any]) -> bytes:
    text = json.dumps(_clean(message), ensure_ascii=False, separators=(",", ":"), allow_nan=False)
    return text.encode("utf-8") + b"\n"


def decode(line: bytes | str) -> dict[str, Any]:
    if isinstance(line, bytes):
        line = line.decode("utf-8")
    try:
        message = json.loads(line)
    except json.JSONDecodeError as e:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Not JSON: {e.msg}.") from None
    if not isinstance(message, dict):
        raise WorkerError(ErrorCode.BAD_REQUEST, "A message must be a JSON object.")
    method = message.get("method")
    if not isinstance(method, str) or not method:
        raise WorkerError(ErrorCode.BAD_REQUEST, "A message needs a string `method`.")
    params = message.get("params", {})
    if params is None:
        params = {}
    if not isinstance(params, dict):
        raise WorkerError(ErrorCode.BAD_REQUEST, "`params` must be an object.")
    message["params"] = params
    return message
