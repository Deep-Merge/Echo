import numpy as np
import pytest

from echo_worker.align import BLANK, FRAME_S, SEPARATOR, VOCAB, align_emissions, ctc_viterbi


def _emissions(frames: list[str | None], sharp: float = 8.0) -> np.ndarray:
    """One frame per entry: a letter, '|' or None (blank)."""
    logits = np.zeros((len(frames), len(VOCAB)), np.float32)
    for t, ch in enumerate(frames):
        logits[t, BLANK if ch is None else VOCAB[ch]] = sharp
    logits -= logits.max(1, keepdims=True)
    return logits - np.log(np.exp(logits).sum(1, keepdims=True))


def test_viterbi_follows_clear_emissions():
    frames = [None, None, "H", "H", "I", None, "|", None, "Y", "O", "U", None]
    path = ctc_viterbi(_emissions(frames), [VOCAB[c] for c in "HI|YOU"])
    assert list(path) == [-1, -1, 0, 0, 1, -1, 2, -1, 3, 4, 5, -1]


def test_viterbi_needs_a_blank_between_repeated_letters():
    frames = [None, "L", None, "L", None]
    path = ctc_viterbi(_emissions(frames), [VOCAB["L"], VOCAB["L"]])
    assert list(path) == [-1, 0, -1, 1, -1]
    assert ctc_viterbi(_emissions(["L"]), [VOCAB["L"], VOCAB["L"]]) is None


def test_align_words_and_offsets():
    frames = [None] * 10 + list("HIS") + [None, "|", None] + list("YOU") + [None] * 5
    words = align_emissions(_emissions(frames), ["His", "you!"], offset=2.0)
    assert [w.text for w in words] == ["His", "you!"]
    assert words[0].start == pytest.approx(2.0 + 10 * FRAME_S)
    assert words[0].end == pytest.approx(2.0 + 13 * FRAME_S)
    assert words[1].start == pytest.approx(2.0 + 16 * FRAME_S)
    assert words[1].end == pytest.approx(2.0 + 19 * FRAME_S)
    assert all(w.aligned and w.score > -0.1 for w in words)
    assert [c for c, _, _ in words[1].chars] == ["Y", "O", "U"]


def test_unspeakable_words_sit_between_neighbours():
    frames = [None, "A", None, "|", None, "B", None]
    words = align_emissions(_emissions(frames), ["a", "\u2014", "b"])
    assert not words[1].aligned
    assert words[1].start == words[1].end == words[0].end


def test_too_short_audio_spreads_words():
    words = align_emissions(_emissions([None, "A"]), ["abc", "def"])
    assert not any(w.aligned for w in words)
    assert words[0].start == 0 and words[1].end == pytest.approx(2 * FRAME_S)


def test_vocab_matches_the_pinned_model():
    assert len(VOCAB) == 32 and BLANK == 0 and SEPARATOR == 4
    assert sorted(VOCAB.values()) == list(range(32))
