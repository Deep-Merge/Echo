# echo

English pronunciation and intonation practice. Specification: [_docs/Echo-Specification.md](_docs/Echo-Specification.md).

**Current stage: D4 Studio v1 built; waiting on a real-microphone check before D4 is closed.** Windows desktop only; Android is deferred. Plan: [_docs/Implementation-Plan.md](_docs/Implementation-Plan.md).

## Layout

| Path | What it is |
|---|---|
| `apps/echo/lib/app` | Bootstrap, router, window chrome (title bar, nav rail, command palette), preferences |
| `apps/echo/lib/design` | "Quiet Studio" tokens, typography, theme and components |
| `apps/echo/lib/features` | Screens: today, library, studio, review, progress, settings, gallery, diagnostics |
| `apps/echo/lib/data/db` | Drift (SQLite) schema v2 |
| `apps/echo/lib/data/jobs` | Import job runner: checkpoints every step, resumes after a crash or restart |
| `apps/echo/lib/data/lessons` | Lesson import (worker output → segment tree) and the editable lesson document (revisions) |
| `apps/echo/lib/platform/worker` | Client for the Python worker (JSON lines over stdio), locator, model downloads |
| `workers/echo_worker` | Python worker: decoding, Whisper transcription, forced alignment, speakers, syllables, thought groups |
| `tools/eval/aligner_gate.py` | Gate D3-A: word-boundary error of the aligners on TIMIT |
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

To install it on this PC (Start menu entry, removable from Settings > Apps), and again after each update:

```powershell
powershell -ExecutionPolicy Bypass -File tools\install_windows.ps1   # release build into %LOCALAPPDATA%\Programs\Echo
```

The installed copy shares lessons and settings with development builds (`%APPDATA%\dev.echo\echo`). Until the speech worker is bundled, its shortcut starts Echo in this checkout so it finds `workers\echo_worker\.venv`.

Shortcuts: `Ctrl+K` command palette · `Ctrl+1…5` Today, Library, Studio, Review, Progress · `Ctrl+,` Settings · `Ctrl+N` new lesson (or drop a file anywhere on the window).

Editor: `Space` play sentence · `←/→` word · `↑/↓` sentence · `S` split group before the word · `M` merge with the next group · `Enter` new sentence here · `P` preview the last cut · `C` the flagged word is right · `E` fix the words · `Delete` remove word · `Ctrl+Z / Ctrl+Y` undo/redo · `Ctrl+S` save (a new version; only retyped sentences are re-timed). Drag group boundaries and sentence edges on the waveform.

### Speech worker (lesson import)

Python 3.12. In development the app finds `workers/echo_worker/.venv` by itself (or set `ECHO_WORKER_PYTHON`).

```powershell
cd workers/echo_worker
py -3.12 -m venv .venv
.\.venv\Scripts\python -m pip install -r requirements.lock -e . pytest
.\.venv\Scripts\python -m pytest -m "not models"   # fast tests, no models
.\.venv\Scripts\python -m pytest                   # also runs the real models (Windows TTS voices)
```

Models download from **Settings → Models** (pinned revisions, checksums verified, resumable) into `%LOCALAPPDATA%\Echo\models`. Import needs speech recognition (Whisper small.en, 465 MB) and word timing (charsiu, 360 MB); speaker separation (25 MB) is optional.

End-to-end check with the real worker (import, kill mid-job, resume, edit and re-time):

```powershell
cd apps/echo
flutter build windows --debug
$env:ECHO_E2E_MEDIA = "C:\path\to\multi_speaker.m4a"
$env:PATH = "$PWD\build\windows\x64\runner\Debug;$env:PATH"
flutter test test/e2e --tags e2e
```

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

## Idiom sets (script lessons)

**Library → Write → Idiom set** (or New lesson → Script). Each idiom has a phrase, its meaning and example sentences, one per line. **Paste text** fills the cards from this format (a blank line between idioms; the meaning after `=`, `:` or ` - `; bullets and numbers are ignored):

```text
touch base = make brief contact
I just wanted to touch base and see if you had a chance to review the latest version.
Let's touch base next week.

hit the ground running = start fast and well
I'm ready to hit the ground running on day one.
```

Choose a voice (Heart, Bella and Nicole are women; Michael, Puck and Fenrir are men; all American English) and a speed (Fast 1.3×, Brisk 1.2×, Natural 1.0×, Relaxed, Slow; Brisk is the default for a new lesson, because the voice's own pace sounds slow next to real conversation; a lesson made at a speed no longer offered opens on the nearest one), then **Make lesson**. The draft is kept if you leave the page before that.

On the PC, the worker speaks every line with Kokoro, offline. The first time, it downloads the voice model (326 MB, Apache-2.0). Each line becomes its own sentence: the phrase alone, then each example. The lines are then timed and their melody measured like a recording, with no speech recognition needed because the text is known. A five-idiom set is ready in well under a minute. Lessons made this way are labelled *Idioms · Synthetic voice*, and the voice shows as, for example, "Heart (synthetic)".

In the Studio, an idiom lesson shows above the sentence which idiom it is, its meaning, and whether you are saying the phrase or an example ("IDIOM 2 OF 5 · EXAMPLE 1 OF 2"). In an example the idiom's words are highlighted, including forms like "touched base". The sentence list groups the lines under each idiom.

On the phone, **Library → Write → Idiom set** works the same way, but the PC voices the set: the phone sends it over the phone link, and downloads the lesson when it is ready.

**Write with AI**: Echo never calls an AI itself. This writes a prompt for ChatGPT or Claude from what is on the page: your idioms with their meanings and the examples you already have (or, with none, a request for 4–6 idioms on the lesson's title), how many examples you want, and an optional line about you (remembered). **Copy prompt**, paste it into the chat app, then paste its whole answer back into step 2 (in ChatGPT, use **Copy code**). The prompt asks for the answer in Echo's format inside one code block, and the reader is forgiving: code fences, bullets, numbering, bold, headings, quotation marks, "Example 1:" labels and the chat app's "Here are…" and "Let me know…" lines are ignored. Idioms already on the page get only the examples they don't have (and a meaning if theirs was empty); new idioms become new cards. **Paste text** does the same without the prompt.

**Editing an idiom lesson**: **Edit idioms** in the lesson card's menu, the quote button in the Studio toolbar, or (on the phone) Practice settings › Edit idioms. The page opens with the lesson's idioms, voice and speed. Add, change or remove idioms and examples, then **Save and re-voice**: the whole lesson is voiced again with the same lesson and job. The earlier version and your takes on it are kept in its history; the new one is what the Studio opens. On the phone the edit goes to the PC, as a new set does.

## Conversations (role-play lessons)

**Library → Write → Conversation** (or New lesson → Script). Type or paste a conversation, one line per turn, each starting with who says it:

```
Interviewer: So, how do you usually approach a new project?
You: Well, I like to touch base with the team first, just to make sure we're all on the same page.
```

An answer can have several sentences on its one line (`You: Sure. I led the redesign at my last job. We shipped it in March.`), or several paragraphs: lines and paragraphs without a name carry on the answer above them, up to a paragraph that reads like a chat app's note ("Let me know if…"). Each sentence can be up to 300 characters, and a conversation up to 120 sentences.

Once there are lines, the page shows them as **Lines**: one card per turn, the other person's on the left with a lavender edge, yours indented with a peach edge and numbered ("Your answer 2 of 4 · 3 sentences"). Type in any card to change it (Enter starts a new paragraph of the same answer); each card can switch who says it, add a line below it, or be deleted, and the buttons under the last card add a line by each person. **Text** shows the same conversation as one box of `Name: line` lines, to paste or type a whole conversation; switching back reads it into cards again.

The names say who speaks; they are never read aloud. Every person gets their own voice (the voice picker under **People**), and one of them is you: the person called "You" or "Me", otherwise the second to speak. **This is me** changes it. Up to four people. Under **Idioms to practise**, list the idioms the conversation is for, one per line (`touch base = check in briefly`); Echo warns about any your lines don't use.

**Write with AI** asks ChatGPT or Claude for a conversation: the situation (the title, or what you type), how many lines are yours (3, 4 or 6), how long your answers are (**1 sentence**, **2–3 sentences**, the default, or **3–5 sentences**, like a full interview answer; remembered), your idioms (or "choose 3–5"), and the line about you shared with idiom sets. The answer comes back as the lines, then `Idioms:` and `phrase = meaning` lines; pasting it replaces the conversation on the page and adds its idioms. As with idioms, the reader ignores code fences, bold names, bullets, quotation marks, wrapped lines and the chat app's notes.

The PC voices each line in its speaker's voice, with a short pause between turns. A turn of several sentences becomes one lesson sentence per sentence, with a shorter pause between them; a piece under three words (`Sure.`) stays with the next one, and `Dr.`, `Mr.`, `e.g.` or initials don't end a sentence. The lesson is labelled *Conversation · Synthetic voices*, and its people show by name.

In the Studio, a conversation is practised from your side:
- **Previous / Next** (and ← →) go through your lines only; the lesson opens on one of them. The header says "Your line 2 of 4".
- Above your line is the line it answers, with a button to hear it. In **Listen**, **Echo** and **Blind recall**, a round starts with that line, then your line plays (Echo) or you answer from memory (Blind recall). Build up, a selected group or a loop practise your line alone.
- A long answer is practised sentence by sentence: the header says "Your answer 2 of 4 · sentence 1 of 3", and every sentence of it shows the line it answers. A round plays that line before the answer's first sentence only.
- The idioms your line uses are listed with their meanings and highlighted in it.
- The sentence list shows the whole conversation; the other people's lines are muted. You can still open and practise them.
- The Library card counts only your lines ("5 of 5 practised"), since the other people's lines aren't yours to say.

**Mock conversation** (the button beside Hints, or `C`; on the phone, under your line) runs the whole conversation as a role-play once you know your lines: the other person's line plays, then you answer with no script on screen (a long answer is one answer, all its sentences at once), from memory or in your own words. A pause of about a second ends your answer (or press Enter / **That's my answer**), and the next line follows straight away; Esc ends it. **Show my lines** (or `H`) puts your line on screen while you answer, and **Hide my lines** takes it away again, at any moment; the choice is remembered. The report marks an answer given with your line on screen, so you can tell reading from recalling. The button turns orange once every line of yours has been practised.

Your answers are checked while the conversation goes on, and at the end a report covers the whole conversation:

- an overall match with the original (from the answers that kept to your lines), and Clarity, Intonation, Stress and Rhythm averaged over them;
- **Answer time** (from the end of their line to your first word), **Pace** against the original, and how many of your prepared words you said;
- a few plain sentences on what went well and what to work on;
- line by line: their line, what you said (as recognised), your prepared line, the score or "Own words", the one thing to work on, and buttons to hear your answer, the original, or go and practise that line.

**Play the whole conversation** (on the report) plays it back as it went: the other person's lines from the lesson and your answers from your recordings, in turn, with a short pause between turns. Each answer is trimmed to your speech, and every turn is brought to the same loudness, so the synthetic voice and your microphone sound alike. The speed buttons apply; press it again to stop.

An answer in your own words is judged on how clearly and readily you said it: its melody can't be laid over the original's. **Copy for AI feedback** copies the conversation as it went, with what you said under each prepared line, as a prompt for ChatGPT or Claude to judge the words. Every answer is kept as a take of its line (mode `role_play`), so it comes back in the Studio like any other.

**Edit conversation** (lesson card menu, the **Edit conversation** button in the Studio, or Practice settings on the phone) reopens the page: change any line, add lines or answers, or add sentences to an answer; **Save and re-voice** voices it again in the same lesson, keeping your earlier practice in its history. A lesson made before answers were split keeps one sentence per turn until it is re-voiced; takes of a turn that is split afterwards stay in its history but don't count for its new sentences. On the phone, the PC voices it.

Saving a script lesson in the Editor keeps each line's idiom or speaker; an idiom lesson saved there before this version gets its idiom labels back when it opens.

Every Library card has an icon for its kind beside the title: speech bubbles for a conversation, quotes for idioms, sound waves for audio, a clapperboard for video. The filters above the cards include **Audio**, **Idioms** and **Conversations**; the **Sort** button beside them sets the order, and it is remembered: **Last opened** (the default), **Newest first**, **Oldest first**, **Needs practice** (the least of it practised first), **Not practised lately** (never practised, then the longest since your last take, first: for review), or **Title A–Z**. Sorting for practice puts lessons still being prepared, or failed, last. Every card also shows the day the lesson was created (Today, Yesterday, Dec 17, or with the year if it is not this year). Hover it for the full date and time.

A synthetic voice is natural but is a model's reading: each line gets one neutral delivery. Use it alongside recordings of real speakers.

## Saved sentences (Review)

Save the sentences you want to keep practising into groups you name yourself, such as "Sentences" or "Idioms", and practise each group every day.

- **Make a group:** on **Review**, press **New group**, or name one in the Studio while saving a sentence.
- **Save a sentence:** press the heart beside it in the Studio. It sits next to the sentence number on the PC and at the top on the phone. Tap a group to put the sentence in it, or tap again to take it out. One sentence can be in several groups. The heart turns red while the sentence is saved anywhere.
- **Practise a group:** press **Practise** on Review. Echo puts the group together as one lesson, with each sentence cut from its own lesson's audio, and opens it in the Studio. Listen, Echo, Build up and Blind recall all work on it. Each sentence shows the lesson it came from, and an idiom sentence also shows the idiom and its meaning. The group is put together again only when its sentences change.
- **Daily:** each group shows when you last practised it (Practised today, yesterday, or n days ago).
- **Manage:** open a group to see its sentences and remove any of them. You can also rename or delete the group; the lessons the sentences came from stay.

### Your recordings

Every take you record is kept with its sentence, whichever way you opened it: from the Library, the Studio tab, or a group on Review.

- **In the Studio:** when a lesson opens again, your newest takes of each sentence (and each part you practised) come back. **Mine** plays them, the graph shows them over the original, and the coaching is the same as when you recorded them. Undo (`Ctrl+Z`) still removes a take for good.
- **Across groups:** a sentence practised in a group is the same sentence as in its own lesson. A take made in either place shows in both, and counts in the sentence list's marks and on the Library card.
- **On Review:** the mic button beside each saved sentence plays your newest recording of it. It is greyed out until you have recorded the sentence.

A sentence is known by its lesson and its words, so editing a sentence's words starts its recordings afresh. Takes recorded before this version count as practice but can't be reopened, because their analysis wasn't kept.

If a lesson is edited, its saved sentences are found again by their words. Deleting a lesson removes its saved sentences. Groups stay on the device where you made them, and the phone keeps its own.

## Android and the phone link

Build the APK on a PC with Flutter, the Android SDK, NDK and CMake (from Android Studio's SDK Manager):

```powershell
cd apps\echo
flutter build apk --release   # build\app\outputs\flutter-apk\app-release.apk
```

The launcher icon is Echo's, drawn by `python tools/app_icon.py --android` (the same drawing as the Windows icon): a square icon for old Android, and an adaptive icon for Android 8 and later, with a monochrome layer for themed icons on Android 13. A VPN that injects itself into other programs (Astrill's `ASProxy64.dll`) crashes Gradle's Java at the start of the build; quit it while building.

The phone plays, records, draws the melody and scores intonation, stress and rhythm by itself. It asks for the microphone the first time you record. It has no speech worker, so it gets lessons and the word check from Echo on your PC over the same Wi-Fi:

1. On the PC: **Phone & PC** (nav rail, above Settings) › turn on *Let my phone connect*. If Windows asks, allow Echo on private networks. The page shows a six-digit pairing code and this PC's Wi-Fi address (VPN, virtual and self-assigned adapters are skipped). If it shows the wrong one, type the right address in the box: Echo keeps it, and clearing the box goes back to the one it found.
2. On the phone: **Phone & PC** › *Find my PC*, or type the PC's address in the box and tap *Connect*; then type the code. The phone keeps the address for next time. If a VPN on the phone hides the PC from *Find my PC*, typing the address still works. Once paired, the PC card has the same box, for when the router gives the PC a new address.
3. *Get* copies a lesson to the phone. *Choose a file* sends audio or video to the PC; it prepares the lesson and the phone fetches it when ready.

While the PC is reachable, each take goes to it for the word check (Clarity); otherwise the comparison is approximate and Clarity is not judged.

On a phone (any window narrower than 600 dp) Echo has its own layout:
- Tabs at the bottom: Today, Library, Studio, Review, and More for Progress, Phone & PC and Settings.
- The Studio keeps the tabs. A one-line header holds the lesson, the sentence number (tap it for every sentence) and the practice mode as a chip (tap it for the four modes, each with what it is for). The sentence before and after the current one show dimmed; tap one to go there, or swipe the sentence. The melody spans the full width.
- Pinch with two fingers to zoom the sentence and the melody together. Echo keeps the zoom.
- Android's back button closes an open sheet first, then steps back: a lesson to the Library, any other place to Today. On Today, press back twice within two seconds to leave Echo.
- A slim bar at the bottom: the record button runs the round (listen, then speak), with Original and Mine on either side.
- After a take, one strip shows the match and the one thing to fix, with a button to hear that spot in the original. Tap the strip for the whole assessment in a sheet. Speed, repeats, countdown, gap, hints and text size are in the sliders sheet.

How it works (`apps/echo/lib/link/`): the PC runs an HTTP API on port 47821 and answers discovery broadcasts on UDP 47822. Pairing exchanges the code for a random token; the PC keeps only its hash, and every request but `/hello` and `/pair` needs it. Five wrong codes in a row replace the code. A lesson travels as its database rows plus two files (the job's `audio.wav` and the pitch track); downloading again updates the lesson and keeps the phone's own position, favourite and attempts. Traffic is plain HTTP on the local network.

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
- M4A/MP4 are not supported in the audio lab (miniaudio decodes WAV, MP3 and FLAC). Lesson import decodes them in the worker. From a video (MP4, MOV, MKV, WebM, AVI) only the audio track is kept: it is copied out unchanged into a Matroska audio file, and the picture is never stored.
- Microphone access on Windows follows Settings → Privacy → Microphone; a denial shows as a capture error.

## D4 status (2026-12-20)

Practise a lesson: **Library → open a lesson** (lessons with flagged words open in the Editor first). After that, **Studio** in the sidebar reopens the lesson you practised last, at the sentence where you stopped. Each Library card shows how many of its sentences you have practised and matched. Keys in the Studio:

| Key | Action |
|---|---|
| `Space` | Play / stop the original: the sentence, or the loop (the **▶ Original** button) |
| `Shift Space` | Play / stop my take: all of it, or with a loop the same words in it (the **▶ Mine** button) |
| `Enter` | Try again: the mode's whole round (Echo: listen ×2, gap, countdown, record) |
| `R` | Record now (stop while recording) |
| `A` | The original, then my take |
| `T` | The original and my take at the same time (the **▶ Together** button; on the phone, **Play together** under the result). Both start at the first word, at the same loudness; with a loop, the same words of each |
| `P` | Play lesson: every sentence of the lesson in turn, from the one you are on round to the one before it, over and over until you stop it. The selection follows what you hear; speed and the Timing gap apply (on the phone, **Play lesson** under the sentence) |
| `C` | Mock conversation, in a conversation lesson: their lines play, you answer each without the script, then a report on the whole conversation. Enter ends an answer, H shows or hides your lines, Esc ends the conversation |
| `L` | Loop the selection |
| `←` / `→` | Previous / next sentence |
| `↑` / `↓` | Previous / next thought group (back to the whole sentence after the last) |
| `1`–`5` | Repeat ×1, ×2, ×3, ×5, until stopped (the **Repeat** button switches until-stopped on and off) |
| `[` / `]` | Slower / faster (0.5–1.25×, pitch kept) |
| `H` | Hide all hints, just read the text (again: bring back your last choice) |
| `Esc` | Cancel (a take being recorded is discarded) or clear the loop |
| `Ctrl Z` | Undo the last take |
| `Ctrl −` / `Ctrl +` / `Ctrl 0` | Zoom the graph out / in / back to 100% (also Ctrl + mouse wheel, or the buttons by the legend); zooming out fits more of a sentence on screen, the sentence text above the graph included |

The graph shows the whole sentence on real time, wrapped into rows like lines of text: a short word gets a short stretch of line, pauses show as grey bands with ‖, and the practised part is bright while the rest is faint. After a take your line (peach, dashed) is drawn over the same words.

Mouse: click a word (in the script or under the graph) to hear it with 150 ms around it; drag across the graph (at least 24 px) to loop words; double-click to repeat a group. In the bar, **Previous** and **Next** change sentence and **Repeat** plays the sentence over and over. When Play is narrowed to one group or a loop (amber), the bar says so next to **Next**; click it to go back to the whole sentence.

Hints (the **Hints** menu): stress, word stress, pauses, and rise and fall can each be switched off, and the choice is remembered (a hint added later starts on). **Word stress** marks the stressed syllable of each key word, in colour with a dot above ("**ser**vices", "**Py**thon", "ex**pe**rience"), the way dictionaries do. The stress is the dictionary's (CMUdict), so it shows standard American stress, not how the speaker happened to say it. Small words the sentence doesn't lean on ("into", "about", "every") and one-syllable words are not marked, and a word whose spelling can't be matched to its syllables is left unmarked rather than marked wrong. With rise and fall off, the original's pitch line stays hidden until you record; a take is always compared on both lines, whatever the hints.

Assessment: on a wide window it has its own column to the right of the graph. It opens with the take's match with the original as a percentage, with its strongest and weakest aspect. Then come four bars with their own percentages: clarity (the words came through), intonation (each word's rise or fall, the melody's shape, the range), stress (the stressed word of each group) and rhythm (word lengths, pauses, pace). Each bar says Matched, Work on ‘word’, or not enough to judge. After the bars: the one thing to fix first with its listening buttons, the rest to fix, what you did well, and the evidence. An aspect the coach flags never scores as a full match, and one without evidence stays out of the overall. On a narrow window the assessment sits under the graph, with the bars and lists under Details.

Recording: **Timing** sets the countdown (off, 0.5–3 s; 1 s by default, remembered) and the gap between repeats. A take ends 0.7 s after you stop speaking, but only once you've said about half of what the original says; before that, a pause counts as reading on, and only 2.5 s of silence (or `R`) ends it.

Verified on this PC:

- Comparison engine: spec §11 regression items 1–5 on synthetic voices (`test/practice/compare_test.dart`); items 6–7 on the Studio with a fake engine (`test/features/studio_test.dart`) and goldens, including 1.5× and 2.4× text in narrow windows.
- `take.analyze` on a real worker: about 1.5 s for a 3 s take once models are loaded (about 3 s for the first). The Dart side parses a recorded reply (`test/fixtures`).
- 351 Flutter tests and 120 worker tests pass; the Windows debug build runs. An idiom set goes through the real worker and Kokoro into a lesson the Studio opens (`test/e2e/real_script_test.dart`), and a two-voice conversation through Kokoro and the aligner (`tests/test_tts.py`).

Not yet verified:

- **A real take through the microphone in the Studio.** Every engine call the Studio makes (`startCapture` with auto-stop, `saveWav`, `analyzeFull`, `playPlan` across both slots) is exercised by the Audio lab, but not in this sequence.
- Coaching thresholds are first guesses, versioned as `compare-1`; they need checking against real takes before category scores (ADR-0004).
- Gate D4-B (DTW against piecewise-linear) can't run without human ratings; ADR-0006 proposes shipping piecewise-linear. ADR-0008 (comparison in Dart) is proposed.
- Scrubbing by dragging the playhead, and fall-rise marks, are not built.

## D3 status (2026-12-18)

Verified on this PC:

- Three-speaker AAC file (TTS voices): 12/12 sentences assigned to the right speaker, 3 words flagged for review; killing the app mid-transcription and restarting resumes the job (`test/e2e`).
- Editor: split/merge/move group boundaries, trim, retype with real re-timing, speakers, undo/redo, version history and restore (unit, controller and widget tests).
- 121 Flutter tests (incl. goldens) and 81 fast worker tests pass.

Open:

- **Gate D3-A accepted with a waiver.** The charsiu phone aligner reaches p90 45.2 ms on held-out TIMIT against the 40 ms target (p50 14.3 ms); every alternative tried was worse, and boundaries can be adjusted in the Editor. ADR-0005 is Accepted. The plan's 30-phrase set from your own material is still to be built and measured.
- The worker is not yet bundled into a release build (`<exe>\worker\python.exe` is where the app will look).
- Recording a reference (D4) and `.echo` packs (D8) show as "arrives in …" tabs in New lesson. Script lessons (D5) are built as idiom sets; plain paragraphs, spoken-form review and re-voicing a lesson are not.

## Third-party licenses

| Component | License | Use |
|---|---|---|
| miniaudio 0.11.22 (`native/analysis/src/third_party`) | Public domain or MIT-0 | Audio I/O, decoding, WAV encoding |
| Signalsmith Stretch 1.4.0, Signalsmith Linear 0.6.6 | MIT | Speed change without pitch change |
| Inter, Fraunces, JetBrains Mono | SIL OFL 1.1 | Bundled fonts (`apps/echo/assets/fonts`) |
| Lucide icons (`lucide_icons_flutter`) | ISC | Icons |
| Riverpod, go_router, Drift, window_manager, flutter_acrylic, screen_retriever, shared_preferences, file_selector, path_provider, desktop_drop, crypto, uuid | MIT / BSD | App framework packages |
| faster-whisper, CTranslate2, PyAV, NumPy, ONNX Runtime | MIT / BSD / BSD / BSD / MIT | Speech worker |
| kokoro-onnx | MIT | Speaking script lessons |
| Kokoro-82M v1.0 (`onnx-community/Kokoro-82M-v1.0-ONNX`) | Apache-2.0 | Voice model and six American English voices |
| phonemizer, espeak-ng (via `espeakng-loader`) | GPL-3.0 | Letters to sounds for Kokoro. **Check before shipping a release**: bundling them makes the worker GPL-3.0 |
| Whisper small.en weights (Systran conversion); medium.en for offline evaluation only | MIT | Transcription |
| charsiu `en_w2v2_fc_10ms` | MIT | Forced alignment (phone frames) |
| WeSpeaker ResNet34 (VoxCeleb) | CC-BY-4.0 | Speaker separation |
| CMUdict | BSD-2-Clause | Pronunciations (`workers/echo_worker/src/echo_worker/data`) |
| Photography (`apps/echo/assets/images`) | CC0 (StockSnap) | Onboarding and starter-pack images; credits in `ATTRIBUTION.md` |
| Praat / parselmouth | GPL-3.0 | **Offline evaluation only, never shipped** |
