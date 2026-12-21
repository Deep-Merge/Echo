"""Script lessons: lines of text spoken by Kokoro, an offline American English voice.

A script arrives as idioms (a phrase, its meaning, example sentences). Every
line is spoken on its own and the lines are joined with natural gaps, so each
one becomes a sentence of the lesson with known text and known bounds; the
rest of the pipeline then times the words just as it does for a recording.
"""

from __future__ import annotations

import io
import os
import wave
from pathlib import Path
from typing import Any, Callable

import numpy as np

from . import models, resident
from .protocol import ErrorCode, WorkerError

MODEL_ID = "kokoro-82m-v1.0"
RATE = 24000

# The voices Echo offers: id -> name. All American English.
VOICES = {
    "af_heart": "Heart",
    "af_bella": "Bella",
    "af_nicole": "Nicole",
    "am_michael": "Michael",
    "am_puck": "Puck",
    "am_fenrir": "Fenrir",
}
DEFAULT_VOICE = "af_heart"

# Silence before the first line and after the last, between the lines of one
# idiom, and before the next idiom: room to breathe, and clean sentence edges.
EDGE_S = 0.35
LINE_GAP_S = 0.75
GROUP_GAP_S = 1.3

MAX_LINES = 80
MAX_LINE_CHARS = 300
# Speaking level of every line (RMS of its louder half), so lines match.
TARGET_RMS = 0.08


def script_lines(script: dict[str, Any]) -> list[dict[str, Any]]:
    """The lines to speak, in order: each idiom's phrase, then its examples."""
    idioms = script.get("idioms")
    if not isinstance(idioms, list) or not idioms:
        raise WorkerError(ErrorCode.BAD_REQUEST, "The script has no idioms.", "Add at least one phrase.")
    lines: list[dict[str, Any]] = []
    for i, item in enumerate(idioms):
        if not isinstance(item, dict):
            raise WorkerError(ErrorCode.BAD_REQUEST, f"Idiom {i + 1} is not an object.")
        phrase = " ".join(str(item.get("phrase") or "").split())
        meaning = " ".join(str(item.get("meaning") or "").split())
        examples = [" ".join(str(e).split()) for e in item.get("examples") or []]
        if not phrase:
            raise WorkerError(ErrorCode.BAD_REQUEST, f"Idiom {i + 1} has no phrase.", "Type the phrase, or remove the card.")
        note = {"idiom": i, "phrase": phrase, "meaning": meaning or None}
        lines.append({"text": phrase, "role": "idiom", **note})
        lines.extend({"text": e, "role": "example", **note} for e in examples if e)
    if len(lines) > MAX_LINES:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"The script has {len(lines)} lines; {MAX_LINES} at most.", "Split it into two lessons.")
    for line in lines:
        if len(line["text"]) > MAX_LINE_CHARS:
            raise WorkerError(ErrorCode.BAD_REQUEST, f"“{line['text'][:40]}…” is too long to speak as one line.", "Split it into shorter sentences.")
        if not any(c.isalpha() for c in line["text"]):
            raise WorkerError(ErrorCode.BAD_REQUEST, f"“{line['text']}” has no words to speak.")
    return lines


def spoken_form(text: str) -> str:
    """What the voice reads: a phrase on its own gets a full stop, so it is
    said as a complete statement (falling), not as the start of one."""
    text = text.strip()
    return text if text[-1:] in ".!?" else text + "."


def _voices_file(spec: models.ModelSpec) -> Path:
    """Kokoro reads its voices from one .npz; build it from the pinned files."""
    out = spec.directory / "voices.npz"
    if out.is_file():
        return out
    buf = io.BytesIO()
    np.savez(buf, **{v: np.fromfile(spec.path(f"voices/{v}.bin"), dtype=np.float32).reshape(-1, 1, 256) for v in VOICES})
    tmp = out.with_name(out.name + ".tmp")
    tmp.write_bytes(buf.getvalue())
    os.replace(tmp, out)
    return out


class Voice:
    """Kokoro, loaded once."""

    def __init__(self) -> None:
        from kokoro_onnx import Kokoro

        spec = models.require(MODEL_ID)
        self._kokoro = Kokoro(str(spec.path("onnx/model.onnx")), str(_voices_file(spec)))

    def say(self, text: str, voice: str, speed: float) -> np.ndarray:
        audio, rate = self._kokoro.create(spoken_form(text), voice=voice, speed=speed, lang="en-us")
        if rate != RATE:
            raise WorkerError(ErrorCode.INTERNAL, f"The voice spoke at {rate} Hz, not {RATE} Hz.")
        return np.asarray(audio, dtype=np.float32)


def voice() -> Voice:
    return resident.get("kokoro", Voice)


def _level(x: np.ndarray) -> np.ndarray:
    """Every line at the same speaking level, without clipping."""
    if x.size == 0:
        return x
    energy = np.sort(np.abs(x))
    loud = energy[energy.size // 2:]
    rms = float(np.sqrt(np.mean(loud**2))) if loud.size else 0.0
    if rms < 1e-5:
        return x
    y = x * (TARGET_RMS / rms)
    peak = float(np.max(np.abs(y)))
    return y * (0.95 / peak) if peak > 0.95 else y


def render(
    lines: list[dict[str, Any]],
    voice_id: str,
    speed: float,
    *,
    say: Callable[[str, str, float], np.ndarray] | None = None,
    progress: Callable[[float], None] = lambda f: None,
    check: Callable[[], None] = lambda: None,
) -> tuple[np.ndarray, list[tuple[float, float]]]:
    """All lines in one recording at RATE, with where each one is (seconds)."""
    if voice_id not in VOICES:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Unknown voice `{voice_id}`.", f"Choose one of {', '.join(VOICES)}.")
    if not 0.6 <= speed <= 1.4:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Speed {speed} is outside 0.6–1.4.")
    say = say or voice().say
    parts: list[np.ndarray] = [np.zeros(int(EDGE_S * RATE), np.float32)]
    spans: list[tuple[float, float]] = []
    at = parts[0].size
    for k, line in enumerate(lines):
        check()
        if k > 0:
            gap = GROUP_GAP_S if line["idiom"] != lines[k - 1]["idiom"] else LINE_GAP_S
            parts.append(np.zeros(int(gap * RATE), np.float32))
            at += parts[-1].size
        audio = _level(say(line["text"], voice_id, speed))
        if audio.size < RATE // 10:
            raise WorkerError(ErrorCode.NO_SPEECH, f"The voice said nothing for “{line['text']}”.", "Reword the line and try again.")
        parts.append(audio)
        spans.append((round(at / RATE, 3), round((at + audio.size) / RATE, 3)))
        at += audio.size
        progress((k + 1) / len(lines))
    parts.append(np.zeros(int(EDGE_S * RATE), np.float32))
    return np.concatenate(parts), spans


def write_wav(path: Path, audio: np.ndarray, rate: int = RATE) -> None:
    pcm = np.clip(np.round(audio * 32767.0), -32768, 32767).astype("<i2")
    tmp = path.with_name(path.name + ".tmp")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    os.replace(tmp, path)
