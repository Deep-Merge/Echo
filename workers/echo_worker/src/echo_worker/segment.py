"""Sentences and thought groups.

Sentences come from the transcript's punctuation (and long pauses). Each
sentence is then cut into thought groups of roughly 2-6 seconds — the chunks
a learner listens to and repeats — at the best places to breathe: punctuation,
real pauses in the audio, and before words that start a new clause.
"""

from __future__ import annotations

import re
from dataclasses import dataclass
from typing import Sequence

_ABBREVIATIONS = {"mr.", "mrs.", "ms.", "dr.", "st.", "jr.", "sr.", "vs.", "prof.", "e.g.", "i.e.", "etc.", "a.m.", "p.m.", "u.s.", "no."}
_CLAUSE_STARTERS = {
    "and", "but", "or", "so", "because", "which", "who", "whom", "whose", "that", "when", "while", "if",
    "although", "though", "where", "since", "unless", "until", "after", "before", "whether", "then",
}
_PREPOSITIONS = {"to", "in", "on", "at", "for", "with", "about", "from", "of", "by", "into", "through", "over", "like"}

GROUP_MIN_S = 2.0
GROUP_MAX_S = 6.0
SENTENCE_GAP_S = 1.5  # a silence this long ends a sentence even without punctuation
SENTENCE_MAX_WORDS = 40


@dataclass
class TimedWord:
    text: str
    start: float
    end: float


def _bare(text: str) -> str:
    return text.strip("\"'“”‘’()[]{}").lower()


def ends_sentence(text: str) -> bool:
    t = _bare(text)
    if not t or t in _ABBREVIATIONS:
        return False
    if re.fullmatch(r"(?:[a-z]\.){2,}", t):  # initialisms like "u.k."
        return False
    return t.endswith((".", "?", "!", "…"))


def split_sentences(words: Sequence[TimedWord]) -> list[tuple[int, int]]:
    """Half-open word index ranges, one per sentence."""
    out: list[tuple[int, int]] = []
    start = 0
    for i, w in enumerate(words):
        last = i == len(words) - 1
        gap = (words[i + 1].start - w.end) if not last else 0.0
        if last or ends_sentence(w.text) or gap >= SENTENCE_GAP_S:
            out.append((start, i + 1))
            start = i + 1
    # Very long run-ons: cut at the longest pause until short enough.
    result: list[tuple[int, int]] = []
    stack = list(reversed(out))
    while stack:
        a, b = stack.pop()
        if b - a <= SENTENCE_MAX_WORDS:
            result.append((a, b))
            continue
        lo, hi = a + 4, b - 4
        k = max(range(lo, hi), key=lambda j: words[j].start - words[j - 1].end)
        stack += [(k, b), (a, k)]
    return result


def break_strength(words: Sequence[TimedWord], i: int) -> float:
    """How good a place the gap after words[i] is to end a thought group."""
    text = words[i].text.rstrip("\"'”’)]}")
    score = 0.0
    if text.endswith((";", ":", "—", "–", "-")):
        score += 4.0
    elif text.endswith((",", "…", "...")):
        score += 3.0
    gap = words[i + 1].start - words[i].end
    if gap >= 0.12:
        score += min(4.0, gap / 0.1)
    nxt = _bare(words[i + 1].text).strip(",.;:!?")
    if nxt in _CLAUSE_STARTERS:
        score += 1.5
    elif nxt in _PREPOSITIONS:
        score += 0.5
    return score


def thought_groups(words: Sequence[TimedWord], a: int, b: int) -> list[tuple[int, int]]:
    """Split sentence words[a:b] into groups by dynamic programming over break points."""
    n = b - a
    if n <= 1:
        return [(a, b)]
    total = words[b - 1].end - words[a].start
    if total <= GROUP_MAX_S and not any(break_strength(words, i) >= 6.0 for i in range(a, b - 1)):
        return [(a, b)]

    def group_cost(i: int, j: int) -> float:  # words[i:j], j exclusive
        d = words[j - 1].end - words[i].start
        cost = 1.0
        if d < GROUP_MIN_S and total >= GROUP_MIN_S:
            cost += (GROUP_MIN_S - d) * 3.0
        if d > GROUP_MAX_S:
            cost += (d - GROUP_MAX_S) * 4.0
        return cost

    best = [float("inf")] * (n + 1)
    prev = [0] * (n + 1)
    best[0] = 0.0
    for j in range(1, n + 1):
        for i in range(j):
            c = best[i] + group_cost(a + i, a + j)
            if j < n:
                c -= break_strength(words, a + j - 1)
            if c < best[j]:
                best[j], prev[j] = c, i
    cuts = []
    j = n
    while j > 0:
        cuts.append((a + prev[j], a + j))
        j = prev[j]
    return list(reversed(cuts))
