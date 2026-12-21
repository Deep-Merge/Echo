"""A learner's take: what was said, and when (plan §5.3 steps 1–2).

The take is transcribed without a prompt, so Whisper is not nudged towards
the expected words, then the words it heard are phone-aligned for timing.
Heard and expected words are matched on their spoken forms; the app uses
only matched words as anchors, so repeated, omitted or substituted words
never steer the comparison.
"""

from __future__ import annotations

from difflib import SequenceMatcher
from pathlib import Path
from typing import Callable, Sequence

import numpy as np

from . import resident
from .asr import DEFAULT_MODEL
from .decode import decode
from .pipeline import SAMPLE_RATE, aligned_word_json
from .protocol import ErrorCode, WorkerError
from .text import spoken_form, split_words

# Whisper invents short phrases ("Thank you.") over near-silence; such
# segments come with a high no-speech probability.
NO_SPEECH_PROB = 0.6
MIN_PEAK = 0.01  # ≈ −40 dBFS


def _key(display: str) -> str:
    return spoken_form(display).lower()


def match_words(expected: Sequence[str], heard: Sequence[str]) -> tuple[list[dict], list[dict]]:
    """Edit-distance alignment of expected vs heard words on spoken forms.

    Returns (expected_ops, heard_ops): expected words are "match",
    "substitute" or "omit"; heard words are "match", "substitute", "insert"
    or "repeat" (an insertion equal to a neighbouring heard word).
    """
    e = [_key(w) for w in expected]
    h = [_key(w) for w in heard]
    n, m = len(e), len(h)

    # A substitution costs less between similar spellings, so "I'd" pairs
    # with "I" (not "would") in "I would", keeping anchors on the right word.
    def sub(a: str, b: str) -> float:
        if a == b and a:
            return 0.0
        return 1.0 - 0.5 * SequenceMatcher(None, a, b).ratio()

    cost = np.zeros((n + 1, m + 1), dtype=np.float64)
    cost[:, 0] = np.arange(n + 1)
    cost[0, :] = np.arange(m + 1)
    for i in range(1, n + 1):
        for j in range(1, m + 1):
            cost[i, j] = min(cost[i - 1, j - 1] + sub(e[i - 1], h[j - 1]), cost[i - 1, j] + 1, cost[i, j - 1] + 1)

    exp_ops: list[dict] = [{"heard": None, "op": "omit"} for _ in range(n)]
    heard_ops: list[dict] = [{"expected": None, "op": "insert"} for _ in range(m)]
    i, j = n, m
    while i > 0 or j > 0:
        if i > 0 and j > 0:
            same = e[i - 1] == h[j - 1] and e[i - 1] != ""
            if np.isclose(cost[i, j], cost[i - 1, j - 1] + sub(e[i - 1], h[j - 1])):
                op = "match" if same else "substitute"
                exp_ops[i - 1] = {"heard": j - 1, "op": op}
                heard_ops[j - 1] = {"expected": i - 1, "op": op}
                i, j = i - 1, j - 1
                continue
        if j > 0 and (i == 0 or np.isclose(cost[i, j], cost[i, j - 1] + 1)):
            j -= 1  # an extra heard word
            continue
        i -= 1  # an expected word that wasn't said

    for k, op in enumerate(heard_ops):
        if op["op"] == "insert" and h[k] and ((k > 0 and h[k - 1] == h[k]) or (k + 1 < m and h[k + 1] == h[k])):
            op["op"] = "repeat"
    return exp_ops, heard_ops


def analyze(path: str | Path, text: str, *, model_id: str = DEFAULT_MODEL, check: Callable[[], None] = lambda: None) -> dict:
    audio = decode(path, SAMPLE_RATE, check=check)
    duration = audio.size / SAMPLE_RATE
    expected = split_words(text)
    if duration < 0.2 or float(np.max(np.abs(audio), initial=0.0)) < MIN_PEAK:
        raise WorkerError(ErrorCode.NO_SPEECH, "I couldn't hear speech in that take.", "Check the microphone and try again.")

    transcriber = resident.transcriber(model_id)
    heard = [
        w
        for s in transcriber.transcribe(audio, vad=False)
        if s.no_speech_prob < NO_SPEECH_PROB
        for w in s.words
        if spoken_form(w.text)
    ]
    check()
    if not heard:
        return {"duration": round(duration, 3), "text": "", "heard": [], "expected": [{"text": w, "heard": None, "op": "omit"} for w in expected]}

    aligned = resident.aligner().align(audio, [w.text for w in heard])
    exp_ops, heard_ops = match_words(expected, [w.text for w in heard])
    return {
        "duration": round(duration, 3),
        "text": " ".join(w.text for w in heard),
        "heard": [
            {**aligned_word_json(aw, asr_probability=hw.probability), **op}
            for aw, hw, op in zip(aligned, heard, heard_ops)
        ],
        "expected": [{"text": w, **op} for w, op in zip(expected, exp_ops)],
    }
