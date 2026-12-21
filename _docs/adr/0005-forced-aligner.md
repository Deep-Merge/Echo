# ADR-0005: Forced aligner

- **Status:** Accepted on 2026-12-20 with a waiver. The aligner misses the gate by 5 ms (p90 45.2 ms on held-out TIMIT); the owner accepted that result rather than hold D4.
- **Date:** 2026-12-17 (proposed), 2026-12-20 (accepted)
- **Gate:** D3-A (Implementation Plan §7.4): p90 word-boundary error ≤ 40 ms, and packaging we can live with.

## Decision

Echo aligns transcripts with **charsiu `en_w2v2_fc_10ms`**, a wav2vec2-base frame classifier that labels every 10 ms of audio as one of 39 ARPAbet phones or silence. It runs in the worker on onnxruntime, with our own Viterbi decoder. Pronunciations come from **CMUdict**, with spelling rules for words CMUdict doesn't have.

A word starts at its first phone and ends at its last. We then shift each boundary by a constant that depends on what is on its other side: silence or another word. The constants were fitted on half of the evaluation speakers.

## Measurements

### Test set

The 160-utterance TIMIT sample that NLTK redistributes: 16 speakers, 8 dialect regions, read speech, and 1,396 words with hand-labelled boundaries. It is used for evaluation only and is never shipped.

### Method

- Each aligner gets the reference transcript; Whisper uses its own transcript and is scored on the words that match.
- Constant offsets are fitted on dialect regions 1–4 (80 utterances) and reported on regions 5–8 (80 utterances).
- The phone aligner's shipped constants were fitted the same way, so its raw output is what users get.
- Reproduce with `tools/eval/aligner_gate.py`; full numbers are in [`../eval/aligner-gate-d3a.json`](../eval/aligner-gate-d3a.json).
- CPU: 28 threads, onnxruntime limited to 8.

| System | p50 | p90 | p95 | ≤ 40 ms | Time per second of audio |
|---|---|---|---|---|---|
| **charsiu fc 10 ms phones + Viterbi (as shipped)** | **14.3 ms** | **45.2 ms** | 73.2 ms | **87 %** | 0.049 s |
| wav2vec2-base-960h letters, CTC Viterbi, fitted offsets | 23.2 ms | 63.2 ms | 77.7 ms | 72 % | 0.033 s |
| same, int8 quantized | 24.9 ms | 63.9 ms | 87.5 ms | 73 % | 0.129 s (slower on this CPU) |
| faster-whisper small.en word timestamps, fitted offsets | 52.9 ms | 122.0 ms | 168.3 ms | 39 % | 0.434 s (includes transcription) |

None of the candidates meets p90 ≤ 40 ms.

### Where the remaining error is

- **Between two words**, the phone aligner's p90 is 40 ms. These boundaries are 80 % of the total and are the ones drawn under the pitch curve.
- **Next to silence** it is much worse: about 70 ms at the start of a phrase and about 95 ms at the end. The model keeps labelling the decay of a final sound, or the onset breath, as speech for 60–110 ms beyond where TIMIT's labellers drew the line. That is partly a labelling convention, not a timing error. For loops and phrase playback, a slightly late end is harmless; cutting a phrase early would not be.

### What else we tried on the same split

These changes did not move the held-out p90 below 44 ms:
- energy-based refinement of edges, with absolute and peak-relative thresholds;
- a penalty on silence;
- midpoint and separator-based placement for the CTC aligner.

We stopped there. Tuning further on 160 utterances would have fitted the test set rather than improved the aligner.

## Why not the alternatives

- **wav2vec2 letter CTC.** CTC fires one sharp spike per letter somewhere inside the sound, and silent letters make that worse. Its p90 is 18 ms worse, and it gives no phones. The plan needs phones for syllables and stress.
- **Whisper timestamps.** They come from cross-attention, not acoustics, and are 2.7× worse. Whisper stays the transcriber.
- **Montreal Forced Aligner.** Not measured. It is distributed through conda with Kaldi binaries and its own acoustic models: a separate environment we would have to bundle, update and start for each job, next to a worker that otherwise needs only onnxruntime. It was excluded on packaging grounds. If the gate must hold as written, measuring MFA on this split is the cheapest way to learn whether 40 ms is reachable on TIMIT at all.

## Packaging

- **Graph.** A *weightless* ONNX graph of 270 KB ships inside the worker: `echo_worker/data/phone_fc10ms.onnx`. `tools/models/export_charsiu.py` builds it and verifies it against torch, with a maximum error of 5e-5. Each of its 212 weights is an external-data reference, at an exact byte offset, into the publisher's own `model.safetensors`.
- **Weights.** The model manager downloads `model.safetensors` from `huggingface.co/charsiu/en_w2v2_fc_10ms`:
  - revision `089fc50e944b97ef30b3f7c190692baf1a0a958d` (the safetensors pull request, refs/pr/1);
  - 377,641,832 bytes;
  - sha256 `78b7a727fafa7e82c86623d68da643c237bd14c4ea0adf2ac12baa9c20ca00f6`.
- **No re-hosting.** We host no converted weights, and torch is never shipped.
- **Licences:**
  - charsiu: MIT (code repository; the model card has no separate licence). Confirm with the author before a public release.
  - CMUdict: BSD-2-Clause; vendored, gzipped, 0.9 MB.
  - onnxruntime: MIT.

## Consequences

- Every aligned word carries a confidence score (mean frame log-probability) and a `known` flag. The flag is false when the pronunciation was guessed from spelling.
- The Editor flags uncertain words, and manual boundary editing is always available. This is the mitigation in the plan's risk register.
- Phone intervals feed the syllable step directly, using CMUdict stress.
- Edge constants live in `phonealign.EdgeOffsets`. `aligner_gate.py --fit` reproduces them from data.

## Waiver

Gate D3-A asks for p90 ≤ 40 ms. The owner accepted 45.2 ms because:

- the median error is 14.3 ms, and every alternative measured was worse;
- the Editor lets the learner drag any group boundary and trim sentence edges, so a boundary that is off can be fixed where it matters;
- holding D4 for 5 ms would delay the Studio, where this timing is used.

## Open

1. The plan's gate set is 30 phrases from the user's own material, labelled in Praat, from 3 or more speakers. Build it once real lessons exist and re-measure; revisit this ADR if the result is clearly worse than on TIMIT.
2. If the gate must hold as written, the next candidates are:
   - fine-tune the classifier's edge behaviour on a small labelled set;
   - add a second-pass boundary refiner trained on TIMIT-like labels. This needs training data we don't have yet.
