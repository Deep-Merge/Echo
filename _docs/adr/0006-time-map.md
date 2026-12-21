# ADR-0006: Time map between the reference and a take

- **Status:** Proposed on 2026-12-20. Piecewise-linear ships in D4. Gate D4-B is deferred until there are human ratings to run it against.
- **Gate:** D4-B (Implementation Plan §5.3): use constrained DTW only if it agrees better with human judgments.

## Decision

The comparison maps reference time to take time with a **monotonic piecewise-linear map**. The knots sit at the start and end of every **matched** word; matches come from the take's own transcript (see `take.analyze`).

- A pause between two matched words maps onto the take's pause, so nothing is warped across a silence.
- Omitted and substituted words get no knots. Their reference spans are marked *unmapped*, and no dimension measures anything inside them.
- A knot that would make the map go backwards in either axis is dropped.
- Before the first knot and after the last, the map continues at slope 1.

There is no DTW in v1.0.

## Why not run D4-B now

D4-B compares two time maps by how well each agrees with people's judgments of the same takes. There are no such judgments yet:

- Echo has a single user.
- The spec asks for ratings from independent, speaker-disjoint raters before any scoring is calibrated (spec §07, plan §11.3).

Choosing DTW without that evidence would be the very guess the gate exists to prevent.

## Consequences

- **Timing view:** it shows real time on both sides. A take that is 300 ms late stays visibly late, as the spec requires.
- **Shape view:** it overlays the take through the map, so the shapes line up word by word.
- **Within a word:** the map is linear. A learner who holds the first syllable and rushes the second gets a slightly misplaced pitch comparison inside that word. The word-level direction measure (median of the first and last thirds of the voiced frames) is robust to this.
- **Knot accuracy:** it follows the aligner's (ADR-0005: p90 45 ms; about 40 ms between words).
- **Storage:** the map is stored per comparison as int64 pairs (`comparisons.time_map`). A later DTW map can be stored next to it under a new `engine_version`.

## Revisit when

- There are at least 100 rated takes, from more than one learner and more than one reference voice.
- Then run D4-B: piecewise-linear against Sakoe–Chiba-constrained DTW on semitones, with the same anchors as hard constraints.
