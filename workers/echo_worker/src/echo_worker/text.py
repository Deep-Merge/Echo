"""Turn written words into what is said, for the letter-based aligner.

A display word ("25%", "well-known", "Dr.") keeps its text for the screen and
gets a spoken form made of A-Z and apostrophes ("TWENTY FIVE PERCENT",
"WELL KNOWN", "DOCTOR"). The aligner times the spoken form; the screen shows
the display text with those times.
"""

from __future__ import annotations

import re
import unicodedata

_ONES = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
_TENS = "_ _ twenty thirty forty fifty sixty seventy eighty ninety".split()
_SCALES = [(10**12, "trillion"), (10**9, "billion"), (10**6, "million"), (1000, "thousand")]
_ORDINAL_IRREGULAR = {
    "one": "first", "two": "second", "three": "third", "five": "fifth", "eight": "eighth",
    "nine": "ninth", "twelve": "twelfth",
}
_ABBREVIATIONS = {
    "mr": "mister", "mrs": "missus", "ms": "miz", "dr": "doctor", "st": "saint", "vs": "versus",
    "etc": "et cetera", "jr": "junior", "sr": "senior", "prof": "professor", "ok": "okay", "e.g": "for example",
    "i.e": "that is", "a.m": "a m", "p.m": "p m", "u.s": "u s",
}
_SYMBOLS = {"&": "and", "%": "percent", "+": "plus", "=": "equals", "@": "at", "#": "number"}
_CURRENCY = {"$": ("dollar", "dollars", "cent", "cents"), "£": ("pound", "pounds", "penny", "pence"), "€": ("euro", "euros", "cent", "cents")}

_TOKEN_RE = re.compile(r"[A-Z']+")


def _under_1000(n: int) -> list[str]:
    out: list[str] = []
    if n >= 100:
        out += [_ONES[n // 100], "hundred"]
        n %= 100
    if n >= 20:
        out.append(_TENS[n // 10])
        n %= 10
        if n:
            out.append(_ONES[n])
    elif n or not out:
        out.append(_ONES[n])
    return out


def number_words(n: int) -> list[str]:
    if n < 0:
        return ["minus", *number_words(-n)]
    if n < 1000:
        return _under_1000(n)
    out: list[str] = []
    for value, name in _SCALES:
        if n >= value:
            out += [*number_words(n // value), name]
            n %= value
    if n:
        out += _under_1000(n)
    return out


def year_words(n: int) -> list[str]:
    """1999 -> nineteen ninety nine; 2005 -> two thousand five; 1900 -> nineteen hundred."""
    if 2000 <= n <= 2009:
        return number_words(n)
    hi, lo = divmod(n, 100)
    if lo == 0:
        return [*_under_1000(hi), "hundred"]
    if lo < 10:
        return [*_under_1000(hi), "oh", _ONES[lo]]
    return [*_under_1000(hi), *_under_1000(lo)]


def ordinal_words(n: int) -> list[str]:
    words = number_words(n)
    last = words[-1]
    if last in _ORDINAL_IRREGULAR:
        words[-1] = _ORDINAL_IRREGULAR[last]
    elif last.endswith("y"):
        words[-1] = last[:-1] + "ieth"
    else:
        words[-1] = last + "th"
    return words


def _digits(s: str) -> list[str]:
    return [_ONES[int(c)] for c in s]


def _number_token(token: str) -> list[str] | None:
    t = token.replace(",", "")
    m = re.fullmatch(r"(\d+)(st|nd|rd|th)", t, re.I)
    if m:
        return ordinal_words(int(m.group(1)))
    m = re.fullmatch(r"(\d{1,2}):(\d{2})", t)
    if m:
        h, mi = int(m.group(1)), int(m.group(2))
        return number_words(h) + ([] if mi == 0 else (["oh", _ONES[mi]] if mi < 10 else number_words(mi)))
    m = re.fullmatch(r"(\d+)\.(\d+)", t)
    if m:
        return [*number_words(int(m.group(1))), "point", *_digits(m.group(2))]
    m = re.fullmatch(r"(\d+)s", t)
    if m:  # 1990s, 80s
        words = year_words(int(m.group(1))) if len(m.group(1)) == 4 else number_words(int(m.group(1)))
        last = words[-1]
        words[-1] = last[:-1] + "ies" if last.endswith("y") else last + "s"
        return words
    if re.fullmatch(r"\d+", t):
        n = int(t)
        if len(t) == 4 and "," not in token and (1100 <= n <= 1999 or 2010 <= n <= 2099):
            return year_words(n)
        if len(t) > 1 and t.startswith("0"):
            return _digits(t)
        return number_words(n)
    return None


def spoken_form(display: str) -> str:
    """Uppercase A-Z/apostrophe words separated by single spaces; '' if nothing speakable."""
    text = unicodedata.normalize("NFKD", display)
    text = "".join(c for c in text if not unicodedata.combining(c))
    text = text.replace("’", "'").replace("‘", "'").strip()
    words: list[str] = []

    # Currency like $5, $3.50, £20
    m = re.fullmatch(r"([$£€])(\d[\d,]*)(?:\.(\d{2}))?([.,!?;:]*)", text)
    if m:
        one, many, sub_one, sub_many = _CURRENCY[m.group(1)]
        major = int(m.group(2).replace(",", ""))
        words += [*number_words(major), one if major == 1 else many]
        if m.group(3) and int(m.group(3)):
            minor = int(m.group(3))
            words += ["and", *number_words(minor), sub_one if minor == 1 else sub_many]
        return " ".join(words).upper()

    bare = text.strip(".,!?;:\"()[]{}…—–-").lower()
    if bare in _ABBREVIATIONS:
        return _ABBREVIATIONS[bare].upper()

    for piece in re.split(r"[\s\-–—/]+", text):
        if not piece:
            continue
        core = piece.strip(".,!?;:\"()[]{}…")
        suffix = ""
        if core.endswith("%"):
            core, suffix = core[:-1], "percent"
        number = _number_token(core) if core and core[0].isdigit() else None
        if number is not None:
            words += number
        else:
            for sym, said in _SYMBOLS.items():
                core = core.replace(sym, f" {said} ")
            words += [w for w in re.findall(r"[a-z']+", core.lower()) if w.strip("'")]
        if suffix:
            words.append(suffix)
    out = " ".join(words).upper()
    return " ".join(_TOKEN_RE.findall(out))


def split_words(text: str) -> list[str]:
    """Display words of a plain transcript (whitespace split, punctuation kept)."""
    return [w for w in text.split() if w.strip()]
