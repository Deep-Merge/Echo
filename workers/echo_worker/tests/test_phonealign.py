import hashlib
from importlib import resources

import numpy as np
import pytest

from echo_worker import phonealign as pa
from echo_worker.pronounce import pronounce


def _frames(seq):
    """seq: list of (label, frames); label is an ARPAbet phone or 'SIL'."""
    rows = []
    for label, n in seq:
        idx = pa.SIL if label == "SIL" else pa.PHONE_IDS[label]
        rows += [idx] * n
    logits = np.full((len(rows), len(pa.PHONE_IDS)), -6.0, np.float32)
    logits[np.arange(len(rows)), rows] = 0.0
    return logits - np.log(np.exp(logits).sum(1, keepdims=True))


def _word(word, n=5):
    return [(p, n) for p in pronounce(word.upper()).bare]


def test_words_take_their_phones_frames():
    seq = [("SIL", 20)] + _word("hello") + _word("there") + [("SIL", 30)]
    words = pa.align_frames(_frames(seq), ["Hello", "there."], edges=pa.EdgeOffsets.zero())
    n_hello = len(pronounce("HELLO").phones) * 5
    assert words[0].start == pytest.approx(0.20)
    assert words[0].end == pytest.approx(0.20 + n_hello * 0.01)
    assert words[1].start == pytest.approx(words[0].end)
    assert [p.phone for p in words[0].phones] == list(pronounce("HELLO").phones)
    assert all(w.aligned and w.known and w.score > -0.1 for w in words)


def test_optional_silence_between_words():
    seq = [("SIL", 10)] + _word("go") + [("SIL", 25)] + _word("now") + [("SIL", 10)]
    words = pa.align_frames(_frames(seq), ["go", "now"], edges=pa.EdgeOffsets.zero())
    assert words[1].start - words[0].end == pytest.approx(0.25)


def test_edge_offsets_depend_on_context():
    edges = pa.EdgeOffsets(0.04, 0.01, 0.02, -0.01)
    seq = [("SIL", 10)] + _word("go", 8) + _word("now", 8) + [("SIL", 10)]
    zero = pa.align_frames(_frames(seq), ["go", "now"], edges=pa.EdgeOffsets.zero())
    words = pa.align_frames(_frames(seq), ["go", "now"], edges=edges)
    assert words[0].start == pytest.approx(zero[0].start + 0.04)  # after silence
    assert words[0].end == pytest.approx(zero[0].end + 0.02)  # before a word
    assert words[1].start == pytest.approx(zero[1].start + 0.01)  # after a word
    assert words[1].end == pytest.approx(zero[1].end - 0.01)  # before silence
    assert words[0].phones[0].start == words[0].start and words[1].phones[-1].end == words[1].end


def test_numbers_unknown_words_and_too_little_audio():
    seq = [("SIL", 5)] + _word("twenty") + _word("five") + [("SIL", 5)]
    words = pa.align_frames(_frames(seq), ["25"], edges=pa.EdgeOffsets.zero())
    assert words[0].aligned and words[0].end - words[0].start == pytest.approx(
        (len(pronounce("TWENTY").phones) + len(pronounce("FIVE").phones)) * 0.05
    )
    words = pa.align_frames(_frames([("SIL", 3)]), ["zorblatchquey"])
    assert not words[0].aligned and not words[0].known


def test_bundled_graph_is_the_pinned_one(tmp_path):
    data = resources.files("echo_worker").joinpath(f"data/{pa.GRAPH_FILE}").read_bytes()
    assert hashlib.sha256(data).hexdigest() == pa.GRAPH_SHA256
    target = pa.install_graph(tmp_path)
    assert target.read_bytes() == data
    target.write_bytes(b"stale")
    assert pa.install_graph(tmp_path).read_bytes() == data


def test_phone_ids_cover_cmudict_phones():
    arpabet = "AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH".split()
    assert set(arpabet) <= set(pa.PHONE_IDS)
    assert sorted(pa.PHONE_IDS.values()) == list(range(42))
