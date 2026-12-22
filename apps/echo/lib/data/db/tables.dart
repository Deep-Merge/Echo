// Echo database schema v1 (Implementation Plan §8).
//
// Conventions: text primary keys (stable UUIDs), all times in microseconds,
// intervals start-inclusive / end-exclusive, JSON payloads in *_json columns,
// timestamps as UTC DateTime.
import 'package:drift/drift.dart';

mixin _Id on Table {
  TextColumn get id => text()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Profiles extends Table with _Id {
  TextColumn get goal => text().withDefault(const Constant('meetings'))();
  IntColumn get dailyMinutes => integer().withDefault(const Constant(15))();
  TextColumn get retentionPolicy => text().withDefault(const Constant('all_takes'))();

  /// Learner pitch baseline from calibration (robust median, Hz).
  RealColumn get baselineHz => real().nullable()();
  DateTimeColumn get baselineMeasuredAt => dateTime().nullable()();
  TextColumn get inputDeviceId => text().nullable()();
  TextColumn get outputDeviceId => text().nullable()();
  IntColumn get latencyUs => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Lessons extends Table with _Id {
  TextColumn get title => text()();

  /// audio | video | script | microphone | pack | starter | group (a
  /// sentence group's practice lesson, made from saved sentences)
  TextColumn get sourceType => text()();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  TextColumn get coverPath => text().nullable()();
  TextColumn get activeRevisionId => text().nullable()();

  /// preparing | needs_review | ready | failed | archived
  TextColumn get status => text().withDefault(const Constant('preparing'))();
  BoolColumn get favorite => boolean().withDefault(const Constant(false))();
  TextColumn get lastPositionJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
}

class Speakers extends Table with _Id {
  TextColumn get lessonId => text().references(Lessons, #id, onDelete: KeyAction.cascade)();
  TextColumn get label => text()();
  RealColumn get baselineHz => real().nullable()();
  BoolColumn get isSynthetic => boolean().withDefault(const Constant(false))();
  TextColumn get voiceId => text().nullable()();
}

class MediaItems extends Table with _Id {
  /// Relative to the managed media root.
  TextColumn get relativePath => text()();
  TextColumn get checksum => text()();
  IntColumn get durationUs => integer()();
  IntColumn get channels => integer()();
  IntColumn get sampleRate => integer()();

  /// import | tts | take | reference_recording
  TextColumn get origin => text()();
  TextColumn get rights => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Revisions extends Table with _Id {
  TextColumn get lessonId => text().references(Lessons, #id, onDelete: KeyAction.cascade)();
  TextColumn get originalText => text().nullable()();
  TextColumn get spokenText => text().nullable()();
  TextColumn get mediaId => text().nullable().references(MediaItems, #id)();
  TextColumn get voice => text().nullable()();
  TextColumn get pipelineVersion => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class Segments extends Table with _Id {
  TextColumn get revisionId => text().references(Revisions, #id, onDelete: KeyAction.cascade)();
  TextColumn get parentId => text().nullable()();

  /// sentence | group | word | syllable | phone
  TextColumn get type => text()();
  TextColumn get speakerId => text().nullable().references(Speakers, #id)();
  IntColumn get ordinal => integer()();
  IntColumn get startUs => integer()();
  IntColumn get endUs => integer()();
  TextColumn get segmentText => text().named('text').withDefault(const Constant(''))();
  RealColumn get confidence => real().nullable()();

  /// Dictionary stress digit for syllables (0, 1, 2); null otherwise.
  IntColumn get dictStress => integer().nullable()();

  /// Flagged for the learner to check (schema v2): a word the recogniser was
  /// unsure of, whose pronunciation was guessed, or that didn't fit the audio.
  BoolColumn get uncertain => boolean().withDefault(const Constant(false))();

  /// Evidence behind [confidence] and [uncertain] (schema v2), e.g.
  /// {"asr": 0.97, "align": -0.4, "known": true} for words.
  TextColumn get detailJson => text().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (end_us > start_us)'];
}

class FeatureTracks extends Table with _Id {
  TextColumn get mediaId => text().references(MediaItems, #id, onDelete: KeyAction.cascade)();

  /// pitch | intensity | voicing | prominence
  TextColumn get kind => text()();
  TextColumn get extractorVersion => text()();
  IntColumn get hopUs => integer()();
  RealColumn get baselineHz => real().nullable()();
  TextColumn get cachePath => text()();
}

class Attempts extends Table with _Id {
  TextColumn get segmentId => text().references(Segments, #id, onDelete: KeyAction.cascade)();
  TextColumn get revisionId => text().references(Revisions, #id)();

  /// listen | echo | build_up | blind_recall | melody | shadow | contrast | role_play
  TextColumn get mode => text()();
  RealColumn get speed => real().withDefault(const Constant(1.0))();
  TextColumn get takeMediaId => text().nullable().references(MediaItems, #id)();
  TextColumn get qualityJson => text().nullable()();

  /// ok | no_speech | clipped | interrupted | low_signal
  TextColumn get status => text()();
  BoolColumn get isBest => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  /// Which sentence the take is of (schema v5): its lesson and its words
  /// ("lessonId|good morning everyone"). A take made in a group of saved
  /// sentences carries its sentence's own lesson, so it is found from both.
  TextColumn get sentenceKey => text().nullable()();

  /// The words taken, [wordFirst, wordEnd) of the sentence (schema v5).
  IntColumn get wordFirst => integer().nullable()();
  IntColumn get wordEnd => integer().nullable()();

  /// What reopening the take needs (schema v5): the words heard and when,
  /// and its pitch. Takes made before v5 have none and aren't reopened.
  TextColumn get analysisJson => text().nullable()();
}

class Comparisons extends Table with _Id {
  TextColumn get attemptId => text().references(Attempts, #id, onDelete: KeyAction.cascade)();
  TextColumn get engineVersion => text()();
  BlobColumn get timeMap => blob().nullable()();
  RealColumn get coverage => real()();
  TextColumn get metricsJson => text()();
  TextColumn get evidenceJson => text()();
}

class FeedbackItems extends Table with _Id {
  TextColumn get comparisonId => text().references(Comparisons, #id, onDelete: KeyAction.cascade)();

  /// melody | range | emphasis | rhythm | pauses | pace | linking | evidence
  TextColumn get category => text()();
  TextColumn get wordsJson => text()();
  IntColumn get refStartUs => integer()();
  IntColumn get refEndUs => integer()();
  IntColumn get takeStartUs => integer().nullable()();
  IntColumn get takeEndUs => integer().nullable()();
  RealColumn get confidence => real()();
  TextColumn get templateId => text()();
  TextColumn get message => text()();

  /// null | accepted | dismissed | applied_next_try
  TextColumn get userReaction => text().nullable()();
}

class ReviewItems extends Table with _Id {
  TextColumn get segmentId => text().references(Segments, #id, onDelete: KeyAction.cascade)();
  TextColumn get skill => text()();
  DateTimeColumn get dueAt => dateTime()();
  IntColumn get intervalDays => integer().withDefault(const Constant(1))();

  /// practiced | matched_with_help | recalled_independently
  TextColumn get state => text().withDefault(const Constant('practiced'))();
  TextColumn get lastAttemptId => text().nullable().references(Attempts, #id)();
}

/// A group the learner saves sentences into ("Sentences", "Idioms"…), to
/// practise them together every day.
class SentenceGroups extends Table with _Id {
  TextColumn get name => text()();
  IntColumn get ordinal => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
}

/// A sentence saved into a group: which lesson, which sentence (its segment
/// id when saved; found again by text if the lesson changed since), and what
/// it said.
class SavedSentences extends Table with _Id {
  TextColumn get groupId => text().references(SentenceGroups, #id, onDelete: KeyAction.cascade)();
  TextColumn get lessonId => text().references(Lessons, #id, onDelete: KeyAction.cascade)();
  TextColumn get segmentId => text()();
  TextColumn get sentenceText => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class PracticeSessions extends Table with _Id {
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  TextColumn get planJson => text().nullable()();
  IntColumn get speakingMs => integer().withDefault(const Constant(0))();
  IntColumn get listeningMs => integer().withDefault(const Constant(0))();
}

class Jobs extends Table with _Id {
  TextColumn get operation => text()();
  TextColumn get inputHash => text()();
  TextColumn get pipelineVersion => text()();

  /// queued | decoding | transcribing | synthesizing | aligning | segmenting
  /// | analyzing | needs_review | ready | failed | cancelled
  TextColumn get stage => text()();
  RealColumn get progress => real().withDefault(const Constant(0))();
  TextColumn get checkpointJson => text().nullable()();
  TextColumn get error => text().nullable()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get lessonId => text().nullable().references(Lessons, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get updatedAt => dateTime()();
}
