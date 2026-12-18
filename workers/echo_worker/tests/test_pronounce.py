from echo_worker.pronounce import guess, lookup, pronounce


def test_dictionary_words():
    p = pronounce("WATER")
    assert p.known and p.phones == ("W", "AO1", "T", "ER0") and p.bare == ("W", "AO", "T", "ER")
    assert len(lookup("read")) >= 2  # variants kept


def test_possessive_and_plural_of_known_words():
    assert pronounce("ZYXWAREFOO'S").known is False
    p = pronounce("KUBERNETES'S") if lookup("kubernetes") else pronounce("WATERS'")
    assert p.known


def test_unknown_words_get_a_plausible_guess():
    p = pronounce("ZORBLATCH")
    assert not p.known
    assert p.phones[0] == "Z" and "CH" in p.phones
    assert any(ph[-1] in "012" for ph in p.phones)  # has a vowel
    assert guess("bbb")[-1] == "AH0"  # never vowel-less
    assert guess("yelp")[0] == "Y"
