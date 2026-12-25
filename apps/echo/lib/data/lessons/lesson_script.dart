// What a script lesson is voiced from: an idiom set or a conversation.

import 'conversation.dart';
import 'idiom_set.dart';

abstract interface class LessonScript {
  String get title;
  double get speed;

  /// The Library tag of lessons made from it.
  String get tag;

  /// Lines the voices will say.
  int get lineCount;

  /// What stops it from becoming a lesson, or null when it can.
  String? get problem;

  /// Tidied: what is sent to the worker.
  LessonScript tidy();

  /// The worker's `script` (with its `kind`).
  Map<String, dynamic> toJson();

  /// In the paste format, kept with the lesson's revision.
  String toText();
}

/// A script from its JSON (a job's checkpoint, or the phone's request).
LessonScript lessonScriptFromJson(Map<String, dynamic> j) =>
    j['kind'] == 'conversation' ? Conversation.fromJson(j) : IdiomSet.fromJson(j);
