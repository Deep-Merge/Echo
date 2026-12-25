"""Script lessons: the lines to speak, how they are joined, and the stages
that use the known text instead of recognising it."""

import json
import os

import numpy as np
import pytest

from echo_worker import models, pipeline, tts
from echo_worker.protocol import WorkerError

SCRIPT = {
    "title": "Interview: teamwork",
    "voice": "af_heart",
    "speed": 1.0,
    "idioms": [
        {"phrase": "touch base", "meaning": "make brief contact", "examples": ["Let's touch base next week.", "  "]},
        {"phrase": "hit the ground running", "meaning": "", "examples": ["I'm ready to hit the ground running."]},
    ],
}


def _tone(text: str, voice: str, speed: float) -> np.ndarray:
    """A stand-in voice: a quiet tone, longer for longer lines."""
    n = int(tts.RATE * (0.3 + 0.05 * len(text)))
    return (0.01 * np.sin(2 * np.pi * 220 * np.arange(n) / tts.RATE)).astype(np.float32)


def test_each_idiom_gives_its_phrase_then_its_examples():
    lines = tts.script_lines(SCRIPT)
    assert [(l["text"], l["role"], l["idiom"]) for l in lines] == [
        ("touch base", "idiom", 0),
        ("Let's touch base next week.", "example", 0),
        ("hit the ground running", "idiom", 1),
        ("I'm ready to hit the ground running.", "example", 1),
    ], "blank examples are dropped"
    assert lines[1]["meaning"] == "make brief contact" and lines[2]["meaning"] is None


@pytest.mark.parametrize(
    "script",
    [
        {"idioms": []},
        {"idioms": [{"phrase": " ", "examples": ["A line."]}]},
        {"idioms": [{"phrase": "x" * 400}]},
        {"idioms": [{"phrase": "!!!"}]},
    ],
)
def test_bad_scripts_say_what_to_fix(script):
    with pytest.raises(WorkerError) as e:
        tts.script_lines(script)
    assert e.value.code == "bad_request" and e.value.message


def test_a_phrase_alone_is_spoken_as_a_statement():
    assert tts.spoken_form("touch base") == "touch base."
    assert tts.spoken_form("Can we touch base?") == "Can we touch base?"


def test_lines_are_joined_with_gaps_and_their_spans_kept():
    lines = tts.script_lines(SCRIPT)
    audio, spans = tts.render(lines, "af_heart", 1.0, say=_tone)
    assert len(spans) == 4
    assert spans[0][0] == pytest.approx(tts.EDGE_S, abs=1e-3)
    gaps = [b[0] - a[1] for a, b in zip(spans, spans[1:])]
    assert gaps == pytest.approx([tts.LINE_GAP_S, tts.GROUP_GAP_S, tts.LINE_GAP_S], abs=1e-3), "a longer pause before the next idiom"
    assert audio.size / tts.RATE == pytest.approx(spans[-1][1] + tts.EDGE_S, abs=1e-3)
    # Every line at the same level, however loud the voice spoke it.
    for a, b in spans:
        seg = audio[int(a * tts.RATE):int(b * tts.RATE)]
        assert np.sqrt(np.mean(np.sort(np.abs(seg))[seg.size // 2:] ** 2)) == pytest.approx(tts.TARGET_RMS, rel=0.05)


def test_unknown_voice_and_speed_are_refused():
    lines = tts.script_lines(SCRIPT)
    with pytest.raises(WorkerError):
        tts.render(lines, "bf_emma", 1.0, say=_tone)
    with pytest.raises(WorkerError):
        tts.render(lines, "af_heart", 3.0, say=_tone)


def test_script_stages_use_the_known_lines(tmp_path):
    job = tmp_path / "job"
    out = pipeline.synthesize(job, SCRIPT, lambda f: None, lambda: None, say=_tone)
    assert out["lines"] == 4 and out["voice"] == "af_heart"
    again = pipeline.synthesize(job, SCRIPT, lambda f: None, lambda: None, say=lambda *a: pytest.fail("spoke again"))
    assert again == out, "a finished stage is not redone"

    pipeline.prepare(job, job / "synth.wav", lambda f: None, lambda: None)
    t = pipeline.transcribe(job, "whisper-small.en", lambda f: None, lambda: None)
    assert t == {"segments": 4, "words": 2 + 5 + 4 + 7, "model": "script"}, "no recognition: the text is known"
    transcript = json.loads((job / "transcript.json").read_text(encoding="utf-8"))
    assert [s["text"] for s in transcript["segments"]][0] == "touch base"
    script = json.loads((job / "script.json").read_text(encoding="utf-8"))
    first = transcript["segments"][0]["words"]
    assert first[0]["start"] == script["lines"][0]["start"] and first[-1]["end"] == pytest.approx(script["lines"][0]["end"], abs=1e-3)


def _real(model_id: str) -> bool:
    saved = os.environ.pop("ECHO_DATA_DIR", None)
    try:
        return models.is_installed(models.get(model_id))
    finally:
        if saved is not None:
            os.environ["ECHO_DATA_DIR"] = saved


@pytest.mark.models
def test_a_script_becomes_a_lesson_with_one_sentence_per_line(tmp_path, monkeypatch):
    if not (_real(tts.MODEL_ID) and _real("charsiu-en-fc10ms")):
        pytest.skip("Kokoro and the aligner are not downloaded")
    monkeypatch.delenv("ECHO_DATA_DIR", raising=False)
    job = tmp_path / "job"
    pipeline.synthesize(job, SCRIPT, lambda f: None, lambda: None)
    pipeline.prepare(job, job / "synth.wav", lambda f: None, lambda: None)
    for stage in ("transcribe", "align", "speakers", "segment"):
        args = ["whisper-small.en"] if stage == "transcribe" else []
        getattr(pipeline, stage)(job, *args, lambda f: None, lambda: None)
    lesson = json.loads((job / "lesson.json").read_text(encoding="utf-8"))
    assert [s["text"] for s in lesson["sentences"]] == [l["text"] for l in tts.script_lines(SCRIPT)]
    assert [s["note"]["role"] for s in lesson["sentences"]] == ["idiom", "example", "idiom", "example"]
    assert lesson["speakers"] == [{"index": 0, "label": "Heart (synthetic)", "synthetic": True, "voice": "af_heart"}]
    assert lesson["uncertain_words"] == 0, "the aligner finds every word the voice said"


CONVERSATION = {
    "kind": "conversation",
    "title": "Interview: first day",
    "speed": 1.0,
    "speakers": [
        {"name": "Interviewer", "voice": "af_heart", "me": False},
        {"name": "You", "voice": "am_michael", "me": True},
    ],
    "turns": [
        {"speaker": 0, "text": "So, how do you usually approach a new project?"},
        {"speaker": 1, "text": "I like to touch base with the team first."},
        {"speaker": 0, "text": "  And then?  "},
        {"speaker": 1, "text": "Then I hit the ground running."},
    ],
}


def test_a_conversation_speaks_each_turn_in_its_speakers_voice_without_the_names():
    lines = tts.script_lines(CONVERSATION)
    assert [(l["text"], l["voice"]) for l in lines] == [
        ("So, how do you usually approach a new project?", "af_heart"),
        ("I like to touch base with the team first.", "am_michael"),
        ("And then?", "af_heart"),
        ("Then I hit the ground running.", "am_michael"),
    ]
    assert lines[1]["note"] == {"kind": "turn", "turn": 1, "speaker": 1, "name": "You", "me": True}
    heard: list[tuple[str, str]] = []
    _, spans = tts.render(lines, "af_heart", 1.0, say=lambda t, v, s: heard.append((t, v)) or _tone(t, v, s))
    assert heard == [(l["text"], l["voice"]) for l in lines], "each line in its own voice"
    gaps = [b[0] - a[1] for a, b in zip(spans, spans[1:])]
    assert gaps == pytest.approx([tts.TURN_GAP_S] * 3, abs=1e-3)


@pytest.mark.parametrize(
    ("text", "sentences"),
    [
        ("Pretty quickly, actually. It usually takes me a few days to get the hang of things.",
         ["Pretty quickly, actually.", "It usually takes me a few days to get the hang of things."]),
        ("Sure. I led the redesign at my last job. We shipped it in March!",
         ["Sure. I led the redesign at my last job.", "We shipped it in March!"]),
        ("I worked with Dr. Lee and J. Smith on that. It went well.", ["I worked with Dr. Lee and J. Smith on that.", "It went well."]),
        ("It cost $3.50 a user. That was fine by everyone.", ["It cost $3.50 a user.", "That was fine by everyone."]),
        ("Really? Wow, that's great news.", ["Really? Wow, that's great news."]),
        ("Yes.", ["Yes."]),
    ],
)
def test_a_turn_is_split_into_its_sentences(text, sentences):
    assert tts.split_turn(text) == sentences


def test_an_answer_of_several_sentences_is_practised_sentence_by_sentence():
    conversation = {
        **CONVERSATION,
        "turns": [
            {"speaker": 0, "text": "Tell me about yourself."},
            {"speaker": 1, "text": "I'm a product designer. I've worked in fintech for six years. Lately I've led a small team."},
            {"speaker": 0, "text": "Great."},
        ],
    }
    lines = tts.script_lines(conversation)
    assert [l["text"] for l in lines] == [
        "Tell me about yourself.",
        "I'm a product designer.",
        "I've worked in fintech for six years.",
        "Lately I've led a small team.",
        "Great.",
    ]
    assert [l["note"].get("part") for l in lines] == [None, 0, 1, 2, None]
    assert {l["note"]["turn"] for l in lines[1:4]} == {1}, "one turn, three sentences"
    assert lines[2]["note"]["parts"] == 3
    _, spans = tts.render(lines, "af_heart", 1.0, say=_tone)
    gaps = [b[0] - a[1] for a, b in zip(spans, spans[1:])]
    assert gaps == pytest.approx([tts.TURN_GAP_S, tts.PART_GAP_S, tts.PART_GAP_S, tts.TURN_GAP_S], abs=1e-3)


@pytest.mark.parametrize(
    "change",
    [
        {"speakers": []},
        {"turns": []},
        {"speakers": [{"name": "A", "voice": "bf_emma"}]},
        {"turns": [{"speaker": 5, "text": "Hello."}]},
        {"turns": [{"speaker": 0, "text": "  "}]},
    ],
)
def test_bad_conversations_say_what_to_fix(change):
    with pytest.raises(WorkerError) as e:
        tts.script_lines({**CONVERSATION, **change})
    assert e.value.code == "bad_request" and e.value.message


def test_a_conversation_keeps_who_says_each_line(tmp_path):
    job = tmp_path / "job"
    out = pipeline.synthesize(job, CONVERSATION, lambda f: None, lambda: None, say=_tone)
    assert out["voice"] == "am_michael", "the learner's voice is the lesson's"
    script = json.loads((job / "script.json").read_text(encoding="utf-8"))
    assert script["speakers"] == [
        {"name": "Interviewer", "voice": "af_heart", "me": False},
        {"name": "You", "voice": "am_michael", "me": True},
    ]
    # The speakers stage reads who says what from the script.
    words = [{"start": l["start"], "end": l["end"]} for l in script["lines"]]
    (job / "aligned.json").write_text(json.dumps({"words": words, "sentences": [{"words": [k, k + 1]} for k in range(4)]}), encoding="utf-8")
    assert pipeline.speakers(job, lambda f: None, lambda: None) == {"speakers": 2, "method": "script"}
    spk = json.loads((job / "speakers.json").read_text(encoding="utf-8"))
    assert spk["sentences"] == [0, 1, 0, 1]


@pytest.mark.models
def test_a_conversation_becomes_a_lesson_with_its_people(tmp_path, monkeypatch):
    if not (_real(tts.MODEL_ID) and _real("charsiu-en-fc10ms")):
        pytest.skip("Kokoro and the aligner are not downloaded")
    monkeypatch.delenv("ECHO_DATA_DIR", raising=False)
    job = tmp_path / "job"
    pipeline.synthesize(job, CONVERSATION, lambda f: None, lambda: None)
    pipeline.prepare(job, job / "synth.wav", lambda f: None, lambda: None)
    for stage in ("transcribe", "align", "speakers", "segment"):
        args = ["whisper-small.en"] if stage == "transcribe" else []
        getattr(pipeline, stage)(job, *args, lambda f: None, lambda: None)
    lesson = json.loads((job / "lesson.json").read_text(encoding="utf-8"))
    assert [s["text"] for s in lesson["sentences"]] == [l["text"] for l in tts.script_lines(CONVERSATION)], "no names spoken"
    assert [s["speaker"] for s in lesson["sentences"]] == [0, 1, 0, 1]
    assert [s["note"]["me"] for s in lesson["sentences"]] == [False, True, False, True]
    assert [(p["label"], p["voice"]) for p in lesson["speakers"]] == [("Interviewer", "af_heart"), ("You", "am_michael")]
    assert lesson["uncertain_words"] == 0
