from echo_worker.segment import TimedWord, break_strength, ends_sentence, split_sentences, thought_groups


def _words(spec):
    """spec: list of (text, duration, gap_after)."""
    out, t = [], 0.0
    for text, dur, gap in spec:
        out.append(TimedWord(text, t, t + dur))
        t += dur + gap
    return out


def test_sentence_ends():
    assert ends_sentence("today.") and ends_sentence("you?") and ends_sentence('"Stop!"')
    assert not ends_sentence("Mr.") and not ends_sentence("e.g.") and not ends_sentence("U.S.")
    assert not ends_sentence("well,")


def test_split_sentences_on_punctuation_and_long_silence():
    w = _words([("Hello", 0.3, 0.1), ("there.", 0.3, 0.4), ("Mr.", 0.2, 0.05), ("Smith", 0.3, 2.0), ("came", 0.3, 0.1), ("home", 0.3, 0)])
    assert split_sentences(w) == [(0, 2), (2, 4), (4, 6)]


def test_run_on_sentences_are_cut_at_the_longest_pause():
    spec = [("word", 0.25, 0.05)] * 50
    spec[22] = ("word", 0.25, 0.9)
    assert split_sentences(_words(spec)) == [(0, 23), (23, 50)]


def test_short_sentence_is_one_group():
    w = _words([("I", 0.2, 0.05), ("like", 0.3, 0.05), ("it.", 0.3, 0)])
    assert thought_groups(w, 0, 3) == [(0, 3)]


def test_long_sentence_breaks_at_comma_and_pause():
    spec = [("w", 0.3, 0.05)] * 24
    spec[9] = ("w,", 0.3, 0.35)  # comma + pause after word 9
    w = _words(spec)
    groups = thought_groups(w, 0, 24)
    assert (0, 10) in groups
    for a, b in groups:
        assert 1.0 <= w[b - 1].end - w[a].start <= 6.5


def test_break_strength_prefers_punctuation_pauses_and_clause_starts():
    w = _words([("one,", 0.3, 0.3), ("two", 0.3, 0.02), ("and", 0.3, 0.02), ("three", 0.3, 0)])
    assert break_strength(w, 0) > break_strength(w, 1) > break_strength(w, 2)
