"""Phone-level forced alignment with a frame classifier.

The model (charsiu en_w2v2_fc_10ms, exported to ONNX) says, every 10 ms, how
likely each of 39 ARPAbet phones or silence is. Unlike CTC it was trained to
label every frame, so a phone occupies the frames it actually spans and its
edges are real edges. Viterbi then finds the best way to lay the expected
phone sequence over the frames: each phone at least one frame, in order, with
optional silence between words and at either end.
"""

from __future__ import annotations

import hashlib
import shutil
from dataclasses import dataclass, field
from importlib import resources
from pathlib import Path
from typing import Callable, Sequence

import numpy as np

from .acoustic import FrameModel
from .pronounce import pronounce
from .text import spoken_form

FRAME_SAMPLES = 160
FRAME_S = FRAME_SAMPLES / 16000

# vocab.json of charsiu/tokenizer_en_cmu @ 10507401aedf5e0aba164128535b49225ff95260
PHONE_IDS = {
    "[SIL]": 0, "NG": 1, "F": 2, "M": 3, "AE": 4, "R": 5, "UW": 6, "N": 7, "IY": 8, "AW": 9,
    "V": 10, "UH": 11, "OW": 12, "AA": 13, "ER": 14, "HH": 15, "Z": 16, "K": 17, "CH": 18,
    "W": 19, "EY": 20, "ZH": 21, "T": 22, "EH": 23, "Y": 24, "AH": 25, "B": 26, "P": 27,
    "TH": 28, "DH": 29, "AO": 30, "G": 31, "L": 32, "JH": 33, "OY": 34, "SH": 35, "D": 36,
    "AY": 37, "S": 38, "IH": 39, "[UNK]": 40, "[PAD]": 41,
}
SIL = PHONE_IDS["[SIL]"]

MODEL_ID = "charsiu-en-fc10ms"
GRAPH_FILE = "phone_fc10ms.onnx"  # weightless graph; weights are read from model.safetensors
GRAPH_SHA256 = "aea82fe9fdbd6542ce5763f7f8fd1eaac7ade2b7cdf06a1bbe6ac8047bf15978"


@dataclass(frozen=True)
class EdgeOffsets:
    """Seconds added to frame-derived boundaries, by what is on the other side.

    Hand labellers start a word after silence later, and end it before silence
    earlier, than the classifier does; between two words the two agree. Fitted
    on TIMIT dialect regions 1-4 and checked on regions 5-8
    (tools/eval/aligner_gate.py --fit; _docs/adr/0005-forced-aligner.md).
    """

    start_after_silence: float = 0.0431
    start_after_word: float = 0.0075
    end_before_word: float = 0.0068
    end_before_silence: float = -0.0125

    @staticmethod
    def zero() -> "EdgeOffsets":
        return EdgeOffsets(0.0, 0.0, 0.0, 0.0)


SHIPPED_EDGES = EdgeOffsets()


@dataclass
class AlignedPhone:
    phone: str  # ARPAbet with stress digit on vowels
    start: float
    end: float


@dataclass
class AlignedWord:
    text: str
    start: float
    end: float
    score: float  # mean log-probability of the word's frames; nearer 0 is surer
    aligned: bool = True  # False: nothing speakable or no room; times borrowed from neighbours
    known: bool = True  # False: pronunciation guessed from spelling
    phones: list[AlignedPhone] = field(default_factory=list)


def install_graph(model_dir: Path) -> Path:
    """Put the bundled graph next to the downloaded weights it references."""
    target = model_dir / GRAPH_FILE
    if target.is_file() and hashlib.sha256(target.read_bytes()).hexdigest() == GRAPH_SHA256:
        return target
    source = resources.files("echo_worker").joinpath(f"data/{GRAPH_FILE}")
    with resources.as_file(source) as src:
        shutil.copyfile(src, target)
    return target


class PhoneAligner:
    def __init__(self, model_dir: str | Path, threads: int | None = None):
        """`model_dir` holds model.safetensors (models.require(MODEL_ID).directory)."""
        graph = install_graph(Path(model_dir))
        self.model = FrameModel(graph, FRAME_SAMPLES, outputs_log_probs=True, threads=threads)

    def emissions(self, audio: np.ndarray, check: Callable[[], None] = lambda: None) -> np.ndarray:
        """Log-probabilities, shape (frames, 42), one frame per 10 ms."""
        return self.model(audio, check)

    def align(self, audio: np.ndarray, words: Sequence[str], *, offset: float = 0.0) -> list[AlignedWord]:
        return align_frames(self.emissions(audio), words, offset=offset)

    @classmethod
    def installed(cls, threads: int | None = None) -> "PhoneAligner":
        from . import models

        return cls(models.require(MODEL_ID).directory, threads)


@dataclass
class _Plan:
    ids: list[int]  # model class per state
    phones: list[str]  # phone label per state ("" for silence)
    word: list[int]  # display word index per state, -1 for silence
    optional: list[bool]
    known: list[bool]  # per display word


def _plan(words: Sequence[str]) -> _Plan:
    plan = _Plan([SIL], [""], [-1], [True], [])
    for i, display in enumerate(words):
        known = True
        for spoken in spoken_form(display).split():
            pron = pronounce(spoken)
            known = known and pron.known
            if plan.word[-1] != -1:
                plan.ids.append(SIL), plan.phones.append(""), plan.word.append(-1), plan.optional.append(True)
            for phone, bare in zip(pron.phones, pron.bare):
                plan.ids.append(PHONE_IDS.get(bare, PHONE_IDS["[UNK]"]))
                plan.phones.append(phone)
                plan.word.append(i)
                plan.optional.append(False)
        plan.known.append(known)
    if plan.word[-1] != -1:
        plan.ids.append(SIL), plan.phones.append(""), plan.word.append(-1), plan.optional.append(True)
    return plan


def viterbi(logp: np.ndarray, ids: Sequence[int], optional: Sequence[bool]) -> np.ndarray | None:
    """Best monotonic state sequence; returns the state index per frame.

    From state s a frame may stay in s, move to s+1, or skip an optional s+1.
    None when there are more required states than frames.
    """
    T = logp.shape[0]
    S = len(ids)
    opt = np.asarray(optional, bool)
    if T < int(np.sum(~opt)) or S == 0:
        return None
    emit = logp[:, np.asarray(ids, np.int64)]
    can_skip_into = np.zeros(S, bool)  # s may be entered from s-2
    can_skip_into[2:] = opt[1:-1]
    neg = np.float32(-1e30)
    dp = np.full(S, neg, np.float32)
    dp[0] = emit[0, 0]
    if S > 1 and opt[0]:
        dp[1] = emit[0, 1]
    back = np.zeros((T, S), np.int8)
    prev1 = np.empty(S, np.float32)
    prev2 = np.empty(S, np.float32)
    for t in range(1, T):
        prev1[0] = neg
        prev1[1:] = dp[:-1]
        prev2[:2] = neg
        prev2[2:] = dp[:-2]
        prev2[~can_skip_into] = neg
        best = dp.copy()
        choice = np.zeros(S, np.int8)
        m = prev1 > best
        best[m] = prev1[m]
        choice[m] = 1
        m = prev2 > best
        best[m] = prev2[m]
        choice[m] = 2
        dp = best + emit[t]
        back[t] = choice
    s = S - 1
    if S > 1 and opt[S - 1] and dp[S - 2] > dp[S - 1]:
        s = S - 2
    if dp[s] <= neg / 2:
        return None
    path = np.empty(T, np.int32)
    for t in range(T - 1, -1, -1):
        path[t] = s
        s -= int(back[t, s])
    return path


def align_frames(
    logp: np.ndarray,
    words: Sequence[str],
    *,
    offset: float = 0.0,
    edges: EdgeOffsets = SHIPPED_EDGES,
) -> list[AlignedWord]:
    plan = _plan(words)
    path = viterbi(logp, plan.ids, plan.optional) if any(w >= 0 for w in plan.word) else None
    if path is None:
        dur = logp.shape[0] * FRAME_S
        n = max(1, len(words))
        return [
            AlignedWord(w, offset + dur * i / n, offset + dur * (i + 1) / n, float("-inf"), aligned=False, known=plan.known[i] if i < len(plan.known) else True)
            for i, w in enumerate(words)
        ]

    frame_logp = logp[np.arange(logp.shape[0]), np.asarray(plan.ids)[path]]
    # Contiguous runs of the same state.
    change = np.nonzero(np.diff(path))[0] + 1
    run_starts = np.concatenate([[0], change])
    run_ends = np.concatenate([change, [path.size]])

    phones_by_word: dict[int, list[AlignedPhone]] = {}
    span: dict[int, list[int]] = {}
    for a, b in zip(run_starts, run_ends):
        s = int(path[a])
        w = plan.word[s]
        if w < 0:
            continue
        phones_by_word.setdefault(w, []).append(
            AlignedPhone(plan.phones[s], offset + a * FRAME_S, offset + b * FRAME_S)
        )
        lo_hi = span.setdefault(w, [int(a), int(b)])
        lo_hi[1] = int(b)

    word_of_frame = np.asarray(plan.word)[path]
    T = path.size
    out: list[AlignedWord] = []
    for i, display in enumerate(words):
        if i not in span:
            out.append(AlignedWord(display, 0.0, 0.0, float("-inf"), aligned=False, known=plan.known[i]))
            continue
        a, b = span[i]
        silence_before = a == 0 or plan.word[path[a - 1]] < 0
        silence_after = b >= T or plan.word[path[b]] < 0
        start = offset + a * FRAME_S + (edges.start_after_silence if silence_before else edges.start_after_word)
        end = offset + b * FRAME_S + (edges.end_before_silence if silence_after else edges.end_before_word)
        phones = phones_by_word[i]
        # Keep at least half of the first/last phone inside the word.
        start = min(start, (phones[0].start + phones[0].end) / 2)
        end = max(end, (phones[-1].start + phones[-1].end) / 2, start + FRAME_S)
        phones[0].start = start
        phones[-1].end = end
        score = float(frame_logp[word_of_frame == i].mean())
        out.append(AlignedWord(display, start, end, score, known=plan.known[i], phones=phones))
    _fill_unaligned(out)
    return out


def _fill_unaligned(words: list[AlignedWord]) -> None:
    for i, w in enumerate(words):
        if w.aligned:
            continue
        prev_end = next((words[j].end for j in range(i - 1, -1, -1) if words[j].aligned), None)
        next_start = next((words[j].start for j in range(i + 1, len(words)) if words[j].aligned), None)
        t = prev_end if prev_end is not None else (next_start if next_start is not None else 0.0)
        w.start = w.end = t
