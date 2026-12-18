"""Split a word's timed phones into syllables, with dictionary stress.

Each vowel is a syllable nucleus. Consonants between two vowels go to the
following syllable as long as they form an onset English allows (maximal
onset); the rest close the previous syllable.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Sequence

from .pronounce import VOWELS

# Word-initial consonant clusters of English (ARPAbet), which are the onsets a
# syllable may take. Single consonants other than NG are all allowed.
_ONSETS = {
    tuple(o.split())
    for o in (
        "P R", "P L", "P Y", "B R", "B L", "B Y", "T R", "T W", "T Y", "D R", "D W", "D Y", "K R", "K L",
        "K W", "K Y", "G R", "G L", "G W", "G Y", "F R", "F L", "F Y", "TH R", "TH W", "SH R", "V Y",
        "S P", "S T", "S K", "S M", "S N", "S L", "S W", "S F", "S Y", "M Y", "N Y", "HH Y", "L Y",
        "S P R", "S P L", "S P Y", "S T R", "S K R", "S K W", "S K L", "S K Y", "S M Y",
    )
}


def _legal_onset(cluster: Sequence[str]) -> bool:
    if not cluster:
        return True
    if len(cluster) == 1:
        return cluster[0] != "NG"
    return tuple(cluster) in _ONSETS


@dataclass
class Syllable:
    phones: list[str]  # with stress digit on the vowel
    start: float
    end: float
    stress: int  # 0 none, 1 primary, 2 secondary

    @property
    def text(self) -> str:
        return " ".join(self.phones)


def split(phones: Sequence[str]) -> list[list[int]]:
    """Indices of `phones` grouped into syllables."""
    bare = [p.rstrip("012") for p in phones]
    nuclei = [i for i, p in enumerate(bare) if p in VOWELS]
    if not nuclei:
        return [list(range(len(phones)))] if phones else []
    groups: list[list[int]] = []
    start = 0
    for k, v in enumerate(nuclei):
        if k + 1 < len(nuclei):
            nxt = nuclei[k + 1]
            between = list(range(v + 1, nxt))
            # Give the next syllable the longest legal onset.
            cut = len(between)
            for c in range(len(between) + 1):
                if _legal_onset([bare[i] for i in between[c:]]):
                    cut = c
                    break
            end = v + 1 + cut
        else:
            end = len(phones)
        groups.append(list(range(start, end)))
        start = end
    return groups


def syllabify(phones: Sequence[tuple[str, float, float]]) -> list[Syllable]:
    """Timed phones (label, start, end) of one word -> timed syllables."""
    labels = [p for p, _, _ in phones]
    out = []
    for group in split(labels):
        if not group:
            continue
        stress = 0
        for i in group:
            if labels[i][-1:] in ("1", "2"):
                stress = int(labels[i][-1])
        out.append(Syllable([labels[i] for i in group], phones[group[0]][1], phones[group[-1]][2], stress))
    return out
