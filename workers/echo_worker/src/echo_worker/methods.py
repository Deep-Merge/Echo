"""The methods the host can call. Pipeline stages are added as they land."""

from __future__ import annotations

from pathlib import Path
from typing import Any

from . import models, pipeline
from .protocol import ErrorCode, WorkerError
from .server import JobContext, Server


def _param(params: dict[str, Any], name: str, kind: type | tuple[type, ...], default: Any = ...) -> Any:
    value = params.get(name, default)
    if value is ...:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Missing parameter `{name}`.")
    if value is not None and not isinstance(value, kind):
        names = " or ".join(k.__name__ for k in kind) if isinstance(kind, tuple) else kind.__name__
        raise WorkerError(ErrorCode.BAD_REQUEST, f"`{name}` must be {names}.")
    return value


def models_list(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    return {"models": [models.status(spec) for spec in models.REGISTRY.values()]}


def models_download(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    spec = models.get(_param(params, "model", str))

    def report(done: int, total: int) -> None:
        ctx.progress("download", done / total if total else 1.0, None, bytes=done, size=total, model=spec.id)

    return models.download(spec, progress=report, cancelled=lambda: ctx.cancelled)


def models_remove(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    from . import resident

    resident.forget()  # a removed model must not stay loaded
    return models.remove(models.get(_param(params, "model", str)))


def media_probe(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    from .decode import probe

    return probe(Path(_param(params, "path", str)))


def media_extract_audio(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    from .decode import extract_audio

    return extract_audio(Path(_param(params, "path", str)), Path(_param(params, "dest", str)), check=ctx.check)


def lesson_stage(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    """Run one pipeline stage for the job in `job_dir` (see pipeline.py)."""
    stage = _param(params, "stage", str)
    job = Path(_param(params, "job_dir", str))
    if stage not in pipeline.STAGES:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Unknown stage `{stage}`; expected one of {', '.join(pipeline.STAGES)}.")

    def progress(fraction: float) -> None:
        ctx.progress(stage, fraction)

    if stage == "synthesize":
        script = _param(params, "script", dict)
        return pipeline.synthesize(job, script, progress, ctx.check, cancelled=lambda: ctx.cancelled)
    if stage == "prepare":
        return pipeline.prepare(job, Path(_param(params, "source", str)), progress, ctx.check)
    if stage == "transcribe":
        return pipeline.transcribe(job, _param(params, "model", str, "whisper-small.en"), progress, ctx.check)
    if stage == "align":
        return pipeline.align(job, progress, ctx.check)
    if stage == "speakers":
        return pipeline.speakers(job, progress, ctx.check)
    return pipeline.segment(job, progress, ctx.check, source_sha256=_param(params, "source_sha256", str, None))


def align_range(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    job = Path(_param(params, "job_dir", str))
    start = float(_param(params, "start", (int, float)))
    end = float(_param(params, "end", (int, float)))
    audio = pipeline.read_wav(job / "audio.wav")
    return {"words": pipeline.realign(audio, start, end, _param(params, "text", str))}


def take_analyze(ctx: JobContext, params: dict[str, Any]) -> dict[str, Any]:
    """What a learner said in a take, with timing, matched to the expected text."""
    from . import take

    return take.analyze(Path(_param(params, "path", str)), _param(params, "text", str), check=ctx.check)


def register_all(server: Server) -> None:
    server.register("models.list", models_list, inline=True)
    server.register("models.download", models_download)
    server.register("models.remove", models_remove)
    server.register("media.probe", media_probe, inline=True)
    server.register("media.extract_audio", media_extract_audio)
    server.register("lesson.stage", lesson_stage)
    server.register("align.range", align_range, lane="interactive")
    server.register("take.analyze", take_analyze, lane="interactive")
