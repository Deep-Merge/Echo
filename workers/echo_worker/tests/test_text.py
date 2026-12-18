import pytest

from echo_worker.text import number_words, ordinal_words, spoken_form, year_words


@pytest.mark.parametrize(
    "display,spoken",
    [
        ("Hello,", "HELLO"),
        ("don't", "DON'T"),
        ("\u201cWell-known\u201d", "WELL KNOWN"),
        ("25%", "TWENTY FIVE PERCENT"),
        ("$3.50", "THREE DOLLARS AND FIFTY CENTS"),
        ("$1", "ONE DOLLAR"),
        ("1999", "NINETEEN NINETY NINE"),
        ("2005", "TWO THOUSAND FIVE"),
        ("2024.", "TWENTY TWENTY FOUR"),
        ("1,250", "ONE THOUSAND TWO HUNDRED FIFTY"),
        ("21st", "TWENTY FIRST"),
        ("10:30", "TEN THIRTY"),
        ("9:05", "NINE OH FIVE"),
        ("3.14", "THREE POINT ONE FOUR"),
        ("1980s", "NINETEEN EIGHTIES"),
        ("Dr.", "DOCTOR"),
        ("R&D", "R AND D"),
        ("café", "CAFE"),
        ("\u2014", ""),
        ("...", ""),
        ("it\u2019s", "IT'S"),
        ("007", "ZERO ZERO SEVEN"),
    ],
)
def test_spoken_form(display, spoken):
    assert spoken_form(display) == spoken


def test_numbers():
    assert number_words(0) == ["zero"]
    assert " ".join(number_words(1_000_017)) == "one million seventeen"
    assert " ".join(number_words(-40)) == "minus forty"
    assert " ".join(ordinal_words(12)) == "twelfth"
    assert " ".join(ordinal_words(40)) == "fortieth"
    assert " ".join(ordinal_words(103)) == "one hundred third"
    assert " ".join(year_words(1900)) == "nineteen hundred"
    assert " ".join(year_words(1905)) == "nineteen oh five"
