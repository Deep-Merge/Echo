# Echo — Desktop Implementation Plan

Version 1.0 · 2026-12-17 · Windows desktop first (Android later)
Source of requirements: [Echo-Specification.md](Echo-Specification.md). This plan turns it into a production build for Windows: product scope, design system, architecture, algorithms, data, pipelines, quality gates and a milestone schedule.

Starting point: the M0 audio spike is done (C++ engine with miniaudio, YIN pitch with voicing hysteresis, shared clock, Flutter FFI app, 20 native + 6 Dart tests, clock drift < 5 ms, pitch within ~8 cents of Praat on one phrase).

---

## 1. Product definition

### 1.1 What "premium" means for Echo

Premium is not decoration. For a speaking coach it means:

1. **Trustworthy** — every curve, word position and correction is measured, never faked. Uncertain evidence is shown as uncertain.
2. **Immediate** — replay starts in < 200 ms, feedback in < 2 s, no spinners in the practice loop.
3. **Calm** — one clear next action on every screen; the graph is quiet; motion is purposeful.
4. **Hands-free capable** — a full 15-minute session can run without touching the mouse.
5. **Crafted** — custom window chrome, consistent typography, keyboard-first, accessible, light and dark themes, no default Material look.

### 1.2 Release scope

| Release | Contents |
|---|---|
| **v1.0 — Premium core** | Onboarding + calibration, Today, Library, lesson import (audio, video audio-track, script → speech), transcript editor, **Studio** (aligned transcript + pitch rows, Shape/Timing views, stress, pauses, transport with loop/speed), practice modes **Listen, Echo, Build up, Blind recall**, hands-free auto practice, comparison engine + grounded coaching cues, Review scheduler, Progress, starter pack, Settings, `.echo` lesson packs, backup/restore, signed installer |
| **v1.5 — Depth** | Modes **Melody, Shadow, Contrast**; Pronunciation Lab (listening drills: TH, V/W, R/L, flap T, schwa, final consonants, linking); optional AI coach (natural-language rewrite of measured evidence, personalised lesson scripts); live pitch overlay (hidden by default) |
| **v2.0 — Mastery** | Validated phoneme assessment for selected contrasts; **Role-play** conversation (speak freely, transfer patterns); adaptive curriculum from recurring weaknesses; Android client sharing the native engine |

Everything below specifies v1.0 in full and v1.5/v2.0 at architecture level so v1.0 does not block them.

### 1.3 Non-goals for v1.0

No accounts, no cloud sync, no browser client, no numerical "accent score", no phoneme correctness claims, no Android build.

---

## 2. Design system — "Quiet Studio"

### 2.1 Principles

- **The voice is the hero.** Chrome recedes; transcript and curves own the canvas.
- **One accent per meaning.** Lavender = reference speaker, peach = you. Never used for decoration.
- **Evidence on demand.** Summary first; numbers, intervals and confidence one click away.
- **Never color alone.** Reference solid line, learner dashed line; every state has an icon or label.

### 2.2 Color tokens

| Token | Dark | Light | Use |
|---|---|---|---|
| `bg/base` | `#0D0F14` | `#F7F6F2` | Window background |
| `bg/raised` | `#13161D` | `#FFFFFF` | Panels |
| `surface/1` | `#181B23` | `#FFFFFF` | Cards |
| `surface/2` | `#20242E` | `#F0EFEA` | Hover, inputs |
| `line/subtle` | `#262A35` | `#E4E2DB` | Dividers, graph grid |
| `text/primary` | `#F5F4F0` | `#14161C` | Body |
| `text/secondary` | `#A3A5AE` | `#5C5F69` | Labels |
| `text/tertiary` | `#6E717C` | `#8C8F98` | Hints |
| `voice/reference` | `#A99BFF` | `#6B5BE0` | Reference curve, solid |
| `voice/learner` | `#FFAD87` | `#D9663A` | Learner curve, dashed |
| `state/record` | `#FF5C5C` | `#D83A3A` | Recording only |
| `state/success` | `#7ED9B5` | `#1F8A63` | Matched, completed |
| `state/caution` | `#F2C66D` | `#A67412` | Limited evidence |
| `focus/ring` | `#C9C0FF` | `#4B3BD0` | Keyboard focus, 2 px |

All text pairs must pass WCAG AA (4.5:1). An automated contrast test covers every token pair (§11).

### 2.3 Typography (all SIL Open Font License, bundled — no runtime font downloads)

| Role | Font | Size / weight |
|---|---|---|
| Display (Welcome, lesson titles) | **Fraunces** (soft optical serif) | 40/48, 600 |
| Transcript in Studio | **Inter Display** | 30/40, 500; stressed syllable 700 |
| UI headings | Inter | 20/28, 600 |
| Body | Inter | 14/22, 400 |
| Caption | Inter | 12/16, 500 |
| Numbers, timings | **JetBrains Mono** | 12/16, tabular figures |

Text scale follows Windows text-size settings (100–200 %) without clipping (golden-tested at 100 %, 150 %, 200 %).

### 2.4 Space, shape, depth, motion

- 4 px grid; spacing scale 4, 8, 12, 16, 24, 32, 48, 64.
- Radius: 6 inputs, 10 cards, 14 dialogs, full for pills.
- Depth by surface tone, not shadows; one soft shadow only for floating layers (menus, palette).
- Window background uses **Windows 11 Mica** (falls back to `bg/base` on Windows 10).
- Motion: 120 ms (hover/press), 200 ms (panels), 320 ms (screen transitions), easing `cubic(0.2, 0, 0, 1)`. Respect "reduce motion": transitions become fades ≤ 100 ms; no pulsing.
- Playback cursor and curves update every frame from the native clock; no tweening of measured data.

### 2.5 Iconography, imagery, sound

- **Icons:** Phosphor (MIT), regular weight at 20 px, duotone only for empty states.
- **Photography** (Welcome, onboarding, starter-pack covers only): sourced from Unsplash/Pexels under their free licenses, then **graded into the Echo palette** by a reproducible script (`tools/grade_images.py`: desaturate → lavender-to-peach gradient map → grain 2 % → WebP). Every file is listed with photographer, source URL and license in `assets/images/ATTRIBUTION.md`. Brief: [heroimgs.md](heroimgs.md).
- **Generated covers:** every user lesson gets a procedural cover drawn from **its own pitch contour** (lavender stroke on a dark gradient, seeded by the lesson id). No stock photo needed; each cover is unique and meaningful.
- **Sound cues** (optional, default on in hands-free mode): soft count-in tick, record-start and record-stop tones at −24 dBFS, never recorded into takes (cue ends before capture pre-roll starts).

### 2.6 Window and navigation

- Frameless window with custom 40 px title bar (app mark, breadcrumb, command palette button, window controls with Windows 11 snap layouts).
- Minimum size 1100 × 720; remembers size, position, monitor and maximized state.
- Left navigation rail: **Today, Library, Studio, Review, Progress**; Settings at the bottom. Rail collapses to icons below 1280 px.
- **Command palette** (`Ctrl+K`): jump to lesson, sentence, screen or action.
- Full keyboard map (§5.4); every action reachable without a mouse; visible focus ring.

---

## 3. Screens

Each screen ships with designed states: **first use, empty, loading (skeleton), offline, error, and populated.**

### 3.1 Welcome and onboarding (first run)

1. **Welcome** — full-bleed graded photo, wordmark, one line ("Hear it. See it. Say it."), button **Try a 30-second lesson** → plays a bundled lesson in a guided Studio. No model download required.
2. **Goal** — choose focus: Meetings & work · Interviews · Everyday conversation · Pronunciation basics; daily minutes 5 / 10 / 15 / 20.
3. **Microphone** — device picker, live level meter, 3 s quiet-room sample (noise floor), then read a short phrase aloud (sets **your pitch baseline** and checks clipping). Playback of the sample. Skippable.
4. **Headphones** — recommended for Shadow and hands-free; latency check (§6.3) runs here when headphones are chosen.
5. Done → Today.

### 3.2 Today

```
┌──────────────────────────────────────────────────────────────────┐
│ Good morning                                    ◷ 15-min plan    │
│ ┌────────────────────────────┐  ┌──────────────────────────────┐ │
│ │  CONTINUE                  │  │ Today's plan                 │ │
│ │  Project update · line 3   │  │ ● Recall yesterday   2 min   │ │
│ │  [cover]        ▶ Resume   │  │ ○ Melody             3 min   │ │
│ └────────────────────────────┘  │ ○ Imitate 3 groups   4 min   │ │
│                                 │ ○ Speak without hints 3 min  │ │
│ Due for review (6)    ▸         │ ○ Fresh answer       2 min   │ │
│ Focus this week: falling ends   │ ○ First vs best      1 min   │ │
│                                 │   [Start hands-free ▶]       │ │
│                                 └──────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────┘
```

Plan = spec §08 routine, generated from due Review items, the chosen goal and recurring weaknesses (only after repeated evidence). Missed days are neutral (no streak guilt).

### 3.3 Library

Grid/list toggle, procedural or photo covers, search across title, transcript words, tags and speaker; filters: Favorites, Recent, Starter pack, Imported, Script, Needs review, Failed. Job progress shows inline on the card while a lesson is being prepared (ready groups are already playable). Context menu: rename, tags, duplicate, export `.echo`, archive, delete (with "keep my takes" choice).

### 3.4 New lesson

Tabs: **Audio/Video file** · **Script** · **Record reference** · **Open .echo pack**. Drag-and-drop anywhere on the window imports. Shows detected duration, format, estimated processing time on this PC, storage needed; then runs the job in the background (§7).

### 3.5 Editor

Waveform + transcript + group boundaries with draggable handles; uncertain words underlined in `state/caution`; split / merge / trim; preview around a cut; speaker labels; spoken-form review for numbers, acronyms and names (script lessons); undo/redo; version history (revisions). Saving re-runs only affected alignment and analysis.

### 3.6 Studio (the heart)

```
┌ ◂ Library / Project update ─────────────────── ⌘K ─ □ ✕ ┐
│ GROUPS        │  SENTENCE 2 OF 6 · Echo mode                 │ COACH          │
│ ✓ 1 Thanks…   │                                              │ ● Ending       │
│ ● 2 I've got… │   I've got a quick  UP·date  ↗               │ Keep your voice│
│ ○ 3 and ONE…  │  ╭──────────────────────────────────────╮    │ up through     │
│ ○ 4 …         │  │   ___/‾‾‾\__        ___/‾‾            │    │ "update."      │
│               │  │  - - -/‾‾\- - - -  - - -\_ _          │    │ [Hear original]│
│ ☆ favorites   │  ╰──────────────────────────────────────╯    │ [Hear mine]    │
│               │   ▮▮  ▮▮▮▮   ▮▮   ▮▮▮▮▮▮▮  timing strip      │ [Try again]    │
│               │   Shape view │ Timing view                   │ ▸ Evidence     │
├───────────────┴──────────────────────────────────────────────┴────────────────┤
│ ◀  ▶ Original  ◉ Mine  ⇄ Both │ ⟲ ×2 │ 0.85× │ gap 0.6 s │ ● REC │ hints ◐ │
└───────────────────────────────────────────────────────────────────────────────┘
```

- **Groups column** (264 px, collapsible): sentences → thought groups, status (new / practiced / matched with help / recalled independently), favorites.
- **Stage:** each wrapped row = words placed at their **spoken intervals** + its own pitch graph directly below + optional timing strip (syllable durations and pauses). Stressed syllables bold; rise/fall/level/fall-rise marks only where measured; shaded pauses with duration on hover; unvoiced gaps left empty.
- **Views:** Shape (learner time warped onto reference word anchors) and Timing (both on real elapsed seconds). Active view always labelled.
- **Interactions:** click word = audition with 150 ms context; drag across words = A–B loop; double-click group = repeat; drag cursor = scrub; `Ctrl+wheel` = zoom around selection; hover = time + relative pitch.
- **Coach panel** (340 px): one cue at a time, with the three actions **Hear original · Hear mine · Try again**, expandable evidence (intervals, measurements, confidence). States: listening only, recording, comparing, insufficient evidence.
- **Transport bar** (always visible): original/mine/both (alternate), repeat 1/2/3/5/∞, speed 0.5–1.25× pitch-preserving, response gap, record, undo last take, favorite, hide hints.

### 3.7 Review

Queue of saved difficult moments due today: each card replays reference + your best take, then you speak without hints. Actions: Recalled ✓ · With help · Skip · Snooze · Dismiss incorrect feedback (feeds the false-correction metric).

### 3.8 Progress

Calm analytics, never a single score: active speaking minutes vs listening minutes; independent recalls over time; repeat trouble spots; pause and ending-direction trends on comparable tasks; **first vs recent audio** side by side for the same line. Every chart shows sample size; insufficient history is stated, not charted. Export CSV.

### 3.9 Settings

Audio (input/output device, levels, latency calibration, headphones mode, sound cues), Practice (defaults for listens, speed, gap, retries, auto-advance), Appearance (theme system/dark/light, text size, reduce motion), Processing (models installed, download/remove, CPU/GPU, storage use), AI coach (off by default; provider key; what is sent), Data (retention: all takes / selected / metrics only, export, backup, restore, delete all), Diagnostics (opt-in local logs, open logs folder), About + licenses.

---

## 4. Architecture

```
┌─────────────────────────── Flutter app (Dart) ───────────────────────────┐
│ UI (features/*) ── Riverpod state ── Domain services ── Repositories (Drift)│
│        │                     │                    │                        │
│   Timeline renderer     Practice engine      Job orchestrator              │
│   (CustomPainter)       (state machine)            │                       │
└────────┼─────────────────────┼─────────────────────┼───────────────────────┘
         │ FFI (sync + NativeCallable events)        │ JSON-lines over stdio
┌────────▼─────────────────────▼──────┐   ┌──────────▼─────────────────────────┐
│ echo_native (C++17 DLL)             │   │ echo_worker (Python 3.12, bundled) │
│ audio I/O · clock · transport ·     │   │ transcription · forced alignment · │
│ time-stretch · VAD · features ·     │   │ syllabification · TTS · model mgr  │
│ comparison engine                   │   │ optional AI coach client           │
└─────────────────────────────────────┘   └────────────────────────────────────┘
```

### 4.1 Technology decisions

| Area | Choice | Why |
|---|---|---|
| UI | Flutter 3.44+, Dart 3.12 | Existing skill, one codebase for Windows now and Android later |
| State | **Riverpod 3** (+ `freezed` immutable models) | Testable, explicit dependencies, no global singletons in UI |
| Navigation | **go_router** | Deep links for command palette and restore-last-position |
| Database | **Drift** (SQLite) with versioned migrations | Type-safe queries, migration tests, reactive streams |
| Window | `window_manager` + `flutter_acrylic` (Mica) | Frameless custom chrome, size/position persistence |
| Secrets | `flutter_secure_storage` (Windows DPAPI / Credential Manager) | API keys never in files or logs |
| Native audio | **miniaudio** (public domain/MIT-0) | Already proven in M0; WASAPI on Windows, AAudio later |
| Time-stretch | **Signalsmith Stretch** (MIT) | High quality pitch-preserving 0.5–1.25×, permissive license |
| Pitch | Echo YIN + hysteresis (own code) | Already validated; Praat used only as offline reference |
| Transcription | **faster-whisper** (MIT), `small.en` default, `medium.en` optional, CPU int8 | Accurate English, offline, word timestamps |
| Forced alignment | Decision gate D3-A (§7.4): **torchaudio wav2vec2 CTC** vs **Montreal Forced Aligner** | Choose by measured boundary error, not reputation |
| Syllables & dictionary stress | **CMUdict** (BSD-style) + `g2p_en` (Apache-2.0) for unknown words | ARPAbet with stress digits |
| Speech synthesis | **Kokoro-82M** via `kokoro-onnx` (Apache-2.0 / MIT), US voices | Natural local TTS that returns real audio |
| VAD / end of speech | Native energy + spectral flatness with hangover; Silero VAD (MIT, ONNX) in v1.5 if needed | Fast, no model required for v1.0 |
| Worker packaging | python-build-standalone + `uv` lockfile, shipped inside the app folder | Reproducible, no system Python needed |
| AI coach (v1.5, optional) | Claude API via the official `anthropic` Python SDK in the worker; default model `claude-opus-5-5` | Grounded rewriting and lesson generation; key stays out of Dart UI |
| Installer | **Inno Setup** + code signing | Uninstall with data-retention choice, per-user install |
| CI | GitHub Actions `windows-latest` | analyze, tests, native tests, build, golden tests |

### 4.2 Repository layout

```
apps/echo/                   Flutter desktop app
  lib/app/                   bootstrap, router, theme, window chrome
  lib/design/                tokens, typography, components (EchoButton, Panel, Pill, ...)
  lib/features/<feature>/    today, library, new_lesson, editor, studio, review, progress, settings, onboarding
  lib/domain/                entities, value objects, practice state machine, scheduler, coaching rules
  lib/data/                  drift database, DAOs, repositories, file store
  lib/platform/              native engine adapter, worker client, secure storage
  test/ integration_test/ goldens/
native/analysis/             echo_native plugin (C++ engine + Dart bindings)
  src/audio/ src/dsp/ src/analysis/ src/compare/ src/third_party/ src/tests/
workers/echo_worker/         Python worker (pyproject, uv.lock, src/, tests/)
tools/                       grade_images.py, eval harness, packaging scripts
assets/                      fonts, images (+ATTRIBUTION.md), starter pack, sounds
fixtures/                    licensed audio, synthetic contours, expected outputs
_docs/                       spec, this plan, ADRs (adr/NNNN-title.md), QA matrix, privacy
installer/                   Inno Setup script
```

### 4.3 Process and threading model

- **UI isolate**: rendering and input only. Never blocks on I/O or analysis.
- **Native audio threads** (miniaudio): real-time callbacks, lock-free; no allocation, no locks.
- **Native analysis**: called from a Dart worker isolate (`Isolate.run`) — feature extraction and comparison for a 5 s phrase target < 150 ms.
- **Native → Dart events** via `NativeCallable.listener`: capture started/stopped, speech end detected, device lost, playback finished.
- **Python worker**: one long-lived child process started on demand, killed after 5 min idle; jobs are cancellable; crash → restart and resume from checkpoint.

---

## 5. Native engine (C++) — full scope

### 5.1 Audio

| Capability | Detail |
|---|---|
| Devices | Enumerate input/output, select by id, follow Windows default, hot-plug events, graceful device-lost handling (pause session, never silently restart recording) |
| Clock | Single playback clock from frames handed to the device minus measured output latency; exposed as microseconds |
| Transport | Play range, A–B loop, repeat N/∞ with response gap, alternate original/mine/both, per-source volume |
| Time-stretch | Signalsmith Stretch at 0.5–1.25×; clock maps stretched output back to source time so cursor and words stay aligned |
| Capture | 48 kHz f32 mono, 300 ms pre-roll ring buffer (keeps initial consonants), level/peak/clipping meter, max 120 s |
| End of speech | Speech onset + trailing silence ≥ 700 ms (adjustable) after ≥ 300 ms of speech; manual stop and "extend" always available |
| Quality flags | Clipping %, noise floor, SNR estimate, dropouts, playback leakage (cross-correlation with what was playing) |
| Latency calibration | Loopback click test (speakers → mic) to measure round trip; stored per device pair |
| Sound cues | Mixed into output only, never into capture |

### 5.2 Analysis features (per media, cached)

- Pitch (done): 10 ms hop, Hz + confidence + voiced mask; speaker-relative semitones.
- Intensity (dB, 10 ms), spectral flatness (voicing aid).
- Pauses: silent intervals ≥ 120 ms not explained by stop closures (checked against aligned phones).
- Syllable nuclei: intensity peaks inside voiced regions, constrained to aligned syllable spans when available.
- Prominence per syllable: z-scored combination of pitch excursion, nucleus duration (vs syllable-type expectation) and intensity — loudness alone never establishes stress.
- Rates: speaking rate (syllables/s incl. pauses) and articulation rate (excluding pauses).
- Speaker baseline: robust median of reliable voiced frames from calibration or passage; fallback to phrase with "short sample" flag.

### 5.3 Comparison engine (per attempt)

1. **Gate**: signal quality, speech present, content match (word recognition on the take when available). Fail → explain and offer retake; never count as a failed attempt.
2. **Anchors**: matched word boundaries (reference ↔ take) from alignment of the take to the expected text; insertions/omissions/repetitions flagged and excluded.
3. **Time map**: monotonic piecewise-linear between anchors (Shape view); constrained DTW only if decision gate D4-B shows better agreement with human judgments. Never warp across missing words, long pauses or speaker changes.
4. **Dimensions** (each independent, each with coverage + confidence):

| Dimension | Measure | Output example |
|---|---|---|
| Melody | Direction per word/syllable span (rise/fall/level), turning points, final contour of last reliable voiced nucleus | "reference rises on *update*, yours falls" |
| Pitch range | p90 − p10 semitones per phrase | "your range is 4.1 st, reference 7.8 st" |
| Emphasis | Most prominent syllable per group; prominence rank agreement | "stress on *QUICK* instead of *UP*date" |
| Rhythm | Inter-prominence intervals ratio, syllable duration ratios | "*looking forward* compressed" |
| Pauses | Missing / extra / length difference at matched boundaries | "extra 420 ms pause after *looking*" |
| Pace | Speaking + articulation rate ratio | "15 % slower overall, same pauses" |
| Linking (v1.5) | Gaps at word junctions that are joined in reference | "gap between *got* and *a*" |

5. **Result** = structured evidence list; missing metrics stay missing (never zero).

### 5.4 Keyboard map (defaults, remappable)

`Space` play/pause · `R` record/stop · `A` alternate original/mine · `L` loop selection · `←/→` previous/next group · `↑/↓` previous/next sentence · `1–5` repeat count · `[ ]` speed −/+ · `H` hide hints · `S` Shape/Timing view · `Enter` Try again · `Esc` cancel · `Ctrl+K` palette · `Ctrl+Z` undo last take. Disabled while typing in text fields.

---

## 6. Practice engine and coaching

### 6.1 State machine

```
ready → preview(listen ×N) → countdown → capture → check_signal
      → align → compare → coach → { retry | continue | finish }
any state → paused (device lost, window minimized during capture, user)
```

Transitions persisted locally (resume after crash). One audio owner at a time. Stale callbacks after navigation are ignored by session id.

### 6.2 Modes (v1.0)

| Mode | Flow | Feedback |
|---|---|---|
| Listen | Whole sentence, then loop selected group; cursor + stress marks | None (no recording) |
| Echo | Listen ×2 → gap → imitate | Full comparison, one cue |
| Build up | Last group → previous + last → whole sentence | Joins and pauses first |
| Blind recall | Words and curve hidden → speak → reveal both | Comparison after reveal |

v1.5 adds Melody (hum; contour-only comparison via DTW on semitones, no words), Shadow (headphones required, lag measured separately, leakage flagged) and Contrast (choose a stressed word for a meaning; compare chosen emphasis).

### 6.3 Hands-free auto practice

Defaults from the spec: listens 2, speed 1.0×, short visual + optional sound cue, record until end of speech, feedback after every attempt, max 3 automatic retries then offer a shorter group or continue, auto-advance on match. A session of 15 minutes runs without input; `Space` pauses everything. Phone-call-style interruptions (device loss, mic muted by OS) pause and never restart recording silently.

### 6.4 Coaching rule engine

- Candidates from comparison evidence → filtered by confidence ≥ threshold and coverage ≥ 60 %.
- **Priority** = goal weight × magnitude (normalised per dimension) × confidence × recurrence bonus (seen in ≥ 2 sessions).
- Show **one** cue; others under "More observations".
- Each cue = category, words, reference interval, learner interval, confidence, observation, exercise, replay action (stored as `Feedback` row).
- Text comes from a **template library** (≈ 40 templates across dimensions, success, limited evidence), written to match the spec's tone:
  - Strong match — "Your voice lifted on *really* and settled on *here*. Try the whole line without the guide."
  - Different intent — "Your ending rose. The speaker's fell. Try the falling version if you want to match this take."
  - Limited evidence — "I couldn't track the end of *today*. Replay it or record just the last phrase."
- Optional AI rewrite (v1.5) receives only structured evidence and must return text referencing only provided words and intervals; validated, otherwise template is used.
- Scores: none in v1.0. Category scores only after calibration (§11.3).

### 6.5 Review scheduler

Intervals 1, 3, 7, 14, 30 days. Advance only on an **independent recall the learner accepts**; "with help" repeats tomorrow; difficulty shortens the unit (sentence → group). User can override any due date. States kept distinct: practiced · matched with help · recalled independently.

---

## 7. Lesson creation pipeline (Python worker + native analysis)

### 7.1 Job stages

```
queued → decoding → (transcribing | synthesizing) → aligning → segmenting
       → analyzing → needs_review | ready          (any stage → failed | cancelled)
```

Each job: source hash, pipeline version, checkpoint per stage, progress events, retry with recovery hints. Survives app restart. Groups are published as soon as they are analyzed.

### 7.2 Inputs

| Input | Handling |
|---|---|
| WAV / MP3 / FLAC / M4A / AAC / OGG | Copy to managed storage; decode with bundled **FFmpeg (LGPL build)** for formats miniaudio lacks |
| MP4 / MKV / MOV video | Extract audio track via FFmpeg; keep original only if user chooses |
| Script (TXT or paste) | Preserve display text; spoken-form review for numbers/acronyms/names; assign voice per speaker; Kokoro synthesis per paragraph; cache by (text revision, voice, settings) |
| Microphone reference | Record → treated like an audio import |
| Transcript + audio | Skip ASR; force-align provided text; flag omissions/extra words |
| `.echo` pack | Validate manifest, sizes, schema, hashes before extracting; detect duplicates |

Synthetic references are labelled **"Synthetic voice"** on the lesson, groups and graph legend.

### 7.3 Steps

1. **Decode** → 48 kHz playback copy + 16 kHz mono analysis copy; record time origin and channel mapping.
2. **VAD** → speech regions.
3. **ASR** (faster-whisper, word timestamps, confidence) unless transcript provided.
4. **Forced alignment** → word + phone intervals; syllables from CMUdict/g2p phones; low-confidence words flagged.
5. **Segmentation** → sentences (punctuation, pauses ≥ 350 ms, speaker change) → thought groups 2–6 s (syntax boundaries via punctuation + function-word heuristics, audible pauses, length); never split names, phrasal verbs or contractions; keep short replies intact.
6. **Features** (native) → pitch, intensity, pauses, nuclei, prominence, rates; stored as compact binary tracks.
7. **Cover** → procedural contour cover.
8. **Ready** or **needs review** (when ≥ 1 low-confidence word or uncertain boundary).

### 7.4 Decision gates inside the pipeline

- **D3-A Aligner:** build a 30-phrase hand-labelled boundary set (Praat TextGrids) from 3+ speakers; measure median and p90 word-boundary error for wav2vec2-CTC and MFA. Pick the one with p90 ≤ 40 ms and acceptable packaging; record as ADR.
- **D3-B ASR size:** compare `small.en` vs `medium.en` WER and runtime on this PC; default to the smallest that keeps WER ≤ 5 % on clear speech.

### 7.5 Models and storage

Model manager downloads on demand with checksums, resumable, shows size before download, stores in `%LOCALAPPDATA%\Echo\models`. Expected footprint: ASR small.en ~250 MB (int8), aligner 100–400 MB, Kokoro ~330 MB. Bundled lesson and first-run experience need **no** downloads.

---

## 8. Data model (Drift / SQLite)

Spec entities plus the gaps found in review:

| Table | Key fields |
|---|---|
| `profiles` | id, goal, daily_minutes, theme, text_scale, retention_policy, **baseline_hz**, baseline_measured_at, input_device_id, output_device_id, latency_us |
| `speakers` | id, lesson_id, label, **baseline_hz**, is_synthetic, voice_id |
| `lessons` | id, title, source_type, tags, cover_path, active_revision_id, status, favorite, archived, created_at, last_opened_at, last_position |
| `revisions` | id, lesson_id, original_text, spoken_text, media_id, voice, pipeline_version, created_at |
| `media` | id, relative_path, checksum, duration_us, channels, sample_rate, origin (import/tts/take), rights |
| `segments` | id, revision_id, parent_id, type (sentence/group/word/syllable/phone), speaker_id, start_us, end_us, text, confidence, dict_stress |
| `feature_tracks` | id, media_id, kind (pitch/intensity/...), extractor_version, hop_us, baseline_hz, cache_path, valid_mask_path |
| `attempts` | id, segment_id, revision_id, mode, speed, take_media_id, created_at, quality_json, status, **is_best** |
| `comparisons` | id, attempt_id, engine_version, time_map_blob, coverage, metrics_json, evidence_json |
| `feedback` | id, comparison_id, category, words, ref_start_us, ref_end_us, take_start_us, take_end_us, confidence, template_id, text, **user_reaction** (accepted/dismissed/applied_next_try) |
| `review_items` | id, segment_id, skill, due_date, interval_days, state, last_attempt_id |
| `sessions` | id, started_at, ended_at, plan_json, speaking_ms, listening_ms |
| `jobs` | id, operation, input_hash, version, stage, progress, checkpoint_json, error, retry_count |

All times in **microseconds** (int64), intervals start-inclusive / end-exclusive. Media files live in `%LOCALAPPDATA%\Echo\media\<lesson>\`; derived caches are rebuildable and can be cleared from Settings. A best take is never overwritten by a retry.

---

## 9. Optional AI coach (v1.5)

- Off by default; enabled in Settings with an Anthropic API key stored via DPAPI. Shows exactly what is sent (structured evidence and transcript text, **never audio**).
- Called from the Python worker with the official `anthropic` SDK; model `claude-opus-5-5`; refusal stop reason handled; on any error or invalid output, templates are used.
- Uses: (1) rewrite a selected template cue in more natural words, constrained to supplied words/intervals; (2) generate personalised scripts for the goal (e.g. "explain a delayed release to a client"), which then go through the normal script pipeline.
- Validation rejects any output mentioning words or timings not in the evidence.

---

## 10. Privacy, reliability, operations

- Local-only by default; no telemetry. Opt-in local diagnostics without raw speech, transcripts or file paths.
- Unmistakable recording indicator (red dot in title bar + transport); no background capture.
- Retention: keep all takes / selected takes / metrics only; session-only practice mode; deleting a lesson removes media, caches and queued jobs.
- Backup: encrypted `.echobackup` (AES-GCM, user passphrase) of database + selected media; restore with version check.
- Crash safety: SQLite WAL, atomic file writes (write temp → fsync → rename), job checkpoints, practice-state journaling.
- Performance budgets (measured on this PC, cold and warm separately): app start < 1.5 s warm; cached replay start < 200 ms; cursor drift < 50 ms after latency compensation; feedback < 2 s p95 for a 5 s phrase; Studio 60 fps with 12 rows; idle memory < 350 MB without models.

---

## 11. Quality strategy

### 11.1 Automated tests

| Layer | What |
|---|---|
| Native unit | DSP, pitch, prominence, pauses, time maps, comparison dimensions, spec §11 regression suite (all 12 items mapped to tests) |
| Native device smoke | Real devices: clock drift, capture, loopback latency, device loss |
| Worker | ASR/alignment contracts on fixtures, job resume, cancellation, pack validation (damaged/oversized/path traversal) |
| Dart unit | Scheduler, coaching priority, practice state machine, time axis, repositories (in-memory Drift), migrations (every version → latest) |
| Widget + golden | Every screen × {dark, light} × {100 %, 200 % text}; component gallery |
| Integration | `integration_test` on Windows: import → edit → practice → review → restart → recall |
| Accessibility | Semantics labels on all controls, Narrator smoke pass, contrast test over tokens |

### 11.2 Evaluation harness (`tools/eval`)

A versioned dataset **Echo-Eval** (licensed recordings + your own takes, 3+ voices, male and female, quiet and noisy, laptop mic and headset) with human labels: word boundaries, prominent syllables, ending direction, pauses. Reports: boundary error, prominence F1, direction agreement, pause precision/recall, **false-correction rate**, **abstention rate**. Every engine change runs the harness; a regression blocks the merge.

### 11.3 Calibration before scores

Numerical category scores are introduced only after ≥ 200 rated attempts show agreement with human ratings, separated by device, pitch range and noise. Until then: descriptive feedback only.

### 11.4 Definition of done (every milestone)

Working vertical feature · tests green in CI · goldens updated · empty/error/loading states designed and implemented · keyboard + Narrator check · migration test if schema changed · ADR for any significant choice · README run steps updated · list of unverified behaviour.

---

## 12. Milestones (desktop)

Estimates assume one developer working with Claude Code, ~20 h/week. They are planning estimates, not commitments; each milestone ends with a demo and a go/no-go review.

| # | Milestone | Duration | Deliverables | Exit test |
|---|---|---|---|---|
| **D0** | Audio spike | done | Native engine, pitch, shared clock, spike screen | 20 native + 6 Dart tests, drift < 5 ms |
| **D1** | Foundation & design system | 2 wk | git + CI, repo layout, design tokens, fonts, components gallery, custom window chrome + Mica, nav rail, command palette shell, theme switch, Drift schema v1 + migrations, logging, graded welcome images | Gallery goldens dark/light; app starts < 1.5 s; window state persists |
| **D2** | Engine v1 | 3 wk | Device selection/hot-plug, transport (loop, repeat, gap, alternate), Signalsmith speed, pre-roll, end-of-speech, quality flags, loopback latency calibration, intensity/pauses/nuclei/prominence, event callbacks | Device smoke + DSP tests; speed change keeps cursor within 50 ms |
| **D3** | Lesson pipeline | 4 wk | Python worker packaging, model manager, import (audio/video), ASR, aligner (gate D3-A), segmentation, job system with resume, Library + New lesson + Editor | 30-phrase boundary set p90 ≤ 40 ms; multi-speaker file becomes editable lesson; kill app mid-job → resumes |
| **D4** | Studio v1 | 4 wk | Aligned transcript rows + graphs, stress/pause/direction marks, Shape/Timing views, interactions, recording, comparison engine (gate D4-B), coach panel with templates, Listen/Echo/Build up/Blind recall | Spec §11 regression 1–7 pass; learner can hear and fix an indicated span without dev tools |
| **D5** | Script lessons | 2 wk | Kokoro TTS, voices, spoken-form review, synthetic labelling, re-generation creating new revision | Pasted paragraph → practicable lesson offline; old attempts keep original reference |
| **D6** | Practice system | 3 wk | Today plan, hands-free auto practice, Review scheduler, Progress, starter pack (30 reviewed lines), sessions | 15-minute hands-free session without input; restart → recall saved item |
| **D7** | Premium polish | 3 wk | Onboarding + calibration, procedural covers, motion pass, all empty/error states, light theme parity, accessibility pass, performance pass, sound cues | All screens goldens; Narrator pass; performance budgets met |
| **D8** | Release v1.0 | 2 wk | `.echo` export/import, encrypted backup/restore, retention settings, Inno Setup installer, signing, upgrade/rollback test, QA matrix, user guide | Clean install, upgrade with migration, offline launch, uninstall keep/remove data |
| **v1.5** | Depth | 6 wk | Melody, Shadow, Contrast, Pronunciation Lab drills, live pitch, AI coach | Each mode validated independently; unsupported feedback suppressed |
| **v2.0** | Mastery | — | Phoneme assessment pilot, Role-play, adaptive curriculum, Android | Defined after v1.5 usage data |

**v1.0 total: ~23 weeks** from today.

---

## 13. Content plan

- **Starter pack (30 lines):** greetings, interview introductions, project updates, blockers, client questions, meeting closings. Each line stores context, intent, transcript, reviewed boundaries, target skill, alternative delivery and a fresh-answer prompt.
- **Audio sources:** (1) recordings you commission or make with a native speaker friend (best), (2) **Mozilla Common Voice** clips (CC0) filtered for US accent and reviewed, (3) Kokoro voices clearly labelled synthetic. No scraped audio ships in the app; personal imports stay personal.
- **Pronunciation Lab (v1.5):** minimal pairs per sound with reference recordings and slow/natural playback.

---

## 14. Risks and mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Alignment accuracy too low for word-under-curve | Core promise fails | Gate D3-A with measured error; manual boundary editing always available |
| Prominence detection unreliable | Wrong stress advice | Show dictionary stress as hint; measured emphasis only above confidence; false-correction tracking |
| TTS prosody teaches unnatural intonation | Bad learning | Human recordings first; synthetic label; Kokoro checked against human delivery in eval |
| Python worker packaging size/complexity | Installer bloat, fragile | Models downloaded on demand; worker integration test in CI; pinned `uv.lock` |
| Laptop mic noise and echo | Bad pitch, false cues | Quality gate before compare; headphones recommendation; insufficient-evidence path |
| Scope creep | Never ships | Release table in §1.2 is the contract; new ideas go to v1.5+ backlog |
| Licensing of models/audio | Can't distribute | License inventory in `_docs/model-inventory.md`, checked per milestone |

---

## 15. Decision log (initial)

| ID | Decision | Status |
|---|---|---|
| ADR-0001 | Windows desktop first; Android after v1.5 | Accepted |
| ADR-0002 | Flutter + C++ native engine via FFI; Python worker for ML | Accepted |
| ADR-0003 | Riverpod + Drift + go_router | Accepted |
| ADR-0004 | No numerical scores until calibrated | Accepted |
| ADR-0005 | Forced aligner choice | Accepted with waiver (2026-12-20) — charsiu phone aligner, p90 45.2 ms vs 40 ms on TIMIT ([adr/0005](adr/0005-forced-aligner.md)) |
| ADR-0006 | Piecewise-linear vs DTW time map | Proposed (2026-12-20) — piecewise-linear ships in D4; gate D4-B waits for human ratings ([adr/0006](adr/0006-time-map.md)) |
| ADR-0007 | Default ASR model size | Open — gate D3-B |
| ADR-0008 | Comparison engine and coach in Dart | Proposed (2026-12-20) ([adr/0008](adr/0008-comparison-in-dart.md)) |

---

## 16. Immediate next steps (D1, week 1)

1. `git init`, `.gitignore`, first commit of D0; GitHub repo (private) + CI workflow.
2. Restructure `apps/echo/lib` into the §4.2 layout; keep the spike as a hidden Diagnostics screen.
3. Source and grade welcome/onboarding images per [heroimgs.md](heroimgs.md); add `ATTRIBUTION.md`.
4. Bundle fonts; implement tokens, typography and the first 12 components with a gallery screen and goldens.
5. Custom window chrome with Mica, nav rail, routing skeleton for all screens with designed empty states.
6. Drift schema v1 (§8) with migration test harness.
