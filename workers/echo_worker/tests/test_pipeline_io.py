import numpy as np
import pytest

from echo_worker import pipeline
from echo_worker.protocol import ErrorCode, WorkerError
from echo_worker.speakers import cluster, fbank


def test_wav_round_trip(tmp_path):
    x = (np.sin(np.arange(16000) * 0.05) * 0.5).astype(np.float32)
    pipeline.write_wav(tmp_path / "a.wav", x)
    y = pipeline.read_wav(tmp_path / "a.wav")
    assert y.shape == x.shape and np.max(np.abs(x - y)) < 1e-4


def test_prepare_rejects_silence(tmp_path):
    pipeline.write_wav(tmp_path / "silent.wav", np.zeros(16000 * 2, np.float32))
    with pytest.raises(WorkerError) as e:
        pipeline.prepare(tmp_path / "job", tmp_path / "silent.wav", lambda f: None, lambda: None)
    assert e.value.code == ErrorCode.NO_SPEECH


def test_prepare_decodes_and_is_idempotent(tmp_path):
    x = (np.sin(np.arange(48000) * 0.03) * 0.3).astype(np.float32)
    pipeline.write_wav(tmp_path / "tone.wav", x)
    job = tmp_path / "job"
    info = pipeline.prepare(job, tmp_path / "tone.wav", lambda f: None, lambda: None)
    assert info["decoded_seconds"] == pytest.approx(3.0, abs=0.01)
    mtime = (job / "audio.wav").stat().st_mtime_ns
    assert pipeline.prepare(job, tmp_path / "tone.wav", lambda f: None, lambda: None) == info
    assert (job / "audio.wav").stat().st_mtime_ns == mtime


def test_decode_errors_have_hints(tmp_path):
    from echo_worker.decode import probe

    bad = tmp_path / "not-audio.mp3"
    bad.write_bytes(b"this is not an mp3")
    with pytest.raises(WorkerError) as e:
        probe(bad)
    assert e.value.code == ErrorCode.DECODE_FAILED and e.value.hint


def test_overlapping_words_are_separated():
    words = [
        {"start": 0.0, "end": 1.0, "phones": [{"start": 0.0, "end": 1.0}], "syllables": [{"start": 0.0, "end": 1.0}]},
        {"start": 0.9, "end": 1.5, "phones": [{"start": 0.9, "end": 1.5}], "syllables": [{"start": 0.9, "end": 1.5}]},
    ]
    pipeline._fix_overlaps(words)
    assert words[0]["end"] <= words[1]["start"]
    assert words[0]["phones"][0]["end"] <= words[0]["end"] and words[1]["phones"][0]["start"] >= words[1]["start"]


def test_fbank_shape_and_mean_normalisation():
    x = np.random.default_rng(0).standard_normal(16000).astype(np.float32) * 0.1
    f = fbank(x)
    assert f.shape == (98, 80)
    assert np.allclose(f.mean(axis=0), 0, atol=1e-4)


def test_cluster_groups_by_direction():
    rng = np.random.default_rng(1)
    a, b = rng.standard_normal(256), rng.standard_normal(256)
    embs = []
    for base in (a, a, b, a, b):
        v = base + 0.2 * rng.standard_normal(256)
        embs.append(v / np.linalg.norm(v))
    result = cluster(embs, [1.0] * 5)
    assert result.labels == [0, 0, 1, 0, 1]
    assert min(result.similarity_to_own) > 0.8
    assert cluster([], []).labels == []
