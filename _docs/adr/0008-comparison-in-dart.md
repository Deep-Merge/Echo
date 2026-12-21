# ADR-0008: Comparison engine and coach in Dart

- **Status:** Proposed on 2026-12-20, with milestone D4.
- **Context:** ADR-0002 puts signal processing in C++ (FFI) and ML in the Python worker. The comparison engine (plan §5.3) and the coaching rules (plan §6.4) belong to neither.

## Decision

Comparison and coaching are pure Dart, in `apps/echo/lib/practice/`, with no Flutter or FFI imports:

| Stage | Where |
|---|---|
| Frame tracks: pitch, confidence, intensity | C++ engine (`analyzeFull`, `.ecft` feature files) |
| What was said, word timing, syllables | Python worker, `take.analyze` (Whisper without a prompt, then the phone aligner) |
| Content match: expected words against heard words | Worker (edit distance on spoken forms) |
| Time map, dimensions, observations | Dart, `practice/compare.dart` |
| Cue choice and wording | Dart, `practice/coach.dart` and `coach_templates.dart` |

## Why

- **Small inputs.** A sentence has a few hundred frames and a dozen words. Dart computes a comparison in well under a millisecond, so nothing gains from native code.
- **Fast iteration.** The engine changes with every threshold tweak. In Dart those changes are hot-reloadable and unit-testable with synthetic voices (`test/practice/`), with no rebuild of the DLL and no worker restart.
- **The worker stays optional at comparison time.** Recomparing stored takes after an engine change needs only the stored tracks and word timings.

## Consequences

- Thresholds live in `compare.dart` and are versioned by `compareEngineVersion` (`compare-1`). Comparisons from different versions are not mixed in progress views.
- The worker does the word matching. Dart treats its `op` values as given and never re-matches.
- Android will reuse the engine as is.
