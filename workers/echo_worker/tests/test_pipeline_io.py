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


def _video_with_speechlike_audio(path, seconds=2.0):
    """An MP4 with a video track and an AAC tone, like a screen recording."""
    import av

    rate = 44100
    with av.open(str(path), "w") as out:
        v = out.add_stream("mpeg4", rate=25)
        v.codec_context.width, v.codec_context.height, v.codec_context.pix_fmt = 160, 120, "yuv420p"
        a = out.add_stream("aac", rate=rate)
        for i in range(int(seconds * 25)):
            img = np.full((120, 160, 3), i * 5 % 255, np.uint8)
            for p in v.encode(av.VideoFrame.from_ndarray(img, format="rgb24")):
                out.mux(p)
        t = np.arange(int(seconds * rate))
        x = (np.sin(t * 2 * np.pi * 220 / rate) * 0.4).astype(np.float32)
        for k in range(0, x.size, 1024):
            fr = av.AudioFrame.from_ndarray(x[k : k + 1024].reshape(1, -1), format="fltp", layout="mono")
            fr.sample_rate = rate
            for p in a.encode(fr):
                out.mux(p)
        for p in a.encode(None):
            out.mux(p)
        for p in v.encode(None):
            out.mux(p)


def test_extract_audio_keeps_the_sound_and_drops_the_video(tmp_path):
    from echo_worker.decode import decode, extract_audio, probe

    video = tmp_path / "talk.mp4"
    _video_with_speechlike_audio(video)
    assert probe(video)["has_video"]

    out = extract_audio(video, tmp_path / "talk.mka")
    info = probe(out["path"])
    assert not info["has_video"]
    assert info["codec"] == "aac", "copied, not re-encoded"
    assert info["duration"] == pytest.approx(probe(video)["duration"], abs=0.05)
    assert out["bytes"] < video.stat().st_size
    rate = probe(video)["audio_bit_rate"]
    assert rate and rate / 8 * info["duration"] == pytest.approx(out["bytes"], rel=0.25), "the import dialog's storage estimate"

    a, b = decode(video), decode(out["path"])
    assert abs(a.size - b.size) <= 16000 * 0.03
    n = min(a.size, b.size)
    assert np.max(np.abs(a[:n] - b[:n])) < 1e-3, "the same samples"

    again = extract_audio(video, tmp_path / "again.mka")
    assert (tmp_path / "again.mka").read_bytes() == (tmp_path / "talk.mka").read_bytes(), "same file, same bytes (dedupe)"
    assert again["bytes"] == out["bytes"]


def test_extract_audio_without_audio_says_so(tmp_path):
    import av

    from echo_worker.decode import extract_audio

    silent = tmp_path / "silent.mp4"
    with av.open(str(silent), "w") as out:
        v = out.add_stream("mpeg4", rate=25)
        v.codec_context.width, v.codec_context.height, v.codec_context.pix_fmt = 160, 120, "yuv420p"
        for i in range(10):
            for p in v.encode(av.VideoFrame.from_ndarray(np.zeros((120, 160, 3), np.uint8), format="rgb24")):
                out.mux(p)
        for p in v.encode(None):
            out.mux(p)
    with pytest.raises(WorkerError) as e:
        extract_audio(silent, tmp_path / "x.mka")
    assert "no audio track" in e.value.message
    assert not (tmp_path / "x.mka").exists()
