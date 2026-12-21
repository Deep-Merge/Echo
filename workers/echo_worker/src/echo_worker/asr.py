"""Transcription with faster-whisper: words with times and confidences.

Results stream to a .jsonl file segment by segment, so a job that dies
part-way resumes from the end of the last finished segment instead of
transcribing the whole file again.
"""

from __future__ import annotations

import json
import os
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Callable, Iterable

import numpy as np

from . import models

SAMPLE_RATE = 16000
DEFAULT_MODEL = "whisper-small.en"


@dataclass
class Word:
    text: str  # as written, with punctuation, no leading space
    start: float
    end: float
    probability: float


@dataclass
class Segment:
    start: float
    end: float
    text: str
    words: list[Word] = field(default_factory=list)
    avg_logprob: float = 0.0
    no_speech_prob: float = 0.0

    @staticmethod
    def from_json(d: dict) -> "Segment":
        return Segment(d["start"], d["end"], d["text"], [Word(**w) for w in d["words"]], d.get("avg_logprob", 0.0), d.get("no_speech_prob", 0.0))


class Transcriber:
    def __init__(self, model_id: str = DEFAULT_MODEL, threads: int | None = None):
        from faster_whisper import WhisperModel

        spec = models.require(model_id)
        self.model_id = model_id
        self._model = WhisperModel(
            str(spec.directory),
            device="cpu",
            compute_type="int8",
            cpu_threads=threads or max(1, min(8, (os.cpu_count() or 4) // 2)),
        )

    def transcribe(
        self,
        audio: np.ndarray,
        *,
        offset: float = 0.0,
        initial_prompt: str | None = None,
        vad: bool = True,
    ) -> Iterable[Segment]:
        segments, _info = self._model.transcribe(
            audio,
            language="en",
            beam_size=5,
            word_timestamps=True,
            vad_filter=vad,  # off for short takes: it can clip quiet onsets
            vad_parameters={"min_silence_duration_ms": 500, "speech_pad_ms": 200},
            condition_on_previous_text=False,  # avoids runaway repetition on long files
            initial_prompt=initial_prompt,
        )
        for s in segments:
            words = [
                Word(w.word.strip(), round(w.start + offset, 3), round(w.end + offset, 3), round(w.probability, 4))
                for w in (s.words or [])
                if w.word.strip()
            ]
            if not words:
                continue
            yield Segment(
                round(s.start + offset, 3),
                round(s.end + offset, 3),
                s.text.strip(),
                words,
                round(s.avg_logprob, 4),
                round(s.no_speech_prob, 4),
            )


def transcribe_resumable(
    transcriber: Transcriber,
    audio: np.ndarray,
    partial: Path,
    *,
    progress: Callable[[float], None] = lambda f: None,
    check: Callable[[], None] = lambda: None,
) -> list[Segment]:
    """Transcribe `audio`, appending each segment to `partial` (.jsonl) as it is finished.

    If `partial` already holds segments, the last one is dropped and
    transcription restarts where it began: a segment start is a place whisper
    itself chose, so the cut never falls inside a word. No prompt is carried
    over, because on a short or quiet tail whisper tends to repeat its prompt.
    """
    done: list[Segment] = []
    resume_at = 0.0
    if partial.exists():
        for line in partial.read_text(encoding="utf-8").splitlines():
            try:
                done.append(Segment.from_json(json.loads(line)))
            except (json.JSONDecodeError, KeyError, TypeError):
                break  # a torn last line from a crash: drop it and everything after
        if done:
            resume_at = done.pop().start
        partial.write_text("".join(json.dumps(asdict(s)) + "\n" for s in done), encoding="utf-8")
    duration = audio.shape[0] / SAMPLE_RATE
    progress(resume_at / duration if duration else 1.0)
    if duration - resume_at > 0.3:
        tail = audio[int(resume_at * SAMPLE_RATE):]
        with partial.open("a", encoding="utf-8") as out:
            for seg in transcriber.transcribe(tail, offset=resume_at):
                check()
                seg.words = [w for w in seg.words if w.start >= resume_at - 0.05]
                if not seg.words or (seg.no_speech_prob > 0.6 and seg.avg_logprob < -1.0):
                    continue
                out.write(json.dumps(asdict(seg)) + "\n")
                out.flush()
                done.append(seg)
                progress(min(1.0, seg.end / duration))
    progress(1.0)
    return done
