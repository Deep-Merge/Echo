# echo

English pronunciation and intonation practice. Specification: [_docs/Echo-Specification.md](_docs/Echo-Specification.md).

**Current stage: M0 audio spike, Windows desktop only.** Android is deferred.

## Layout

| Path | What it is |
|---|---|
| `apps/echo` | Flutter desktop app (M0 spike screen) |
| `native/analysis` | Flutter FFI plugin `echo_native`: C++ audio engine + pitch analysis |
| `native/analysis/src/engine.cpp` | miniaudio playback/capture, shared clock, slots, C ABI |
| `native/analysis/src/pitch.cpp` | Decimation, YIN pitch with voicing hysteresis, semitone normalization |
| `native/analysis/src/tests/` | Native unit tests, device smoke test, pitch dump tool |
| `_docs/` | Specification and notes |

## Run

Requirements: Flutter 3.44+, Visual Studio 2026 with "Desktop development with C++".

```powershell
cd apps/echo
flutter run -d windows            # debug
flutter build windows --release   # build\windows\x64\runner\Release\echo.exe
flutter test                      # Dart unit tests
flutter analyze
```

Native tests (CMake ships with Visual Studio; use its full path if `cmake` is not on PATH):

```powershell
cd native/analysis
cmake -S src -B build-tests -DECHO_BUILD_TESTS=ON
cmake --build build-tests --config Release
.\build-tests\Release\echo_pitch_tests.exe                 # synthetic fixtures, no devices
.\build-tests\Release\echo_engine_smoke.exe <phrase.wav>   # real speakers + microphone
.\build-tests\Release\echo_pitch_dump.exe <in.wav> <out.csv>  # compare with Praat offline
```

## Using the spike

1. **Reference → Load file** (WAV, MP3, FLAC) or **Record**. Use a 2–6 second phrase.
2. **Mine → Record** (or press `R`), say the phrase, then stop.
3. Both pitch curves appear in the Timing view, in semitones relative to each voice's own median. Lavender solid = reference, peach dashed = you. Gaps = no voicing; silence is never bridged.
4. Click the graph to play from that point. `Space` play/stop, `Esc` stop.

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
| file_selector, path_provider | BSD-3-Clause | File picker, app data folder |
| Praat / parselmouth | GPL-3.0 | **Offline evaluation only, never shipped** |
