"""Gate D3-A: how close are Echo's word boundaries to hand-labelled ones?

Data: the TIMIT sample NLTK redistributes (160 utterances, 16 speakers, word
boundaries labelled by hand, in samples). It is used for evaluation only and
is never shipped. Get it with:

    curl -L -o timit.zip https://raw.githubusercontent.com/nltk/nltk_data/gh-pages/packages/corpora/timit.zip

and unzip it anywhere. Then, from workers/echo_worker:

    .venv/Scripts/python ../../tools/eval/aligner_gate.py <dir containing timit/> [--fit] [--json out.json]

Systems compared:
  w2v2-fp32   wav2vec2-base-960h + CTC Viterbi, reference transcript
  w2v2-int8   the same, quantized model
  phone-fc10  charsiu en_w2v2_fc_10ms (ONNX) phone frame classifier + Viterbi,
              reference transcript, CMUdict pronunciations
  whisper     faster-whisper small.en word timestamps (its own transcript;
              scored on words that match the reference)

Offsets: each system's constant start/end offsets are fitted (median error)
on speakers in dialect regions 1-4 and the gate is reported on regions 5-8,
so the reported numbers are not tuned on the speakers they describe. The
phone aligner ships its own offsets per boundary context (after/before
silence vs. another word), fitted the same way (`--fit` reproduces them), so
its "raw" line is exactly what Echo produces.

Pass: p90 absolute boundary error <= 40 ms on the held-out speakers.
"""

from __future__ import annotations

import argparse
import difflib
import json
import sys
import time
import wave
from dataclasses import dataclass
from pathlib import Path

import numpy as np

from echo_worker import models
from echo_worker.align import Aligner, align_emissions
from echo_worker.phonealign import SHIPPED_EDGES, EdgeOffsets, PhoneAligner, align_frames
from echo_worker.text import spoken_form

SR = 16000
GATE_P90_MS = 40.0


@dataclass
class Utterance:
    speaker: str
    region: int
    name: str
    audio: np.ndarray
    words: list[tuple[str, float, float]]  # text, start s, end s
    text: str


def load_timit(root: Path) -> list[Utterance]:
    base = root / "timit" if (root / "timit").is_dir() else root
    out: list[Utterance] = []
    for spk in sorted(p for p in base.iterdir() if p.is_dir() and p.name.startswith("dr")):
        region = int(spk.name[2])
        for wrd in sorted(spk.glob("*.wrd")):
            wav = wrd.with_suffix(".wav")
            with wave.open(str(wav)) as w:
                assert w.getframerate() == SR and w.getsampwidth() == 2 and w.getnchannels() == 1
                pcm = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float32) / 32768.0
            words = []
            for line in wrd.read_text().split("\n"):
                parts = line.split()
                if len(parts) == 3:
                    words.append((parts[2], int(parts[0]) / SR, int(parts[1]) / SR))
            text = " ".join(wrd.with_suffix(".txt").read_text().split()[2:])
            out.append(Utterance(spk.name, region, wrd.stem, pcm, words, text))
    return out


def run_ctc(model_id: str, utts: list[Utterance]) -> tuple[dict, float]:
    spec = models.require(model_id)
    aligner = Aligner(spec.path(spec.files[0].path))
    pred: dict = {}
    t0 = time.perf_counter()
    for u in utts:
        logp = aligner.emissions(u.audio)
        aligned = align_emissions(logp, [w for w, _, _ in u.words])
        pred[(u.speaker, u.name)] = [(a.start, a.end, i) for i, a in enumerate(aligned)]
    return pred, time.perf_counter() - t0


def run_phone(utts: list[Utterance], fit: bool) -> tuple[dict, float, float, EdgeOffsets | None]:
    aligner = PhoneAligner.installed()
    pred: dict = {}
    raw: dict = {}
    unknown = 0
    total = 0
    t0 = time.perf_counter()
    for u in utts:
        logp = aligner.emissions(u.audio)
        words = [w for w, _, _ in u.words]
        aligned = align_frames(logp, words)
        unknown += sum(not a.known for a in aligned)
        total += len(aligned)
        pred[(u.speaker, u.name)] = [(a.start, a.end, i) for i, a in enumerate(aligned)]
        if fit:
            raw[(u.speaker, u.name)] = align_frames(logp, words, edges=EdgeOffsets.zero())
    secs = time.perf_counter() - t0
    edges = fit_edges([u for u in utts if u.region <= 4], raw) if fit else None
    return pred, secs, unknown / max(1, total), edges


def fit_edges(utts: list[Utterance], raw: dict) -> EdgeOffsets:
    """Median correction per boundary context (silence vs another word on the other side)."""
    groups: dict[str, list[float]] = {"sa": [], "sw": [], "ew": [], "es": []}
    for u in utts:
        al = raw[(u.speaker, u.name)]
        for i, (a, (_, rs, re_)) in enumerate(zip(al, u.words)):
            before = i == 0 or a.start - al[i - 1].end > 1e-6
            after = i == len(al) - 1 or al[i + 1].start - a.end > 1e-6
            groups["sa" if before else "sw"].append(rs - a.start)
            groups["es" if after else "ew"].append(re_ - a.end)
    m = {k: round(float(np.median(v)), 4) for k, v in groups.items()}
    return EdgeOffsets(m["sa"], m["sw"], m["ew"], m["es"])


def run_whisper(model_id: str, utts: list[Utterance]) -> tuple[dict, float, float]:
    from faster_whisper import WhisperModel

    spec = models.require(model_id)
    model = WhisperModel(str(spec.directory), device="cpu", compute_type="int8")
    pred: dict = {}
    errors = 0
    total = 0
    t0 = time.perf_counter()
    for u in utts:
        segments, _ = model.transcribe(u.audio, language="en", word_timestamps=True, beam_size=5, vad_filter=False)
        hyp = [w for s in segments for w in (s.words or [])]
        ref_norm = [spoken_form(w) for w, _, _ in u.words]
        hyp_norm = [spoken_form(w.word) for w in hyp]
        sm = difflib.SequenceMatcher(a=ref_norm, b=hyp_norm, autojunk=False)
        matched = []
        for a, b, size in sm.get_matching_blocks():
            for k in range(size):
                matched.append((hyp[b + k].start, hyp[b + k].end, a + k))
        # Word error count for context (substitutions + deletions + insertions).
        for tag, i1, i2, j1, j2 in sm.get_opcodes():
            if tag != "equal":
                errors += max(i2 - i1, j2 - j1)
        total += len(ref_norm)
        pred[(u.speaker, u.name)] = matched
    return pred, time.perf_counter() - t0, errors / max(1, total)


def boundary_errors(utts: list[Utterance], pred: dict, start_off: float = 0.0, end_off: float = 0.0):
    starts, ends = [], []
    for u in utts:
        for s, e, i in pred[(u.speaker, u.name)]:
            _, rs, re_ = u.words[i]
            starts.append(s + start_off - rs)
            ends.append(e + end_off - re_)
    return np.array(starts), np.array(ends)


def summarize(starts: np.ndarray, ends: np.ndarray) -> dict:
    both = np.abs(np.concatenate([starts, ends])) * 1000
    return {
        "n": int(both.size),
        "p50_ms": round(float(np.percentile(both, 50)), 1),
        "p90_ms": round(float(np.percentile(both, 90)), 1),
        "p95_ms": round(float(np.percentile(both, 95)), 1),
        "within_20ms": round(float(np.mean(both <= 20)), 3),
        "within_40ms": round(float(np.mean(both <= 40)), 3),
        "start_bias_ms": round(float(np.median(starts) * 1000), 1),
        "end_bias_ms": round(float(np.median(ends) * 1000), 1),
        "start_p90_ms": round(float(np.percentile(np.abs(starts), 90) * 1000), 1),
        "end_p90_ms": round(float(np.percentile(np.abs(ends), 90) * 1000), 1),
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("timit", type=Path)
    ap.add_argument("--systems", default="w2v2-fp32,phone-fc10,whisper")
    ap.add_argument("--json", type=Path)
    ap.add_argument("--fit", action="store_true", help="also refit the phone aligner's edge offsets on regions 1-4")
    args = ap.parse_args()

    utts = load_timit(args.timit)
    audio_s = sum(u.audio.size for u in utts) / SR
    fit = [u for u in utts if u.region <= 4]
    held = [u for u in utts if u.region > 4]
    print(f"{len(utts)} utterances, {audio_s:.0f} s of audio; fit on {len(fit)}, report on {len(held)}")

    report: dict = {"utterances": len(utts), "audio_s": round(audio_s, 1), "systems": {}}
    for name in args.systems.split(","):
        extra = {}
        if name == "w2v2-fp32":
            pred, secs = run_ctc("wav2vec2-base-960h", utts)
        elif name == "w2v2-int8":
            pred, secs = run_ctc("wav2vec2-base-960h-int8", utts)
        elif name == "phone-fc10":
            pred, secs, oov, edges = run_phone(utts, args.fit)
            extra["guessed_pronunciations"] = round(oov, 3)
            extra["edge_offsets_shipped_ms"] = {k: round(v * 1000, 1) for k, v in vars(SHIPPED_EDGES).items()}
            if edges is not None:
                extra["edge_offsets_refit_ms"] = {k: round(v * 1000, 1) for k, v in vars(edges).items()}
        elif name == "whisper":
            pred, secs, wer = run_whisper("whisper-small.en", utts)
            extra["wer"] = round(wer, 3)
        else:
            raise SystemExit(f"unknown system {name}")
        fs, fe = boundary_errors(fit, pred)
        start_off, end_off = -float(np.median(fs)), -float(np.median(fe))
        raw = summarize(*boundary_errors(held, pred))
        tuned = summarize(*boundary_errors(held, pred, start_off, end_off))
        everyone = summarize(*boundary_errors(utts, pred))
        entry = {
            "runtime_s": round(secs, 1),
            "realtime_factor": round(secs / audio_s, 3),
            "offsets_ms": {"start": round(start_off * 1000, 1), "end": round(end_off * 1000, 1)},
            "held_out_raw": raw,
            "held_out_fitted": tuned,
            "all_raw": everyone,
            # The phone aligner ships its offsets (fitted on regions 1-4), so its raw output is what users get.
            "pass": (raw if name == "phone-fc10" else tuned)["p90_ms"] <= GATE_P90_MS,
            **extra,
        }
        report["systems"][name] = entry
        print(f"\n{name}: {secs:.1f} s ({entry['realtime_factor']}x realtime)")
        for k, v in extra.items():
            print(f"  {k}: {v}")
        print(f"  offsets fitted on regions 1-4: start {entry['offsets_ms']['start']} ms, end {entry['offsets_ms']['end']} ms")
        for label, s in (("raw   ", raw), ("fitted", tuned), ("all160", everyone)):
            print(
                f"  {label} n={s['n']}  p50 {s['p50_ms']}  p90 {s['p90_ms']}  p95 {s['p95_ms']} ms"
                f"  | start p90 {s['start_p90_ms']} end p90 {s['end_p90_ms']}  bias {s['start_bias_ms']}/{s['end_bias_ms']}"
                f"  | <=20ms {s['within_20ms']:.0%} <=40ms {s['within_40ms']:.0%}"
            )
        print(f"  gate (p90 <= {GATE_P90_MS:.0f} ms): {'PASS' if entry['pass'] else 'FAIL'}")
    if args.json:
        args.json.write_text(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
