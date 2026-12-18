# Echo • Product and engineering specification
Version 1.0 | Windows desktop and Android | English speaking practice

## 01  Product contract

Echo helps a learner hear a speaking pattern, see exactly where it occurs, reproduce it in their own voice and use it in a new conversation. The first audience is an adult practicing American English for meetings, interviews and daily conversation.

The essential screen pairs each spoken phrase with a pitch graph directly below its words. Every actionable correction can be heard, located and retried. A lower voice can match a higher voice. Success means being able to use the pattern without looking at the graph.

**Confirmed scope** — Text and audio input, transcription, sentence and phrase repetition, aligned graphs, stress, pauses, pronunciation and intonation feedback, recording, comparison, packaged Windows and Android apps. No browser client.

**Recommended decisions** — Flutter for both clients. Windows first with Android feasibility tested immediately. Local practice and storage by default. Optional remote processing for expensive tasks. Claude Code in VS Code is the development assistant. A runtime Claude integration is optional. No mandatory subscription or account for local practice.

**Release boundaries** — R1 delivers the complete listen, record, compare and review cycle, including text synthesis and audio transcription on Windows and Android practice using portable prepared lessons. R2 adds independent Android lesson creation, validated sound-level feedback, live guidance and optional cloud services. R3 adds conversational transfer, personalized lesson generation and advanced progress analysis. Keep all as separate capabilities with explicit availability.

## 02  A complete lesson

Example script for a meeting, with suggested phrasing before any audio exists.

> Thanks for making TIME / I’ve got a quick UPdate / and ONE question about the release.

1. Paste the text, choose a US English voice, preview two deliveries and save one. Preserve the words. Offer optional edits separately.
2. Listen to the whole sentence at normal speed. Echo analyzes the saved audio. Suggested marks give way to observed delivery. The speaker may stress different words.
3. Select “I’ve got a quick update.” Tap “update” to hear it with a little context. See the prominent syllable and the direction of the pitch through the end.
4. Listen twice, first at normal speed, then at 0.85×. Hum the melody once. Speak the phrase at a comfortable pitch.
5. Compare the recordings. Suppose the reference rises on “update” to signal continuation and the learner falls early. Echo says “Keep your voice up through ‘update.’ Leave room for the question that follows.” Highlight the relevant interval and offer Hear both.
6. Retry the phrase, then reconnect it to “and one question.” Hide the curve and say the whole sentence.
7. Transfer the pattern to “I’ve got a quick demo and two questions about testing.” Have the learner choose the words to emphasize. Review intent and flow without forcing the old contour onto different words.
8. Save the best take, schedule a next-day recall and keep the learner’s last position.

All examples in this specification are illustrative. Never ship illustrative measurements as recorded results.

## 03  Entry points and screens

| Screen | Primary action | Other required states |
|---|---|---|
| Welcome | Try a bundled 30-second lesson | Skip setup, offline, accessible captions |
| Setup | Choose goal, daily minutes, voice and input device | Test microphone, replay, change device, permission help |
| Today | Resume or start a 5, 10 or 20 minute plan | First use, no due items, unfinished import, offline |
| Library | Search lessons by title, words, topic or speaker | Favorites, recent, downloaded, archived, failed, duplicate |
| New lesson | Paste, import, record or open lesson pack | Cost estimate if remote, cancel, retry, background progress |
| Editor | Review transcript and boundaries | Uncertain words, split, merge, trim, undo, version history |
| Studio | Listen and imitate a selected group | Listening only, recording, comparing, insufficient evidence |
| Review | Practice saved difficult moments | Skip, snooze, mark useful, dismiss incorrect feedback |
| Progress | Hear first and recent comparable attempts | Date, category, sample size, export, insufficient history |
| Settings | Control audio, appearance, processing and data | Model downloads, storage use, export, deletion, diagnostics |

First run must work without downloading a model. Bundle a licensed recording, a reviewed transcript and real precomputed features. Ask for microphone access at first recording. If declined, retain listening, graph and loop tools. Calibration includes a short quiet sample and a normal spoken phrase, a level meter and playback. Let users skip it.

## 04  Lesson creation pipelines

### A. Written script

Paste or import UTF-8 TXT. Preserve original punctuation, paragraphs and speaker labels. Present ambiguous numbers, acronyms and names for spoken-form review. Store display text and spoken tokens separately. Let the user assign voices by speaker, audition a short passage, then render coherent paragraphs. Cache exact audio with voice, locale, synthesis settings and text revision. Analyze the resulting waveform. If synthesis is unavailable, let the learner attach or record matching reference audio. Display text-only phrasing suggestions with a clear label and no measured curve.

### B. Audio, video or live reference

Support WAV, MP3 and M4A first. Add MP4 audio extraction and other codecs after packaging tests. Copy the original into managed storage, inspect duration and channels, reject corrupt media with a reason and verify space before conversion. Preserve playback quality. Decode a separate analysis stream with documented sample rate, channel mapping and time origin. Detect speech and silence. Transcribe English with word timings. If text is supplied, align it to the audio and flag omissions or extra words. For conversations, let the learner select speaker turns manually first. Later suggest speaker labels with confirmation. Skip simultaneous voices for scoring.

### C. Shared preparation

1. Create a resumable job with source hash, pipeline version and stage checkpoints. Reuse unchanged analysis.
2. Obtain word intervals, confidence and source offsets. Refine uncertain boundaries using forced alignment where supported.
3. Propose sentences from punctuation, pauses and speaker changes. Split long sentences into thought groups using syntax, audible boundaries and phrase length. Aim for comfortable 2–6 second practice units. Keep short replies intact. Avoid splitting names, phrasal verbs and tightly joined words.
4. Show an editor with waveform, transcript and draggable handles. Preview the last and first words around a cut. Offer small playback handles outside the scored region. Never cut into a neighboring speaker automatically.
5. Extract pitch, intensity, voiced regions and timing. Attach pronunciation dictionary stress separately from heard prominence. Store unreliable intervals explicitly.
6. Publish completed groups while later groups process. Re-run affected alignments after edits. Keep old attempts linked to their original revision. Regenerating audio creates a new reference.
7. Save a cover, title, tags, estimated practice time, source attribution, selected voice and offline status.

Job states — queued → decoding → transcribing or synthesizing → aligning → analyzing → needs review or ready. Any active stage can fail or cancel. Show the failed stage, retain prior outputs and offer retry. A long recording should survive app restart.

### D. Portable lessons

Export an .echo lesson pack containing a versioned manifest, licensed reference audio, transcript, boundaries, analysis and checksums. Exclude personal takes by default. Import on Android through the system file picker. Validate paths, sizes, schema and hashes before extraction. Show unsupported versions and duplicate lessons. Provide a separate encrypted backup option for private history. Allow manual progress transfer before implementing accounts.

## 05  Studio interaction design

**Windows** — Left column lists groups with completion and favorites. Center holds a large transcript, pitch graph, optional timing strip and playback controls. Right panel shows one coaching action with expandable evidence. Collapse either side. Keep transport controls visible while scrolling.

**Android** — One active group per view, text and graph together, thumb-accessible record button and bottom sheet for feedback. Swipe between groups while idle. Landscape expands the timeline. Prevent accidental navigation during recording.

**Visual system** — Lowercase echo wordmark. Background #0D0F14, surface #181B23, text #F5F4F0, solid lavender #A99BFF reference and dashed peach #FFAD87 learner. Use photography for covers and welcome only. Keep the graph quiet. Provide light mode, scalable text, reduced motion, contrast checks, accessible names and written summaries of pitch direction. Do not rely on color alone.

**Word-to-graph alignment**

- Use the audio playback clock as the single source of time. Store integer sample offsets or microseconds. Treat intervals as start inclusive and end exclusive.
- For a row starting at a and ending at b, position a time t at x = left + width × (t − a)/(b − a). Apply this to words, syllable anchors, curves, loops, selections and cursor.
- Center each word over its spoken interval. For tight clusters, expand the timeline, stagger labels with guides or split at a word boundary. Never distribute words evenly across the graph. Each wrapped row gets its own graph immediately below.
- Shade measured pauses and label their durations on demand. Use gaps for unvoiced sounds. Use small rise, fall, level and fall-rise marks only where supported. Distinguish a phrase boundary from an actual silence.
- Provide Shape view with learner time mapped onto reference word anchors, and Timing view with original elapsed seconds and separate word tracks. Label the active view. Let users hear both recordings at actual speed.
- Tap a word to audition it, drag across words for A–B, double-tap a group to repeat, and drag the cursor to scrub. Zoom preserves the selected word. Show the exact time and relative pitch on hover or long press.

**Transport** — Original, mine, alternate, previous, next, repeat 1/2/3/5/infinite, pitch-preserving 0.5–1.25×, adjustable response gap, record, stop, undo last take, favorite and hide hints. Start with 1× and two listens. Keep reference and learner volumes independently adjustable. Keyboard defaults are Space play/pause, R record/stop, A alternate, L loop, arrows navigate, Esc cancel. Disable shortcuts in text fields.

## 06  Practice engine

State flow — ready → preview → countdown → capture → check signal → align → compare → coach → retry, continue or finish. Save transitions locally. Only one playback or capture owner at a time in turn-taking mode. Ignore stale callbacks after navigation.

| Mode | Procedure | Feedback |
|---|---|---|
| Listen | Hear full context, then loop a selection | Follow the cursor and hear stress |
| Melody | Hum before speaking | Contour only, no word matching |
| Echo | Listen, leave a gap, imitate | Main comparison mode |
| Build up | Last phrase, preceding phrase, whole sentence | Check joins and pauses |
| Shadow | Speak just behind the reference with headphones | Estimate lag separately, flag leakage |
| Blind recall | Hide words and curve, then speak | Reveal comparison afterward |
| Contrast | Change one stressed word and explain the meaning | Compare chosen emphasis |
| Role-play | Hear the other speaker and respond freely | Phrasing and intelligibility, no fixed-script matching |

R1 needs Listen, Echo, Build up and Blind recall. Add the rest after reliable comparison. Live pitch is optional and hidden by default during recall.

Auto practice defaults to two listens, a short visual cue, recording until speech ends, one suggestion and a retry. Use a short pre-roll to preserve initial consonants. Offer manual stop and extend for long pauses. On no speech, clipping, interruptions or low signal, explain the cause and offer a retake without counting a failed attempt. Limit automatic retries to three, then offer a shorter group or continue. Allow endless manual looping. A phone call, disconnected microphone or app suspension pauses the session and never silently restarts recording.

## 07  Speech analysis contract

Treat these as proposed algorithms and tuning defaults. Validate against recordings before publishing scores.

### Signal and alignment

1. Keep the raw take until the user’s retention rule applies. Record device, sample rate, route changes and known playback offsets. Derive mono analysis audio and retain a mapping to the source. Do not remove internal pauses.
2. Estimate speech presence, clipping, background noise, overlap and playback leakage. Flag sections rather than rejecting a whole sentence for a single bad region.
3. Check spoken content independently when recognition is available. Align likely word matches in order, preserving insertions, repetitions and omissions. Forced alignment alone cannot establish that every word was spoken. Offer transcript correction. If content verification is unavailable, label the comparison approximate and suppress unsupported word-level advice.
4. Extract fundamental frequency from voiced frames. Start with a 10 ms hop, adaptive window and broad pitch search. Refine from the individual recording. Track confidence, investigate octave jumps and smooth isolated errors within voiced runs. Never bridge a silent pause with invented pitch.
5. Measure short-time energy, syllable duration and stress cues. Use the original timing before any alignment warp. Cache feature arrays so replay, zoom and selection require no inference.

### Fair comparisons across voices

For each speaker, use a robust median of reliable voiced frames from that speaker’s surrounding passage or calibration. Fall back to the current phrase when necessary and flag short samples. Convert each valid pitch to 12 × log2(pitch Hz / speaker median Hz). Keep absolute Hz available in an optional detail view. No gender selection.

Compare the following separately.

| Dimension | Evidence | Guardrail |
|---|---|---|
| Melody | Direction, turning points, phrase ending, relative excursion | Ignore register differences and unreliable tails |
| Pitch range | Robust upper minus lower semitone percentiles | Keep range visible even if shapes match |
| Emphasis | Local pitch movement, vowel length and relative energy | Loudness alone cannot establish stress |
| Rhythm | Spacing of prominent syllables and duration ratios | Preserve original durations |
| Pauses | Matched word boundaries, missing or extra silence and length | Do not count stop consonants or every unvoiced gap as silence |
| Pace | Speaking time with pauses and articulation time without them | Report both, avoid a universal ideal speed |
| Sounds | Validated phonetic evidence and accepted variants | Recognition errors alone never diagnose a sound |

Example test fixture — pitches 200, 240, 180 Hz versus 100, 120, 90 Hz should yield equivalent relative movement. A flat 100, 100, 100 Hz take must remain distinguishable. A copy shifted 300 ms later within a phrase can match shape while retaining a visible delay in Timing view.

Use reliable matched word boundaries as anchors. Start with piecewise linear time mapping. Add constrained dynamic time warping only if it improves agreement with human judgments. Never warp across missing words, long pauses or speaker boundaries. Keep the mapping monotonic. Compare jointly reliable voiced regions only and report coverage. Distinguish “same shape, smaller rise” from “opposite direction.” For endings, inspect the last reliable voiced nucleus and following voiced material. A final unvoiced consonant is not a falling tone.

### Stress, accent and pronunciation

Distinguish lexical stress, sentence emphasis and the learner’s accent. Show dictionary syllable stress as a learning hint. Measured emphasis is specific to this recording. Offer slow and natural playback for linking, reductions, contractions, American flaps and weak vowels. Include drills for TH in “thanks” and “this,” V/W in “vest/west,” R/L in “right/light,” final consonants and dates such as “sixteenth” and “eighteenth.”

R1 offers reference examples and replay for these sounds. R2 adds phoneme assessment only for validated contrasts, using an acoustic model with accepted pronunciation variants, reliable phone boundaries and independently labeled test recordings. If evidence is uncertain, offer a listening drill. Never invent mouth or tongue position from a pitch trace. Allow regional variants. Separate imitation of one speaker from general intelligibility. Avoid gender, identity, personality or confidence judgments from voice.

### Coaching policy

Evaluate signal quality, content match and feature reliability before ranking suggestions. Prefer one teachable difference with a replayable interval. Prioritize the learner’s current goal, magnitude, reliability and recurrence. Keep other findings expandable. Never turn a missing metric into zero.

- Strong match — “Your voice lifted on ‘really’ and settled on ‘here.’ Try the whole line without the guide.”
- Timing — “You paused between ‘looking’ and ‘forward.’ Listen to the two words together, then try them in one breath.”
- Different intent — “Your ending rose. The speaker’s fell. Try the falling version if you want to match this take.”
- Limited evidence — “I couldn’t track the end of ‘today.’ Replay it or record just the last phrase.”

Every suggestion contains category, matched words, reference and learner intervals, confidence, observation, exercise and replay action. Generate basic feedback offline from templates. Optional AI may rewrite supported observations into natural language. Reject invented words, timings or claims. Always fall back to templates.

Launch with descriptive feedback and measured differences. Add numerical category scores only after calibration. Collect independent human ratings of melody, stress, timing and intelligibility. Use speaker-disjoint validation, compare by device, pitch range, background noise and accent group, measure false corrections and abstention rates. Version thresholds, publish limitations and avoid comparing scores from incompatible versions. No default overall accent score.

## 08  Curriculum and retention

**Recommended 15-minute morning routine**

| Minutes | Task | Example |
|---|---|---|
| 0–2 | Recall yesterday’s line before listening | “How’s everything going on your end?” |
| 2–5 | Hear the melody and mark the key word | “I’ve been looking forward to this conversation.” |
| 5–9 | Imitate three short groups, one correction per take | “The main risk / was waiting for approval.” |
| 9–12 | Rejoin and speak without hints | “As soon as it came in, I moved ahead.” |
| 12–14 | Give a fresh answer using the same pattern | Explain a different blocker |
| 14–15 | Compare first and best, save one focus | Review the next morning |

Build a starter pack of 30 reviewed lines across greetings, interview introductions, project updates, blockers, client questions and meeting closings. Include at least two voices, different natural speeds and paired deliveries of the same words. For each line store context, communicative intent, transcript, reviewed audio boundaries, target skill, alternative delivery and a fresh prompt.

**Contrast lesson** — “I said Tuesday.” Emphasize I to identify the speaker, said to distinguish speech from another action, Tuesday to correct the date. Let the learner hear all three, identify the meaning, reproduce one and use a new date. Avoid rigid rules that all questions rise or all statements fall.

**Review scheduler** — Start with intervals of 1, 3, 7, 14 and 30 days. Advance after an independent recall the learner accepts. On difficulty, shorten the group and revisit tomorrow. Let users override the schedule. Keep “practiced,” “matched with help” and “recalled independently” distinct. This is a proposed schedule, adjustable after use.

**Progress** — Show active speaking minutes separately from listening, independent recalls, repeat trouble spots, elapsed pause differences and saved before/after audio. Compare like tasks at similar speeds. Count opportunities alongside errors. Require repeated evidence across sessions before recommending a recurring weakness. Keep missed days neutral. Let learners dismiss a pattern or replace a practice goal.

## 09  Engineering plan

| Layer | Proposed implementation |
|---|---|
| UI | Flutter and Dart, shared screens, responsive layout, platform file and audio adapters |
| Timeline | Flutter CustomPainter, cached geometry, viewport rendering, semantics for screen readers |
| Native audio | Windows and Android adapters for capture, seek, clock, pitch-preserving playback and interruptions |
| Shared analysis | Portable native library through Dart FFI for pitch, timing, alignment mapping and comparison |
| Windows preparation | Packaged local Python worker for transcription, alignment and reference experiments, launched on demand over standard input/output |
| Android | Local playback, recording and shared comparison engine. Import prepared packs first. Benchmark compact on-device models before promising standalone offline authoring |
| Storage | SQLite metadata and migrations, managed audio files, compact feature caches, atomic manifests |
| Optional remote | Authenticated job service, private object storage, background workers and explicit per-feature consent |

Prototype candidates include faster-whisper for transcription, a compatible forced aligner, Praat/Parselmouth as an offline evaluation reference, and local or hosted TTS that can return actual audio. Choose deployable libraries after checking target-device performance, model licenses, codec distribution terms and reproducibility. A system voice that only plays aloud cannot support measured script lessons without a permitted audio export path.

### Suggested repository

- apps/echo — Flutter application, navigation and feature modules
- packages/domain — immutable lesson, recording, practice and feedback contracts
- packages/audio — device adapters, transport and clock
- packages/timeline — shared chart, gestures and accessibility
- native/analysis — portable feature extraction and comparison
- workers/windows — local preparation and model management
- services/optional — remote job processing and sync, introduced later
- fixtures — licensed spoken examples, synthetic contours and expected outputs
- docs — architecture decisions, privacy, model inventory and QA matrix

### Data model

| Entity | Required fields |
|---|---|
| Profile | id, locale, goals, daily_minutes, device_preferences, retention |
| Lesson | id, title, source_type, language, tags, active_revision, status |
| Revision | id, lesson_id, original_text, spoken_text, media_hash, voice, pipeline_version |
| Media | id, relative_path, checksum, duration_us, channels, sample_rate, rights |
| Segment | id, revision_id, parent_id, type, speaker_id, start_us, end_us, text |
| Token | id, segment_id, display_text, spoken_form, start_us, end_us, confidence, origin |
| FeatureTrack | id, media_id, extractor_version, hop_us, units, baseline, cache_path, valid_mask |
| Attempt | id, segment_id, revision_id, mode, speed, take_media_id, created_at, quality, status |
| Comparison | id, attempt_id, mapping, coverage, metrics, evidence, engine_version |
| ReviewItem | id, segment_id, skill, due_date, interval, independent_recall, last_attempt |
| Job | id, operation, input_hash, version, stage, progress, checkpoint, error, retry_count |

Store optional syllable and phone intervals as child segments. Make derived caches rebuildable. Keep raw media separate from metadata. Use stable IDs, foreign keys and transactional changes. Never overwrite a best take with a retry. Deleting audio should mark replay unavailable while retaining metrics only if chosen.

### Worker and service contracts

Use versioned request envelopes with request_id, operation, input_asset_ids, revision_id, options and engine_version. Return progress events, a typed result or an error with retryability and recovery instructions. Process cancellation explicitly. Clients ignore results for stale revisions.

| Operation | Input | Output |
|---|---|---|
| prepare_reference | Source, optional transcript, voice selection | Audio, aligned segments, review flags |
| extract_features | Media, interval, speaker profile | Pitch, voicing, energy, timing, quality |
| compare_attempt | Reference and take tracks, word matches, mode | Time map, evidence by category, unavailable reasons |
| coach | Structured evidence, target skill | One grounded cue and replay spans |
| export_pack | Revision, rights flags, included files | Versioned archive with checksums |
| import_pack | Selected archive | Validation result and local lesson ID |

Cloud option — create a job with an idempotency key, upload only approved media, poll progress, verify returned artifacts, persist locally and expire server copies. Allow cancellation and deletion. If disabled, no upload path runs. For future sync, merge attempts by unique ID, keep conflicting lesson edits as separate revisions and propagate deletions using tombstones. Keep cloud processing, backup and AI coaching as independent switches.

## 10  Privacy, operations and quality

- Display an unmistakable recording state. No background microphone collection. Explain external processing before transfer, including destination, content and retention. Default to local. Do not place provider secrets in clients.
- Let learners keep all takes, selected takes only or metrics only. Offer session-only practice. Explain when replay will be lost. Delete associated media, caches and queued uploads on removal. Report pending remote deletions honestly.
- Avoid raw speech, transcripts and local file paths in analytics or crash logs. Use opt-in diagnostics. Offer private export and restore. Store credentials in platform-protected storage. Verify model checksums and handle interrupted downloads.
- Handle unsupported formats, missing models, low disk space, noisy rooms, Bluetooth changes, denied permission, silent TTS, repeated words and failed network requests. Preserve completed work. Never substitute fake analysis.
- Proposed performance targets on documented test devices — cached replay starts within 200 ms, visual cursor drift under 50 ms after device latency compensation, local feedback within 2 seconds for a 5-second prepared phrase at p95. Measure cold and warm runs separately. Report results before making product claims.
- Build a signed Windows installer with uninstall and data-retention choices, plus a signed Android APK for direct installation. Prepare an AAB if store distribution is chosen. Keep signing secrets outside source control. Test clean install, upgrade, migration, rollback and offline launch on real devices.

## 11  Build sequence and acceptance gates

| Milestone | Deliverable | Exit test |
|---|---|---|
| M0 • Feasibility | One real phrase, shared timebase and pitch prototype on both platforms | Record, play, extract and plot on Windows and a physical Android phone. Check dependency licenses |
| M1 • Studio | Complete single-phrase listen, imitate, compare and retry flow | Learner can hear the difference and repeat just the indicated span without developer tools |
| M2 • Authoring | Windows script synthesis, file import, transcription and editor | A pasted paragraph and a multi-speaker recording become editable lessons. Failed jobs resume |
| M3 • Practice | Library, lessons, review, offline coaching and progress | Finish a 15-minute session, restart and recall a saved item |
| M4 • R1 packaging | Windows installer, Android APK and portable lesson exchange | Create on Windows, import on Android, practice in airplane mode and reopen saved results |
| M5 • R2 | Android authoring, phonetic assessment pilot, live pitch and optional services | Validate each capability independently. Suppress unsupported feedback |
| M6 • R3 | Role-play, adaptive curriculum and optional sync | Learner can use a pattern with new words and retain history across device conflicts |

**Definition of done for every milestone** — working vertical feature, automated tests, real-device evidence where required, accessibility check, empty and error states, migration coverage if data changes, updated run instructions and a list of unverified behavior. Mark blocked hardware tests explicitly.

### Minimum regression suite

1. Same contour one octave apart passes relative-shape comparison. Inverted and flat contours trigger different observations.
2. A learner with smaller pitch excursions sees the correct direction and a range difference. Low register alone never causes a penalty.
3. Insert a 400 ms silence between two words. The timing report locates it after shape alignment. No pitch line crosses the silence.
4. End a phrase on an unvoiced consonant. No artificial drop to zero. Whispered or extremely short takes can return insufficient evidence.
5. Repeat, omit or substitute a word. Unmatched spans are indicated or withheld. Later advice stays anchored to the correct words.
6. Seek, loop and change speed repeatedly. Verify graph, highlights and audio stay synchronized. Ensure loop handles preserve initial and final sounds.
7. Resize desktop, rotate phone and enlarge text. Every graph stays below the correct words. Verify accessible alternatives to color and gestures.
8. Deny the microphone, unplug a headset and interrupt capture. No hidden recording or false bad score. Recover without losing the lesson.
9. Edit a transcript and regenerate a voice. Old attempts keep the original reference. Re-importing a pack does not duplicate history.
10. Test local-only mode with network logging. Verify no audio leaves the device. Delete a lesson and check its derived files and job queue.
11. Open a damaged pack, cancel a long import, fill storage and restart during processing. Verify recovery and readable errors.
12. Compare real speakers across registers, speaking speeds, microphones and accents. Have reviewers inspect any confident correction they disagree with before enabling that category broadly.

## 12  First Claude Code task

Copy the block below into Claude Code from the repository root after adding this document to docs/Echo-Specification.md.

~~~text
Read docs/Echo-Specification.md. Implement M0 and M1 of Echo, a Flutter Windows desktop and Android application. No browser app. Inspect the existing repository and preserve unrelated work. Write a short implementation plan and proceed with the working feature.

Start with one legally usable real spoken phrase, its transcript and reviewed timing anchors. If no suitable recording is available, provide an import-and-mark workflow for a local WAV and manual word boundaries. Keep synthetic pitch fixtures in tests only.

Build the Studio first. Include a transcript with its time-aligned graph immediately underneath, playback cursor, phrase selection, repeat, microphone capture, original/mine playback, relative pitch overlay, separate timing view, one evidence-based cue and retry. Save attempts locally. No login or remote calls.

Prototype the audio and analysis path on both targets before polishing. Measure actual pitch from both recordings. Handle silence, uncertain pitch and unavailable word alignment honestly. Do not infer phoneme correctness from pitch. Do not show placeholder scores. Include cross-register, opposite direction, silence, delayed stress and graph-coordinate tests.

Run available formatters, static checks, tests and builds. Document exact run commands, dependencies, model and asset licenses, known limitations and any device tests you could not perform. Finish with a reproducible demo, changed files, test results and the next milestone. Do not expand into cloud infrastructure, billing or marketing screens during this task.
~~~

## 13  Decisions to revisit after the first demo

- Does a learner notice the target difference faster with alternating playback or with the graph first? Test both orders.
- Does live feedback distract from speaking? Compare recall with and without it.
- Is portable lesson transfer sufficient for daily phone use? Measure demand before adding account services.
- Which corrections do learners accept and successfully apply on the next try? Prioritize these over adding more metrics.
- Can learners use the pattern in an unfamiliar meeting response the following day? Treat that as the strongest evidence of progress.
