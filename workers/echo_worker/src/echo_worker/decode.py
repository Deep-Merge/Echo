"""Decode any audio/video file to mono float32 PCM at one sample rate (PyAV/FFmpeg)."""

from __future__ import annotations

from pathlib import Path
from typing import Callable

import numpy as np

from .protocol import ErrorCode, WorkerError

ProgressFn = Callable[[float], None]


def probe(path: str | Path) -> dict:
    """Duration and stream facts, cheap enough to show before importing."""
    import av

    try:
        with av.open(str(path)) as container:
            audio = next((s for s in container.streams if s.type == "audio"), None)
            if audio is None:
                raise WorkerError(ErrorCode.DECODE_FAILED, "This file has no audio track.", "Choose a file with speech in it.")
            duration = None
            if audio.duration is not None and audio.time_base is not None:
                duration = float(audio.duration * audio.time_base)
            elif container.duration is not None:
                duration = container.duration / 1_000_000
            return {
                "duration": duration,
                "sample_rate": audio.codec_context.sample_rate,
                "channels": audio.codec_context.channels,
                "codec": audio.codec_context.name,
                "has_video": any(s.type == "video" for s in container.streams),
                "audio_bit_rate": audio.bit_rate or audio.codec_context.bit_rate or None,
                "format": container.format.name,
            }
    except WorkerError:
        raise
    except Exception as e:  # noqa: BLE001 - av raises many types
        raise _decode_error(path, e) from None


def extract_audio(path: str | Path, dest: str | Path, *, check: Callable[[], None] = lambda: None) -> dict:
    """Copy the first audio track of `path` into a Matroska audio file `dest`,
    unchanged (no re-encoding), leaving out video, pictures and subtitles.

    A video lesson then keeps only what Echo uses: its sound.
    """
    import av

    dest = Path(dest)
    try:
        with av.open(str(path)) as src:
            stream = next((s for s in src.streams if s.type == "audio"), None)
            if stream is None:
                raise WorkerError(ErrorCode.DECODE_FAILED, "This file has no audio track.", "Choose a file with speech in it.")
            with av.open(str(dest), "w", format="matroska", options={"fflags": "+bitexact"}) as out:
                track = out.add_stream_from_template(stream)
                for packet in src.demux(stream):
                    check()
                    if packet.dts is None:  # the demuxer's end-of-stream marker
                        continue
                    packet.stream = track
                    out.mux(packet)
    except BaseException as e:
        dest.unlink(missing_ok=True)
        if isinstance(e, WorkerError) or not isinstance(e, Exception):
            raise
        raise _decode_error(path, e) from None
    return {"path": str(dest), "bytes": dest.stat().st_size}


def decode(
    path: str | Path,
    sample_rate: int = 16000,
    *,
    progress: ProgressFn | None = None,
    check: Callable[[], None] = lambda: None,
) -> np.ndarray:
    import av

    try:
        with av.open(str(path)) as container:
            stream = next((s for s in container.streams if s.type == "audio"), None)
            if stream is None:
                raise WorkerError(ErrorCode.DECODE_FAILED, "This file has no audio track.", "Choose a file with speech in it.")
            duration = float(stream.duration * stream.time_base) if stream.duration and stream.time_base else None
            if duration is None and container.duration:
                duration = container.duration / 1_000_000
            stream.codec_context.thread_type = "AUTO"
            resampler = av.AudioResampler(format="flt", layout="mono", rate=sample_rate)
            chunks: list[np.ndarray] = []
            got = 0
            for packet in container.demux(stream):
                check()
                try:
                    frames = packet.decode()
                except av.error.InvalidDataError:
                    continue  # skip a damaged packet, keep the rest
                for frame in frames:
                    for out in resampler.resample(frame):
                        chunk = out.to_ndarray().reshape(-1)
                        chunks.append(chunk)
                        got += chunk.size
                if progress and duration:
                    progress(min(1.0, got / (duration * sample_rate)))
            for out in resampler.resample(None):
                chunks.append(out.to_ndarray().reshape(-1))
    except WorkerError:
        raise
    except Exception as e:  # noqa: BLE001
        raise _decode_error(path, e) from None
    if not chunks:
        raise WorkerError(ErrorCode.DECODE_FAILED, "The audio track is empty.", "Choose a file with speech in it.")
    audio = np.concatenate(chunks).astype(np.float32, copy=False)
    if progress:
        progress(1.0)
    return audio


def _decode_error(path: str | Path, e: Exception) -> WorkerError:
    if isinstance(e, FileNotFoundError):
        return WorkerError(ErrorCode.DECODE_FAILED, f"File not found: {path}", "It may have been moved or deleted.")
    return WorkerError(
        ErrorCode.DECODE_FAILED,
        f"Echo can't read this file ({type(e).__name__}: {e}).",
        "Try converting it to MP3, M4A, WAV or MP4 first.",
    )
