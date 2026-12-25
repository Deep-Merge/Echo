"""Script lessons: lines of text spoken by Kokoro, an offline American English voice.

A script arrives as idioms (a phrase, its meaning, example sentences) or as a
conversation (people, each with a voice, taking turns). Every line is spoken on its own and the lines are joined with natural gaps, so each
one becomes a sentence of the lesson with known text and known bounds; the
rest of the pipeline then times the words just as it does for a recording.
"""

from __future__ import annotations

import io
import os
import re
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
# Between the turns of a conversation: a reply, not a new topic.
TURN_GAP_S = 0.8
# Between the sentences of one turn: the same person going on.
PART_GAP_S = 0.4
# A sentence shorter than this ("Sure.", "Absolutely!") joins the next one.
MIN_PART_WORDS = 3
MAX_SPEAKERS = 4

MAX_LINES = 120
MAX_LINE_CHARS = 300
# Speaking level of every line (RMS of its louder half), so lines match.
TARGET_RMS = 0.08


def script_lines(script: dict[str, Any]) -> list[dict[str, Any]]:
    """The lines to speak, in order: each idiom's phrase, then its examples;
    or a conversation's turns. Each line carries the `note` its sentence of the
    lesson keeps, and the group it belongs to (a longer pause between groups)."""
    lines = _conversation_lines(script) if script.get("kind") == "conversation" else _idiom_lines(script)
    if len(lines) > MAX_LINES:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"The script has {len(lines)} lines; {MAX_LINES} at most.", "Split it into two lessons.")
    for line in lines:
        if len(line["text"]) > MAX_LINE_CHARS:
            raise WorkerError(ErrorCode.BAD_REQUEST, f"“{line['text'][:40]}…” is too long to speak as one line.", "Split it into shorter sentences.")
        if not any(c.isalpha() for c in line["text"]):
            raise WorkerError(ErrorCode.BAD_REQUEST, f"“{line['text']}” has no words to speak.")
    return lines


_ABBREVIATIONS = {"mr", "mrs", "ms", "dr", "st", "jr", "sr", "vs", "etc", "e.g", "i.e", "inc", "ltd", "co", "no", "approx"}
_SENTENCE_END = re.compile(r"[.!?]+[\"”’)]*(?=\s+[\"“‘(]?[A-Z0-9])")


def split_turn(text: str) -> list[str]:
    """A turn's sentences, each practised on its own. A very short one
    ("Sure.") stays with the sentence after it; abbreviations and initials
    ("Dr. Lee", "J. Smith") don't end a sentence."""
    text = " ".join(text.split())
    cuts: list[int] = []
    for m in _SENTENCE_END.finditer(text):
        before = text[: m.start()].split()
        last = before[-1].lower().rstrip(".") if before else ""
        if text[m.start()] == "." and (last in _ABBREVIATIONS or (len(last) == 1 and last.isalpha())):
            continue
        cuts.append(m.end())
    pieces = [p.strip() for p in (text[a:b] for a, b in zip([0, *cuts], [*cuts, len(text)])) if p.strip()]
    merged: list[str] = []
    carry = ""
    for p in pieces:
        p = f"{carry} {p}".strip() if carry else p
        if len(p.split()) < MIN_PART_WORDS and p is not pieces[-1]:
            carry = p
            continue
        carry = ""
        merged.append(p)
    if carry:
        if merged:
            merged[-1] = f"{merged[-1]} {carry}"
        else:
            merged.append(carry)
    # A short last sentence joins the one before it.
    if len(merged) > 1 and len(merged[-1].split()) < MIN_PART_WORDS:
        merged[-2:] = [f"{merged[-2]} {merged[-1]}"]
    return merged or [text]


def _conversation_lines(script: dict[str, Any]) -> list[dict[str, Any]]:
    """People taking turns: each turn in its speaker's voice. The names are
    who says it, never words to speak."""
    speakers = script.get("speakers")
    turns = script.get("turns")
    if not isinstance(speakers, list) or not speakers or not all(isinstance(s, dict) for s in speakers):
        raise WorkerError(ErrorCode.BAD_REQUEST, "The conversation has no speakers.", "Start each line with who says it, e.g. “You: …”.")
    if len(speakers) > MAX_SPEAKERS:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"The conversation has {len(speakers)} speakers; {MAX_SPEAKERS} at most.")
    for s in speakers:
        if s.get("voice") not in VOICES:
            raise WorkerError(ErrorCode.BAD_REQUEST, f"Unknown voice `{s.get('voice')}`.", f"Choose one of {', '.join(VOICES)}.")
    if not isinstance(turns, list) or not turns:
        raise WorkerError(ErrorCode.BAD_REQUEST, "The conversation has no lines.", "Paste the conversation, one line per turn.")
    lines: list[dict[str, Any]] = []
    for k, turn in enumerate(turns):
        i = turn.get("speaker") if isinstance(turn, dict) else None
        if not isinstance(i, int) or not 0 <= i < len(speakers):
            raise WorkerError(ErrorCode.BAD_REQUEST, f"Line {k + 1} has no speaker.")
        text = " ".join(str(turn.get("text") or "").split())
        if not text:
            raise WorkerError(ErrorCode.BAD_REQUEST, f"Line {k + 1} is empty.", "Write what is said, or remove the line.")
        who = speakers[i]
        name = " ".join(str(who.get("name") or f"Speaker {i + 1}").split())
        # A turn of several sentences: each its own sentence of the lesson,
        # all of them this turn.
        parts = split_turn(text)
        for j, part in enumerate(parts):
            note = {"kind": "turn", "turn": k, "speaker": i, "name": name, "me": bool(who.get("me"))}
            if len(parts) > 1:
                note |= {"part": j, "parts": len(parts)}
            lines.append(
                {
                    "text": part,
                    "voice": who["voice"],
                    "speaker": i,
                    "group": k,
                    "gap": TURN_GAP_S if j == 0 else PART_GAP_S,
                    "note": note,
                }
            )
    return lines


def _idiom_lines(script: dict[str, Any]) -> list[dict[str, Any]]:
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
        lines.append({"text": phrase, "role": "idiom", "group": i, **note, "note": {**note, "role": "idiom"}})
        lines.extend({"text": e, "role": "example", "group": i, **note, "note": {**note, "role": "example"}} for e in examples if e)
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
    """All lines in one recording at RATE, with where each one is (seconds).
    A line's own `voice` (a conversation's speaker) wins over [voice_id]."""
    for v in {voice_id, *(line.get("voice") or voice_id for line in lines)}:
        if v not in VOICES:
            raise WorkerError(ErrorCode.BAD_REQUEST, f"Unknown voice `{v}`.", f"Choose one of {', '.join(VOICES)}.")
    if not 0.6 <= speed <= 1.4:
        raise WorkerError(ErrorCode.BAD_REQUEST, f"Speed {speed} is outside 0.6–1.4.")
    say = say or voice().say
    parts: list[np.ndarray] = [np.zeros(int(EDGE_S * RATE), np.float32)]
    spans: list[tuple[float, float]] = []
    at = parts[0].size
    for k, line in enumerate(lines):
        check()
        if k > 0:
            group, before = line.get("group", line.get("idiom")), lines[k - 1].get("group", lines[k - 1].get("idiom"))
            gap = line.get("gap") or (GROUP_GAP_S if group != before else LINE_GAP_S)
            parts.append(np.zeros(int(gap * RATE), np.float32))
            at += parts[-1].size
        audio = _level(say(line["text"], line.get("voice") or voice_id, speed))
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
