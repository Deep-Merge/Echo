"""Pronunciations: CMUdict first, spelling rules for words it doesn't know.

data/cmudict.dict.gz is cmusphinx/cmudict @ 74790861f652b15e4ac49015a90074ad62a27690
(BSD-2-Clause, see data/CMUDICT-LICENSE), gzipped. Phones are ARPAbet; vowels
carry stress 0/1/2, which the syllable step uses and the aligner strips.
"""

from __future__ import annotations

import gzip
import re
import threading
from dataclasses import dataclass
from importlib import resources

VOWELS = frozenset("AA AE AH AO AW AY EH ER EY IH IY OW OY UH UW".split())

_lock = threading.Lock()
_dict: dict[str, list[list[str]]] | None = None


def _load() -> dict[str, list[list[str]]]:
    global _dict
    with _lock:
        if _dict is None:
            entries: dict[str, list[list[str]]] = {}
            raw = resources.files("echo_worker").joinpath("data/cmudict.dict.gz").read_bytes()
            for line in gzip.decompress(raw).decode("utf-8").splitlines():
                line = line.split("#", 1)[0].strip()
                if not line:
                    continue
                head, *phones = line.split()
                word = re.sub(r"\(\d+\)$", "", head)
                entries.setdefault(word, []).append(phones)
            _dict = entries
        return _dict


@dataclass(frozen=True)
class Pronunciation:
    phones: tuple[str, ...]  # with stress digits on vowels
    known: bool  # False: guessed from spelling

    @property
    def bare(self) -> tuple[str, ...]:
        return tuple(p.rstrip("012") for p in self.phones)


def lookup(word: str) -> list[list[str]]:
    """All dictionary pronunciations of one spoken word (A-Z and '), or []."""
    return _load().get(word.lower(), [])


def pronounce(word: str) -> Pronunciation:
    """One spoken word (as produced by text.spoken_form) to phones."""
    found = lookup(word)
    if found:
        return Pronunciation(tuple(found[0]), True)
    w = word.lower()
    # Possessives and plurals of known words.
    for suffix, extra in (("'s", None), ("s'", ("Z",)), ("s", None), ("'", ())):
        if w.endswith(suffix) and len(w) > len(suffix) + 1:
            base = lookup(w[: -len(suffix)])
            if base:
                tail = extra if extra is not None else _plural_tail(base[0])
                return Pronunciation(tuple(base[0]) + tuple(tail), True)
    return Pronunciation(tuple(guess(w)), False)


def _plural_tail(phones: list[str]) -> tuple[str, ...]:
    last = phones[-1].rstrip("012")
    if last in {"S", "Z", "SH", "ZH", "CH", "JH"}:
        return ("IH0", "Z")
    if last in {"P", "T", "K", "F", "TH"}:
        return ("S",)
    return ("Z",)


# Spelling-to-sound rules for unknown words (names, brands, new words). Rough
# on purpose: the aligner only needs a plausible sequence of sounds.
_RULES: list[tuple[str, tuple[str, ...]]] = sorted(
    [
        ("tch", ("CH",)), ("sch", ("S", "K")), ("igh", ("AY1",)), ("ough", ("AO1",)), ("augh", ("AO1",)),
        ("tion", ("SH", "AH0", "N")), ("sion", ("ZH", "AH0", "N")), ("ture", ("CH", "ER0")),
        ("th", ("TH",)), ("sh", ("SH",)), ("ch", ("CH",)), ("ph", ("F",)), ("wh", ("W",)), ("ng", ("NG",)),
        ("ck", ("K",)), ("qu", ("K", "W")), ("gh", ()), ("kn", ("N",)), ("wr", ("R",)),
        ("ee", ("IY1",)), ("ea", ("IY1",)), ("oo", ("UW1",)), ("ou", ("AW1",)), ("ow", ("OW1",)),
        ("ai", ("EY1",)), ("ay", ("EY1",)), ("oi", ("OY1",)), ("oy", ("OY1",)), ("au", ("AO1",)),
        ("aw", ("AO1",)), ("ie", ("IY1",)), ("ei", ("EY1",)), ("ey", ("IY0",)), ("ue", ("UW1",)),
        ("er", ("ER0",)), ("ir", ("ER1",)), ("ur", ("ER1",)), ("ar", ("AA1", "R")), ("or", ("AO1", "R")),
        ("a", ("AE1",)), ("e", ("EH1",)), ("i", ("IH1",)), ("o", ("AA1",)), ("u", ("AH1",)), ("y", ("IY0",)),
        ("b", ("B",)), ("c", ("K",)), ("d", ("D",)), ("f", ("F",)), ("g", ("G",)), ("h", ("HH",)),
        ("j", ("JH",)), ("k", ("K",)), ("l", ("L",)), ("m", ("M",)), ("n", ("N",)), ("p", ("P",)),
        ("q", ("K",)), ("r", ("R",)), ("s", ("S",)), ("t", ("T",)), ("v", ("V",)), ("w", ("W",)),
        ("x", ("K", "S")), ("z", ("Z",)), ("'", ()),
    ],
    key=lambda r: -len(r[0]),
)


def guess(word: str) -> list[str]:
    w = word.lower()
    if len(w) > 2 and w.endswith("e") and w[-2] not in "aeiouy":
        w = w[:-1]  # silent final e
    out: list[str] = []
    i = 0
    while i < len(w):
        for spelling, phones in _RULES:
            if w.startswith(spelling, i):
                out.extend(phones)
                i += len(spelling)
                break
        else:
            i += 1
    if w.startswith("y") and out and out[0] == "IY0":
        out[0] = "Y"
    # Collapse doubled consonants ("ll", "tt").
    collapsed = [p for k, p in enumerate(out) if k == 0 or p != out[k - 1] or p in VOWELS]
    if not any(p.rstrip("012") in VOWELS for p in collapsed):
        collapsed.append("AH0")
    return collapsed
