"""Forced alignment: wav2vec2 letter posteriors (ONNX) + our own CTC Viterbi.

The model emits, every 20 ms, a probability for each letter, the word
separator `|` and a CTC blank. Given the words we already know were said,
Viterbi finds the most likely moment for each letter; a word starts at its
first letter and ends at its last. No torch: numpy + onnxruntime only.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable, Sequence

import numpy as np

from .acoustic import FrameModel
from .text import spoken_form

SAMPLE_RATE = 16000
FRAME_SAMPLES = 320  # model stride: 20 ms
FRAME_S = FRAME_SAMPLES / SAMPLE_RATE

# vocab.json of facebook/wav2vec2-base-960h (pinned revision; checked by a test).
VOCAB = {
    "<pad>": 0, "<s>": 1, "</s>": 2, "<unk>": 3, "|": 4, "E": 5, "T": 6, "A": 7, "O": 8, "N": 9,
    "I": 10, "H": 11, "S": 12, "R": 13, "D": 14, "L": 15, "U": 16, "M": 17, "W": 18, "C": 19,
    "F": 20, "G": 21, "Y": 22, "P": 23, "B": 24, "V": 25, "K": 26, "'": 27, "X": 28, "J": 29,
    "Q": 30, "Z": 31,
}
BLANK = VOCAB["<pad>"]
SEPARATOR = VOCAB["|"]

# Offsets that move frame indices to boundary times. Fitted on TIMIT speakers
# disjoint from the ones the gate reports on (tools/eval/aligner_gate.py).
START_OFFSET_S = 0.0
END_OFFSET_S = 0.0


@dataclass
class AlignedWord:
    text: str
    start: float
    end: float
    score: float  # mean letter log-probability on the path; nearer 0 is surer
    aligned: bool = True  # False: no speakable letters or no room; times interpolated
    chars: list[tuple[str, float, float]] = field(default_factory=list)


class Aligner:
    """Letter-level CTC aligner (wav2vec2-base-960h)."""

    def __init__(self, model_path: str | Path, threads: int | None = None):
        self.model = FrameModel(model_path, FRAME_SAMPLES, threads=threads)

    def emissions(self, audio: np.ndarray, check: Callable[[], None] = lambda: None) -> np.ndarray:
        """Log-probabilities, shape (frames, 32), one frame per 20 ms of `audio` (16 kHz)."""
        return self.model(audio, check)

    def align(self, audio: np.ndarray, words: Sequence[str], *, offset: float = 0.0) -> list[AlignedWord]:
        return align_emissions(self.emissions(audio), words, offset=offset)


def _tokens_for(words: Sequence[str]) -> tuple[list[int], list[tuple[int, int] | None], list[str]]:
    """Token ids for all words joined by `|`, and each word's [first, last] token index."""
    tokens: list[int] = []
    spans: list[tuple[int, int] | None] = []
    letters: list[str] = []
    for word in words:
        spoken = spoken_form(word).replace(" ", "|")
        ids = [VOCAB[c] for c in spoken if c in VOCAB]
        if not ids:
            spans.append(None)
            continue
        if tokens:
            tokens.append(SEPARATOR)
            letters.append("|")
        first = len(tokens)
        tokens += ids
        letters += [c for c in spoken if c in VOCAB]
        spans.append((first, len(tokens) - 1))
    return tokens, spans, letters


def ctc_viterbi(logp: np.ndarray, tokens: Sequence[int], blank: int = BLANK) -> np.ndarray | None:
    """Best CTC path. Returns, per frame, the token index it emits or -1 for blank.

    None if the audio is too short to hold the tokens.
    """
    T = logp.shape[0]
    L = len(tokens)
    if L == 0:
        return np.full(T, -1, np.int32)
    tok = np.asarray(tokens, np.int64)
    repeats = int(np.sum(tok[1:] == tok[:-1]))
    if T < L + repeats:
        return None
    S = 2 * L + 1
    ext = np.full(S, blank, np.int64)
    ext[1::2] = tok
    emit = logp[:, ext]
    skip = np.zeros(S, bool)
    skip[3::2] = tok[1:] != tok[:-1]
    neg = np.float32(-1e30)
    dp = np.full(S, neg, np.float32)
    dp[0] = emit[0, 0]
    dp[1] = emit[0, 1]
    back = np.zeros((T, S), np.int8)
    prev1 = np.empty(S, np.float32)
    prev2 = np.empty(S, np.float32)
    for t in range(1, T):
        prev1[0] = neg
        prev1[1:] = dp[:-1]
        prev2[:2] = neg
        prev2[2:] = dp[:-2]
        prev2[~skip] = neg
        best = dp.copy()
        choice = np.zeros(S, np.int8)
        m1 = prev1 > best
        best[m1] = prev1[m1]
        choice[m1] = 1
        m2 = prev2 > best
        best[m2] = prev2[m2]
        choice[m2] = 2
        dp = best + emit[t]
        back[t] = choice
    s = S - 1 if dp[S - 1] >= dp[S - 2] else S - 2
    if dp[s] <= neg / 2:
        return None
    path = np.empty(T, np.int32)
    for t in range(T - 1, -1, -1):
        path[t] = (s - 1) // 2 if s % 2 == 1 else -1
        s -= int(back[t, s])
    return path


def align_emissions(logp: np.ndarray, words: Sequence[str], *, offset: float = 0.0) -> list[AlignedWord]:
    tokens, spans, letters = _tokens_for(words)
    path = ctc_viterbi(logp, tokens) if tokens else None
    result: list[AlignedWord] = []
    if path is None:
        # Nothing alignable or not enough frames: spread words evenly.
        dur = logp.shape[0] * FRAME_S
        n = max(1, len(words))
        for i, w in enumerate(words):
            result.append(AlignedWord(w, offset + dur * i / n, offset + dur * (i + 1) / n, float("-inf"), aligned=False))
        return result

    # First/last frame of every token on the path.
    first = np.full(len(tokens), -1, np.int64)
    last = np.full(len(tokens), -1, np.int64)
    frames = np.nonzero(path >= 0)[0]
    for f in frames:
        k = path[f]
        if first[k] < 0:
            first[k] = f
        last[k] = f
    token_logp = logp[np.arange(logp.shape[0]), np.where(path >= 0, np.asarray(tokens)[np.maximum(path, 0)], BLANK)]

    for word, span in zip(words, spans):
        if span is None:
            result.append(AlignedWord(word, 0.0, 0.0, float("-inf"), aligned=False))
            continue
        a, b = span
        f_start, f_end = int(first[a]), int(last[b]) + 1
        in_word = (path >= a) & (path <= b)
        score = float(token_logp[in_word].mean()) if in_word.any() else float("-inf")
        chars = [
            (letters[k], offset + first[k] * FRAME_S, offset + (last[k] + 1) * FRAME_S)
            for k in range(a, b + 1)
            if letters[k] != "|"
        ]
        result.append(
            AlignedWord(
                word,
                offset + f_start * FRAME_S + START_OFFSET_S,
                offset + f_end * FRAME_S + END_OFFSET_S,
                score,
                chars=chars,
            )
        )
    _fill_unaligned(result)
    return result


def _fill_unaligned(words: list[AlignedWord]) -> None:
    """Give words with nothing to align (e.g. '—') a zero-length slot between neighbours."""
    for i, w in enumerate(words):
        if w.aligned:
            continue
        prev_end = next((words[j].end for j in range(i - 1, -1, -1) if words[j].aligned), None)
        next_start = next((words[j].start for j in range(i + 1, len(words)) if words[j].aligned), None)
        t = prev_end if prev_end is not None else (next_start if next_start is not None else 0.0)
        w.start = w.end = t
