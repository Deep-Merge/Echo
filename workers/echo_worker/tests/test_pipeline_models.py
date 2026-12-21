"""End-to-end over real models: two synthetic voices take turns.

Skipped unless the models are downloaded (models.download) and Windows
text-to-speech is available. Runs in about 20 s.
"""

import json
import shutil
import subprocess
import sys

import numpy as np
import pytest

from echo_worker import models, pipeline
from echo_worker.decode import decode

pytestmark = pytest.mark.models

NEEDED = ["whisper-small.en", "charsiu-en-fc10ms", "wespeaker-resnet34"]
TURNS = [
    ("Microsoft Zira Desktop", "Good morning. Thanks for joining the meeting today."),
    ("Microsoft David Desktop", "Happy to be here. Shall we start with the budget?"),
    ("Microsoft Zira Desktop", "Yes, let's look at the numbers for the third quarter."),
    ("Microsoft David Desktop", "Sales went up, but our costs went up even faster."),
]


def _have_models() -> bool:
    # conftest points ECHO_DATA_DIR at an empty temp dir; look in the real store.
    import os

    saved = os.environ.pop("ECHO_DATA_DIR", None)
    try:
        return all(models.is_installed(models.get(m)) for m in NEEDED)
    finally:
        if saved is not None:
            os.environ["ECHO_DATA_DIR"] = saved


def _speak(voice: str, text: str, out) -> str | None:
    """Synthesize `text` into `out`; returns an error message, or None on success."""
    script = (
        "Add-Type -AssemblyName System.Speech;"
        "$s = New-Object System.Speech.Synthesis.SpeechSynthesizer;"
        f"$s.SelectVoice('{voice}'); $s.Rate = 0;"
        f"$s.SetOutputToWaveFile('{out}'); $s.Speak('{text}'); $s.Dispose()"
    )
    r = subprocess.run(["powershell", "-NoProfile", "-Command", script], capture_output=True, timeout=60)
    if r.returncode == 0 and out.exists():
        return None
    return (r.stderr or r.stdout).decode(errors="replace")[-400:] or f"exit {r.returncode}"


@pytest.fixture
def real_models(monkeypatch):
    if sys.platform != "win32" or not shutil.which("powershell"):
        pytest.skip("needs Windows text-to-speech")
    if not _have_models():
        pytest.skip(f"models not downloaded: {NEEDED}")
    monkeypatch.delenv("ECHO_DATA_DIR", raising=False)


def test_two_voices_become_a_lesson(real_models, tmp_path):
    parts = []
    for k, (voice, text) in enumerate(TURNS):
        wav = tmp_path / f"turn{k}.wav"
        error = _speak(voice, text.replace("'", "''"), wav)
        if error:
            pytest.skip(f"text-to-speech failed for {voice}: {error}")
        parts += [np.zeros(int(0.8 * 16000), np.float32), decode(wav)]
    source = tmp_path / "dialogue.wav"
    pipeline.write_wav(source, np.concatenate(parts + [np.zeros(8000, np.float32)]))

    job = tmp_path / "job"
    noop, ok = (lambda f: None), (lambda: None)
    pipeline.prepare(job, source, noop, ok)
    pipeline.transcribe(job, "whisper-small.en", noop, ok)

    # Simulate a crash during transcription: keep only the first saved segment and resume.
    full = json.loads((job / "transcript.json").read_text())
    (job / "transcript.json").unlink()
    first = full["segments"][0]
    (job / "transcript.partial.jsonl").write_text(json.dumps(first) + "\n")
    resumed = pipeline.transcribe(job, "whisper-small.en", noop, ok)
    assert resumed["words"] == sum(len(s["words"]) for s in full["segments"])

    pipeline.align(job, noop, ok)
    assert pipeline.speakers(job, noop, ok)["speakers"] == 2
    summary = pipeline.segment(job, noop, ok, source_sha256="abc")
    lesson = json.loads((job / "lesson.json").read_text())

    assert summary["sentences"] >= 4
    text = " ".join(w["text"] for w in lesson["words"]).lower()
    for needle in ("meeting", "budget", "quarter", "costs"):
        assert needle in text
    # Turns alternate voices: Zira, David, Zira, David.
    speakers_in_order = []
    for s in lesson["sentences"]:
        if not speakers_in_order or speakers_in_order[-1] != s["speaker"]:
            speakers_in_order.append(s["speaker"])
    assert speakers_in_order == [0, 1, 0, 1]
    # Words are timed, ordered, and carry phones and syllables.
    prev_end = 0.0
    for w in lesson["words"]:
        assert w["aligned"] and w["start"] >= prev_end - 1e-6 and w["end"] > w["start"]
        assert w["phones"] and w["syllables"]
        prev_end = w["end"]
    meeting = next(w for w in lesson["words"] if w["text"].lower().startswith("meeting"))
    assert [s["stress"] for s in meeting["syllables"]] == [1, 0]
    assert lesson["source_sha256"] == "abc" and lesson["aligner"] == "charsiu-en-fc10ms"
    # Retime an edited sentence.
    s0 = lesson["sentences"][0]
    words = pipeline.realign(pipeline.read_wav(job / "audio.wav"), s0["start"] - 0.2, s0["end"] + 0.2, "Good morning.")
    assert [w["text"] for w in words] == ["Good", "morning."] and words[0]["aligned"]


def test_a_take_with_a_wrong_word_is_matched_around_it(real_models, tmp_path):
    from echo_worker import take

    wav = tmp_path / "take.wav"
    error = _speak("Microsoft David Desktop", "Shall we start with the costs?", wav)
    if error:
        pytest.skip(f"text-to-speech failed: {error}")
    result = take.analyze(wav, "Shall we start with the budget?")
    exp = {w["text"]: w["op"] for w in result["expected"]}
    assert exp["Shall"] == exp["start"] == exp["with"] == "match"
    assert exp["budget?"] in ("substitute", "omit")
    for w in result["heard"]:
        assert w["end"] > w["start"] and w["phones"] and "asr_probability" in w
    matched = [w for w in result["heard"] if w["op"] == "match"]
    assert [result["expected"][w["expected"]]["heard"] for w in matched] == [result["heard"].index(w) for w in matched]
