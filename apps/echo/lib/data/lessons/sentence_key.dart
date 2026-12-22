/// Words only, lower case: how a sentence is known again after its lesson
/// was edited, and across the lessons it is practised in.
String sentenceKey(String text) => text.toLowerCase().replaceAll(RegExp(r"[^a-z0-9' ]+"), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Which sentence a take is of: its own lesson and its words. A sentence
/// practised in a group of saved sentences keeps its lesson's key, so its
/// takes are found from both places.
String takeKey(String lessonId, String text) => '$lessonId|${sentenceKey(text)}';
