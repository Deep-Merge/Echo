from echo_worker.syllables import split, syllabify


def test_maximal_onset():
    # extra: EH1 K . S T R AH0 -> "ek-struh"
    assert split("EH1 K S T R AH0".split()) == [[0, 1], [2, 3, 4, 5]]
    # water: W AO1 . T ER0
    assert split("W AO1 T ER0".split()) == [[0, 1], [2, 3]]
    # singer: NG can't start a syllable
    assert split("S IH1 NG ER0".split()) == [[0, 1, 2], [3]]


def test_consonant_only_and_empty():
    assert split(["HH", "M"]) == [[0, 1]]
    assert split([]) == []


def test_syllabify_times_and_stress():
    phones = [("P", 0.0, 0.05), ("AH0", 0.05, 0.1), ("T", 0.1, 0.15), ("EY1", 0.15, 0.3), ("T", 0.3, 0.35), ("OW2", 0.35, 0.5)]
    syl = syllabify(phones)
    assert [(s.text, s.start, s.end, s.stress) for s in syl] == [
        ("P AH0", 0.0, 0.1, 0),
        ("T EY1", 0.1, 0.3, 1),
        ("T OW2", 0.3, 0.5, 2),
    ]
