"""The lesson pipeline as resumable stages over a job directory.

    synthesize  script       -> synth.wav + script.json (script lessons only;
                                the host stores synth.wav as the source file)
    prepare     source file  -> audio.wav (16 kHz mono) + probe.json
    transcribe  audio.wav    -> transcript.json   (resumes mid-file via transcript.partial.jsonl;
                                for a script, the known lines where they were spoken)
    align       transcript   -> aligned.json      (sentences, words, phones, syllables)
    speakers    aligned      -> speakers.json     (who says each sentence)
    segment     all of it    -> lesson.json       (sentences, thought groups, review flags)

Each stage writes its output atomically and is skipped when the output is
already there, so the host can rerun a job after a crash and only the
unfinished work is done again. The host records stage completions too.
"""

from __future__ import annotations

import hashlib
import json
import os
import wave
from dataclasses import asdict
from pathlib import Path
from typing import Any, Callable

import numpy as np

from . import __version__
from .protocol import ErrorCode, WorkerError

SAMPLE_RATE = 16000
PIPELINE_VERSION = "d3.1"
STAGES = ("synthesize", "prepare", "transcribe", "align", "speakers", "segment")

# A word is flagged for review when any of these hold.
LOW_ASR_PROBABILITY = 0.5
# Mean log-probability of the word's frames under the phone model. On TIMIT
# (correct transcripts) it does not predict boundary error at all, but words
# that aren't in the audio score -7 to -9: this catches text/audio mismatch.
# At -4, 0.9 % of correctly transcribed TIMIT words are flagged.
LOW_ALIGN_SCORE = -4.0
# Window padding around a sentence when aligning it: whisper's own word times
# can be off by a few hundred ms, the aligner needs room to find the true edges.
ALIGN_PAD_S = 0.35

Progress = Callable[[float], None]
Check = Callable[[], None]


# -- files ---------------------------------------------------------------------


def _write_json(path: Path, data: Any) -> None:
    tmp = path.with_name(path.name + ".tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False), encoding="utf-8")
    os.replace(tmp, path)


def _read_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def write_wav(path: Path, audio: np.ndarray) -> None:
    pcm = np.clip(np.round(audio * 32767.0), -32768, 32767).astype("<i2")
    tmp = path.with_name(path.name + ".tmp")
    with wave.open(str(tmp), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SAMPLE_RATE)
        w.writeframes(pcm.tobytes())
    os.replace(tmp, path)


def read_wav(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as w:
        if w.getframerate() != SAMPLE_RATE or w.getnchannels() != 1 or w.getsampwidth() != 2:
            raise WorkerError(ErrorCode.DECODE_FAILED, f"{path.name} is not 16 kHz mono 16-bit.")
        return np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float32) / 32768.0


def file_sha256(path: Path, check: Check = lambda: None) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1 << 20):
            check()
            h.update(chunk)
    return h.hexdigest()


# -- stages ----------------------------------------------------------------------


def synthesize(
    job: Path,
    script: dict,
    progress: Progress,
    check: Check,
    *,
    cancelled: Callable[[], bool] = lambda: False,
    say: Callable[[str, str, float], np.ndarray] | None = None,
) -> dict:
    """Speaks a script's lines (tts.py); downloads the voice the first time."""
    from . import models, tts

    out_wav, out_script = job / "synth.wav", job / "script.json"
    if out_wav.exists() and out_script.exists():
        return _script_summary(_read_json(out_script))
    job.mkdir(parents=True, exist_ok=True)
    lines = tts.script_lines(script)
    people = script.get("speakers") if script.get("kind") == "conversation" else None
    # A conversation's own voice is the learner's: the one they imitate.
    me = next((p for p in people or [] if p.get("me")), (people or [{}])[0])
    voice = str((me.get("voice") if people else None) or script.get("voice") or tts.DEFAULT_VOICE)
    speed = float(script.get("speed") or 1.0)
    base = 0.0
    spec = models.get(tts.MODEL_ID)
    if say is None and not models.is_installed(spec):
        base = 0.7
        models.download(spec, progress=lambda done, total: progress(base * done / max(total, 1)), cancelled=cancelled)
    audio, spans = tts.render(lines, voice, speed, say=say, progress=lambda f: progress(base + (1 - base) * f), check=check)
    tts.write_wav(out_wav, audio)
    data = {
        "voice": voice,
        "voice_name": tts.VOICES[voice],
        "speed": speed,
        "model": tts.MODEL_ID,
        "lines": [{**line, "start": a, "end": b} for line, (a, b) in zip(lines, spans)],
    }
    if people:
        data["speakers"] = [
            {"name": " ".join(str(p.get("name") or f"Speaker {i + 1}").split()), "voice": p["voice"], "me": bool(p.get("me"))}
            for i, p in enumerate(people)
        ]
    _write_json(out_script, data)
    progress(1.0)
    return _script_summary(data)


def _script_summary(data: dict) -> dict:
    return {"lines": len(data["lines"]), "voice": data["voice"], "seconds": data["lines"][-1]["end"] if data["lines"] else 0}


def _script(job: Path) -> dict | None:
    """The spoken script of a script lesson; None for a recording."""
    path = job / "script.json"
    return _read_json(path) if path.exists() else None


def prepare(job: Path, source: Path, progress: Progress, check: Check) -> dict:
    from .decode import decode, probe

    out_wav, out_probe = job / "audio.wav", job / "probe.json"
    if out_wav.exists() and out_probe.exists():
        return _read_json(out_probe)
    job.mkdir(parents=True, exist_ok=True)
    info = probe(source)
    audio = decode(source, SAMPLE_RATE, progress=lambda f: progress(0.95 * f), check=check)
    peak = float(np.max(np.abs(audio))) if audio.size else 0.0
    if audio.size < SAMPLE_RATE // 2 or peak < 1e-4:
        raise WorkerError(ErrorCode.NO_SPEECH, "This file is silent or too short.", "Choose a recording with speech in it.")
    write_wav(out_wav, audio)
    info.update({"decoded_seconds": round(audio.size / SAMPLE_RATE, 3), "peak": round(peak, 4)})
    _write_json(out_probe, info)
    progress(1.0)
    return info


def transcribe(job: Path, model_id: str, progress: Progress, check: Check) -> dict:
    from .asr import Transcriber, transcribe_resumable

    out = job / "transcript.json"
    if out.exists():
        data = _read_json(out)
        return {"segments": len(data["segments"]), "words": sum(len(s["words"]) for s in data["segments"]), "model": data["model"]}
    script = _script(job)
    if script is not None:
        return _script_transcript(out, script, progress)
    audio = read_wav(job / "audio.wav")
    progress(0.0)
    transcriber = Transcriber(model_id)
    check()
    segments = transcribe_resumable(transcriber, audio, job / "transcript.partial.jsonl", progress=progress, check=check)
    words = sum(len(s.words) for s in segments)
    if words == 0:
        raise WorkerError(ErrorCode.NO_SPEECH, "Echo couldn't hear any English speech in this file.", "Check the file plays and has speech in it.")
    _write_json(out, {"model": model_id, "segments": [asdict(s) for s in segments]})
    (job / "transcript.partial.jsonl").unlink(missing_ok=True)
    return {"segments": len(segments), "words": words, "model": model_id}


def _script_transcript(out: Path, script: dict, progress: Progress) -> dict:
    """The words are known and so is each line's span: no recognition needed.
    Words are spread evenly over their line; the aligner finds the real times."""
    from .text import split_words

    segments = []
    for line in script["lines"]:
        words = split_words(line["text"])
        start, end = line["start"], line["end"]
        step = (end - start) / max(len(words), 1)
        segments.append(
            {
                "start": start,
                "end": end,
                "text": line["text"],
                "words": [
                    {"text": w, "start": round(start + i * step, 3), "end": round(start + (i + 1) * step, 3), "probability": 1.0}
                    for i, w in enumerate(words)
                ],
            }
        )
    _write_json(out, {"model": "script", "script": True, "segments": segments})
    progress(1.0)
    return {"segments": len(segments), "words": sum(len(s["words"]) for s in segments), "model": "script"}


def align(job: Path, progress: Progress, check: Check) -> dict:
    from .phonealign import PhoneAligner
    from .segment import TimedWord, split_sentences
    from .syllables import syllabify

    out = job / "aligned.json"
    if out.exists():
        data = _read_json(out)
        return {"sentences": len(data["sentences"]), "words": len(data["words"])}
    audio = read_wav(job / "audio.wav")
    duration = audio.size / SAMPLE_RATE
    transcript = _read_json(job / "transcript.json")
    asr_words = [w for s in transcript["segments"] for w in s["words"]]
    timed = [TimedWord(w["text"], w["start"], w["end"]) for w in asr_words]
    if transcript.get("script"):
        # One sentence per script line, whatever its punctuation.
        sentences, i = [], 0
        for seg in transcript["segments"]:
            sentences.append((i, i + len(seg["words"])))
            i += len(seg["words"])
    else:
        sentences = split_sentences(timed)
    aligner = PhoneAligner.installed()

    words_out: list[dict] = []
    sentences_out: list[dict] = []
    for k, (a, b) in enumerate(sentences):
        check()
        prev_end = timed[a - 1].end if a > 0 else 0.0
        next_start = timed[b].start if b < len(timed) else duration
        lo = max(0.0, min(timed[a].start - ALIGN_PAD_S, (prev_end + timed[a].start) / 2))
        hi = min(duration, max(timed[b - 1].end + ALIGN_PAD_S, (timed[b - 1].end + next_start) / 2))
        window = audio[int(lo * SAMPLE_RATE):int(hi * SAMPLE_RATE)]
        texts = [timed[i].text for i in range(a, b)]
        aligned = aligner.align(window, texts, offset=lo)
        for i, aw in zip(range(a, b), aligned):
            src = asr_words[i]
            ok = aw.aligned
            start, end = (aw.start, aw.end) if ok else (src["start"], src["end"])
            phones = [(p.phone, p.start, p.end) for p in aw.phones]
            uncertain = (
                not ok
                or not aw.known
                or src["probability"] < LOW_ASR_PROBABILITY
                or (aw.score == aw.score and aw.score < LOW_ALIGN_SCORE)
            )
            words_out.append(
                {
                    "text": aw.text,
                    "start": round(start, 3),
                    "end": round(end, 3),
                    "asr_probability": src["probability"],
                    "align_score": round(aw.score, 3) if np.isfinite(aw.score) else None,
                    "aligned": ok,
                    "known": aw.known,
                    "uncertain": bool(uncertain),
                    "phones": [{"phone": p, "start": round(s, 3), "end": round(e, 3)} for p, s, e in phones],
                    "syllables": [
                        {"phones": syl.text, "start": round(syl.start, 3), "end": round(syl.end, 3), "stress": syl.stress}
                        for syl in syllabify(phones)
                    ],
                }
            )
        sentences_out.append({"words": [a, b]})
        progress((k + 1) / len(sentences))
    _fix_overlaps(words_out)
    _write_json(out, {"sentences": sentences_out, "words": words_out})
    return {"sentences": len(sentences_out), "words": len(words_out)}


def _fix_overlaps(words: list[dict]) -> None:
    """Neighbouring sentence windows overlap; never let words overlap or go backwards."""
    for prev, cur in zip(words, words[1:]):
        if cur["start"] < prev["end"]:
            mid = round((cur["start"] + prev["end"]) / 2, 3)
            prev["end"] = max(prev["start"], mid)
            cur["start"] = min(cur["end"], max(mid, prev["end"]))
            _clamp_parts(prev)
            _clamp_parts(cur)


def _clamp_parts(word: dict) -> None:
    for key in ("phones", "syllables"):
        for part in word[key]:
            part["start"] = min(max(part["start"], word["start"]), word["end"])
            part["end"] = min(max(part["end"], part["start"]), word["end"])


def speakers(job: Path, progress: Progress, check: Check) -> dict:
    from . import models
    from .speakers import MIN_SPEECH_S, MODEL_ID, SpeakerEmbedder, cluster

    out = job / "speakers.json"
    if out.exists():
        data = _read_json(out)
        return {"speakers": data["count"], "method": data["method"]}
    aligned = _read_json(job / "aligned.json")
    words = aligned["words"]
    spans = [(words[a]["start"], words[b - 1]["end"]) for a, b in (s["words"] for s in aligned["sentences"])]
    n = len(spans)
    script = _script(job)
    if script is not None:
        # One sentence per line, and the script says who speaks each.
        lines = script["lines"]
        who = [int(lines[k].get("speaker", 0)) if k < len(lines) else 0 for k in range(n)]
        count = len(script.get("speakers") or [None])
        data = {"count": count, "method": "script", "sentences": who, "confidence": [None] * n}
        _write_json(out, data)
        return {"speakers": count, "method": "script"}
    if not models.is_installed(models.get(MODEL_ID)):
        data = {"count": 1, "method": "single", "sentences": [0] * n, "confidence": [None] * n}
        _write_json(out, data)
        return {"speakers": 1, "method": "single"}

    audio = read_wav(job / "audio.wav")
    embedder = SpeakerEmbedder()
    long_idx, embs, weights = [], [], []
    for k, (s, e) in enumerate(spans):
        check()
        if e - s >= MIN_SPEECH_S:
            embs.append(embedder.embed(audio[int(s * SAMPLE_RATE):int(e * SAMPLE_RATE)]))
            weights.append(e - s)
            long_idx.append(k)
        progress(0.9 * (k + 1) / n)
    labels: list[int | None] = [None] * n
    confidence: list[float | None] = [None] * n
    if embs:
        result = cluster(embs, weights)
        for k, lab, sim in zip(long_idx, result.labels, result.similarity_to_own):
            labels[k], confidence[k] = lab, round(sim, 3)
    # Short sentences take the label of the nearest labelled sentence in time.
    for k in range(n):
        if labels[k] is None:
            near = min(
                (j for j in range(n) if labels[j] is not None),
                key=lambda j: abs((spans[j][0] + spans[j][1]) - (spans[k][0] + spans[k][1])),
                default=None,
            )
            labels[k] = labels[near] if near is not None else 0
    count = len(set(labels))
    data = {"count": count, "method": "wespeaker-resnet34", "sentences": labels, "confidence": confidence}
    _write_json(out, data)
    progress(1.0)
    return {"speakers": count, "method": data["method"]}


def segment(job: Path, progress: Progress, check: Check, *, source_sha256: str | None = None) -> dict:
    from .segment import TimedWord, thought_groups

    out = job / "lesson.json"
    if out.exists():
        data = _read_json(out)
        return _summary(data)
    aligned = _read_json(job / "aligned.json")
    spk = _read_json(job / "speakers.json")
    transcript = _read_json(job / "transcript.json")
    probe = _read_json(job / "probe.json")
    words = aligned["words"]
    timed = [TimedWord(w["text"], w["start"], w["end"]) for w in words]
    sentences = []
    for k, s in enumerate(aligned["sentences"]):
        a, b = s["words"]
        groups = thought_groups(timed, a, b)
        sentences.append(
            {
                "start": words[a]["start"],
                "end": words[b - 1]["end"],
                "speaker": spk["sentences"][k],
                "speaker_confidence": spk["confidence"][k],
                "text": " ".join(w["text"] for w in words[a:b]),
                "words": [a, b],
                "groups": [
                    {"start": words[i]["start"], "end": words[j - 1]["end"], "words": [i, j]} for i, j in groups
                ],
                "needs_review": any(w["uncertain"] for w in words[a:b]),
            }
        )
    script = _script(job)
    speakers_out = [{"index": i, "label": f"Speaker {i + 1}"} for i in range(spk["count"])]
    if script is not None:
        for sent, line in zip(sentences, script["lines"]):
            sent["note"] = line.get("note") or {"idiom": line["idiom"], "role": line["role"], "phrase": line["phrase"], "meaning": line["meaning"]}
        if script.get("speakers"):
            speakers_out = [
                {"index": i, "label": p["name"], "synthetic": True, "voice": p["voice"], "me": p["me"]} for i, p in enumerate(script["speakers"])
            ]
        else:
            speakers_out = [{"index": 0, "label": f"{script['voice_name']} (synthetic)", "synthetic": True, "voice": script["voice"]}]
    uncertain = sum(w["uncertain"] for w in words)
    data = {
        "pipeline_version": PIPELINE_VERSION,
        "worker_version": __version__,
        "asr_model": transcript["model"],
        "aligner": "charsiu-en-fc10ms",
        "source_sha256": source_sha256,
        "duration": probe.get("decoded_seconds"),
        "speakers": speakers_out,
        "speaker_method": spk["method"],
        "sentences": sentences,
        "words": words,
        "needs_review": uncertain > 0,
        "uncertain_words": uncertain,
    }
    if script is not None:
        data["script"] = {"voice": script["voice"], "speed": script["speed"], "model": script["model"]}
    _write_json(out, data)
    progress(1.0)
    return _summary(data)


def _summary(data: dict) -> dict:
    return {
        "sentences": len(data["sentences"]),
        "groups": sum(len(s["groups"]) for s in data["sentences"]),
        "words": len(data["words"]),
        "speakers": len(data["speakers"]),
        "needs_review": data["needs_review"],
        "uncertain_words": data["uncertain_words"],
        "lesson": "lesson.json",
    }


def realign(audio: np.ndarray, start: float, end: float, text: str) -> list[dict]:
    """Align edited text over [start, end] of a lesson's audio (the Editor's 'retime')."""
    from . import resident
    from .text import split_words

    lo, hi = max(0.0, start), min(audio.size / SAMPLE_RATE, end)
    if hi - lo < 0.05:
        raise WorkerError(ErrorCode.BAD_REQUEST, "That stretch of audio is too short to align.")
    aligned = resident.aligner().align(audio[int(lo * SAMPLE_RATE):int(hi * SAMPLE_RATE)], split_words(text), offset=lo)
    return [aligned_word_json(aw) for aw in aligned]


def aligned_word_json(aw, *, asr_probability: float | None = None) -> dict:
    """One aligned word as the app reads it (lesson.json, align.range, take.analyze)."""
    from .syllables import syllabify

    phones = [(p.phone, p.start, p.end) for p in aw.phones]
    out = {
        "text": aw.text,
        "start": round(aw.start, 3),
        "end": round(aw.end, 3),
        "align_score": round(aw.score, 3) if np.isfinite(aw.score) else None,
        "aligned": aw.aligned,
        "known": aw.known,
        "uncertain": (not aw.aligned) or (not aw.known) or (np.isfinite(aw.score) and aw.score < LOW_ALIGN_SCORE),
        "phones": [{"phone": p, "start": round(s, 3), "end": round(e, 3)} for p, s, e in phones],
        "syllables": [
            {"phones": syl.text, "start": round(syl.start, 3), "end": round(syl.end, 3), "stress": syl.stress}
            for syl in syllabify(phones)
        ],
    }
    if asr_probability is not None:
        out["asr_probability"] = round(asr_probability, 4)
    return out
