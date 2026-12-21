import numpy as np
import pytest

from echo_worker import pipeline, take
from echo_worker.protocol import ErrorCode, WorkerError


def ops(expected, heard):
    e, h = take.match_words(expected.split(), heard.split())
    return [o["op"] for o in e], [o["op"] for o in h]


def test_identical_words_all_match_despite_case_and_punctuation():
    e, h = take.match_words("I'd love to, thanks.".split(), "i'd Love to thanks".split())
    assert [o["op"] for o in e] == ["match"] * 4
    assert [o["heard"] for o in e] == [0, 1, 2, 3]
    assert [o["expected"] for o in h] == [0, 1, 2, 3]


def test_omitted_word():
    assert ops("we should meet on friday", "we should meet friday") == (
        ["match", "match", "match", "omit", "match"],
        ["match", "match", "match", "match"],
    )


def test_repeated_word_is_a_repeat_not_a_match_shift():
    e, h = ops("I think so", "I I think so")
    assert e == ["match", "match", "match"]
    assert sorted(h) == ["match", "match", "match", "repeat"]


def test_substituted_word_keeps_its_neighbours_matched():
    assert ops("the cat sat down", "the hat sat down") == (
        ["match", "substitute", "match", "match"],
        ["match", "substitute", "match", "match"],
    )


def test_extra_word_is_an_insertion():
    e, h = ops("see you later", "see you much later")
    assert e == ["match", "match", "match"] and h == ["match", "match", "insert", "match"]


def test_nothing_heard_omits_everything():
    assert ops("hello there", "") == (["omit", "omit"], [])


def test_silent_take_is_no_speech(tmp_path):
    wav = tmp_path / "quiet.wav"
    pipeline.write_wav(wav, np.zeros(16000, np.float32))
    with pytest.raises(WorkerError) as e:
        take.analyze(wav, "hello")
    assert e.value.code == ErrorCode.NO_SPEECH


def test_a_contraction_said_in_full_pairs_with_its_first_word():
    e, h = ops("I'd love to", "I would love to")
    assert e == ["substitute", "match", "match"]
    assert h == ["substitute", "insert", "match", "match"]
