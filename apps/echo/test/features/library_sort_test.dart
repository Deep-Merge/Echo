import 'package:echo/features/library/library_data.dart';
import 'package:flutter_test/flutter_test.dart';

LessonSummary lesson(String id, {int day = 1, int? practisedDay, int sentences = 10, int practised = 0, String status = 'ready'}) => LessonSummary(
      id: id,
      title: id,
      status: status,
      sourceType: 'audio',
      favorite: false,
      createdAt: DateTime.utc(2026, 12, day),
      lastPractisedAt: practisedDay == null ? null : DateTime.utc(2026, 12, practisedDay),
      speakers: 1,
      sentences: sentences,
      practised: practised,
    );

void main() {
  // As the Library gets them: the last opened first.
  final lessons = [
    lesson('Coffee', day: 20, practisedDay: 28, practised: 9),
    lesson('apple', day: 5, practisedDay: 10, practised: 2),
    lesson('Banana', day: 25),
    lesson('Importing', day: 29, status: 'preparing', sentences: 0),
    lesson('Dates', day: 12, practisedDay: 10, practised: 2),
  ];
  List<String> sorted(LibrarySort s) => s.apply(lessons).map((l) => l.id).toList();

  test('each order', () {
    expect(sorted(LibrarySort.lastOpened), ['Coffee', 'apple', 'Banana', 'Importing', 'Dates']);
    expect(sorted(LibrarySort.newest), ['Importing', 'Banana', 'Coffee', 'Dates', 'apple']);
    expect(sorted(LibrarySort.oldest), ['apple', 'Dates', 'Coffee', 'Banana', 'Importing']);
    expect(sorted(LibrarySort.title), ['apple', 'Banana', 'Coffee', 'Dates', 'Importing'], reason: 'case aside');
  });

  test('for practice: the least practised, or the longest since, first; ties as last opened; not ready last', () {
    expect(sorted(LibrarySort.needsPractice), ['Banana', 'apple', 'Dates', 'Coffee', 'Importing']);
    expect(sorted(LibrarySort.notLately), ['Banana', 'apple', 'Dates', 'Coffee', 'Importing'], reason: 'never practised comes first');
  });
}
