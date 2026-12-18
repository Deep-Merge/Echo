"""The methods the host can call. Pipeline stages are added as they land."""

from __future__ import annotations

from typing import Any

from . import models
from .protocol import ErrorCode, WorkerError
from .server import JobContext, Server


def _param(params: dict[str, Any], name: str, kind: type, default: Any = ...) -> Any:
    value = params.get(name, default)
    if value is ...:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Missing parameter `{name}`.")
    if value is not None and not isinstance(value, kind):
        raise WorkerError(ErrorCode.BAD_REQUEST, f"`{name}` must be {kind.__name__}.")
    return value


def models_list(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    return {"models": [models.status(spec) for spec in models.REGISTRY.values()]}


def models_download(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    spec = models.get(_param(params, "model", str))

    def report(done: int, total: int) -> None:
        ctx.progress("download", done / total if total else 1.0, None, bytes=done, size=total, model=spec.id)

    return models.download(spec, progress=report, cancelled=lambda: ctx.cancelled)


def models_remove(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    return models.remove(models.get(_param(params, "model", str)))


def register_all(server: Server) -> None:
    server.register("models.list", models_list, inline=True)
    server.register("models.download", models_download)
    server.register("models.remove", models_remove)
