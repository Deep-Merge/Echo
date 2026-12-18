# echo

English pronunciation and intonation practice. Specification: [_docs/Echo-Specification.md](_docs/Echo-Specification.md).

**Current stage: D2 audio engine done; D3 lesson pipeline next.** Windows desktop only; Android is deferred. Plan: [_docs/Implementation-Plan.md](_docs/Implementation-Plan.md).

## Layout

| Path | What it is |
|---|---|
| `apps/echo/lib/app` | Bootstrap, router, window chrome (title bar, nav rail, command palette), preferences |
| `apps/echo/lib/design` | "Quiet Studio" tokens, typography, theme and components |
| `apps/echo/lib/features` | Screens: today, library, studio, review, progress, settings, gallery, diagnostics |
| `apps/echo/lib/data/db` | Drift (SQLite) schema v1 |
| `apps/echo/test/goldens` | Screen golden images (dark + light) |
| `native/analysis` | Flutter FFI plugin `echo_native`: C++ audio engine + pitch analysis |
| `native/analysis/src/engine.cpp` | miniaudio devices, events, armed capture, calibration, C ABI |
| `native/analysis/src/player.cpp` | Play plans (loop, repeat, gap, alternate), Signalsmith speed 0.5–1.25×, clock |
| `native/analysis/src/endpoint.cpp`, `quality.cpp`, `prosody.cpp`, `loopback.cpp` | End of speech, take quality gate, intensity/pauses/syllables/prominence, latency measurement |
| `native/analysis/src/pitch.cpp` | Decimation, YIN pitch with voicing hysteresis, semitone normalization |
| `native/analysis/src/tests/` | Native unit tests, device smoke test, pitch dump tool |
| `tools/grade_images.py` | Downloads and grades photography into the Echo palette (`tools/images.json`) |
| `.github/workflows/ci.yml` | Windows CI: native tests, analyze, Flutter tests, release build |
| `_docs/` | Specification and notes |

## Run

Requirements: Flutter 3.44+, Visual Studio 2026 with "Desktop development with C++".

```powershell
cd apps/echo
flutter run -d windows            # debug
flutter build windows --release   # build\windows\x64\runner\Release\echo.exe
flutter test                      # unit, database, contrast and golden tests
flutter test --update-goldens test/goldens   # after intended visual changes
dart run build_runner build --delete-conflicting-outputs   # after editing Drift tables
flutter analyze
```

Shortcuts: `Ctrl+K` command palette · `Ctrl+1…5` Today, Library, Studio, Review, Progress · `Ctrl+,` Settings.

Native tests (CMake ships with Visual Studio; use its full path if `cmake` is not on PATH):

```powershell
cd native/analysis
cmake -S src -B build-tests -DECHO_BUILD_TESTS=ON
cmake --build build-tests --config Release
.\build-tests\Release\echo_pitch_tests.exe                 # synthetic fixtures, no devices
.\build-tests\Release\echo_dsp_tests.exe                   # player, speed clock, end of speech, quality, prosody, loopback
.\build-tests\Release\echo_engine_smoke.exe <phrase.wav>   # real speakers + microphone
.\build-tests\Release\echo_pitch_dump.exe <in.wav> <out.csv>  # compare with Praat offline
```

## Using the audio lab (Lab → Audio lab)

1. **Reference → Load file** (WAV, MP3, FLAC) or **Record**. Use a 2–6 second phrase.
2. **Mine → Record** (or press `R`) and say the phrase. With **Auto-stop after speech** on, recording ends by itself 0.7 s after you finish; takes keep 300 ms from before you pressed Record.
3. Both pitch curves appear in the Timing view, in semitones relative to each voice's own median. Lavender solid = reference, peach dashed = you. Dots are syllables; large dots are stressed syllables. Gaps = no voicing; silence is never bridged.
4. Click the graph to play from that point. **Speed** slows down without changing pitch; **Loop** repeats with a short gap; **Alternate** plays original, then yours. `Space` play/stop, `Esc` stop.
5. Each slot shows its syllables, pauses, pace and a quality check (clipping, level, room noise).

Choose speakers and microphone, test the microphone and measure latency in **Settings → Audio**. Latency measurement needs speakers: the microphone has to hear the test clicks.

Recordings are saved to `%APPDATA%\dev.echo\echo\takes\`.

## M0 status (2026-12-17)

Verified on this PC:

- 20/20 native pitch tests: cross-register equivalence (200/240/180 Hz vs 100/120/90 Hz), flat and inverted contours, 400 ms silence not bridged, unvoiced ending without artificial drop, 20 ms click rejected, 300 ms delay preserved, decimation time origin.
- 6/6 Dart tests for the time→x mapping (`x = left + width·(t−a)/(b−a)`).
- Device smoke test: playback clock drift 0.3–4.2 ms over 0.7 s; capture, WAV save and reload; analysis ≈ 8 ms per second of audio.
- Against Praat on one phrase (Windows TTS, male voice): 49 % vs 52 % voiced, median difference 7.6 cents on 175 shared frames, 2 gross disagreements.

Not yet verified / known limitations:

- **End-to-end output latency** is only the buffer estimate (30 ms). The cursor compensates for that, but driver and hardware latency need a loopback measurement.
- The pitch tracker was checked against Praat on **one synthetic voice**. It needs real human recordings across voices, microphones and noise before its thresholds are trusted.
- No word alignment yet, so no Shape view, word labels or coaching cues (M1).
- No pitch-preserving speed change (planned: Signalsmith Stretch, MIT).
- M4A/MP4 are not supported yet (miniaudio decodes WAV, MP3 and FLAC).
- Microphone access on Windows follows Settings → Privacy → Microphone; a denial shows as a capture error.

## Third-party licenses

| Component | License | Use |
|---|---|---|
| miniaudio 0.11.22 (`native/analysis/src/third_party`) | Public domain or MIT-0 | Audio I/O, decoding, WAV encoding |
| Signalsmith Stretch 1.4.0, Signalsmith Linear 0.6.6 | MIT | Speed change without pitch change |
| Inter, Fraunces, JetBrains Mono | SIL OFL 1.1 | Bundled fonts (`apps/echo/assets/fonts`) |
| Lucide icons (`lucide_icons_flutter`) | ISC | Icons |
| Riverpod, go_router, Drift, window_manager, flutter_acrylic, screen_retriever, shared_preferences, file_selector, path_provider | MIT / BSD | App framework packages |
| Photography (`apps/echo/assets/images`) | CC0 (StockSnap) | Onboarding and starter-pack images; credits in `ATTRIBUTION.md` |
| Praat / parselmouth | GPL-3.0 | **Offline evaluation only, never shipped** |
