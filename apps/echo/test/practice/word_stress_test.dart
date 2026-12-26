import 'package:echo/practice/prosody.dart';
import 'package:echo/practice/word_stress.dart';
import 'package:flutter_test/flutter_test.dart';

/// [text] spoken with these dictionary stresses, one per syllable.
SpokenWord said(String text, List<int> stresses) => SpokenWord(text, 0, 1, syllables: [for (final s in stresses) Syllable(0, 1, stress: s)]);

String? marked(String text, List<int> stresses) {
  final r = stressedLetters(said(text, stresses));
  return r == null ? null : '${text.substring(0, r.$1)}[${text.substring(r.$1, r.$2)}]${text.substring(r.$2)}';
}

String split(String word, int count) => spellingSyllables(word, count)!.map((r) => word.substring(r.$1, r.$2)).join('|');

void main() {
  test('the spelling splits into as many syllables as the dictionary hears', () {
    expect(split('services', 3), 'ser|vi|ces');
    expect(split('Python', 2), 'Py|thon');
    expect(split('building', 2), 'build|ing');
    expect(split('running', 2), 'run|ning');
    expect(split('important', 3), 'im|por|tant');
    expect(split('conversation', 4), 'con|ver|sa|tion');
    expect(split('experience', 4), 'ex|pe|ri|ence');
    expect(split('actually', 4), 'ac|tu|al|ly');
    expect(split('usually', 4), 'u|su|al|ly');
    expect(split('technologies', 4), 'tech|no|lo|gies');
    expect(split('absolutely', 4), 'ab|so|lu|tely');
    expect(split('table', 2), 'ta|ble');
    expect(split('makes', 1), 'makes');
    expect(split('wanted', 2), 'want|ed');
    expect(split('pocket', 2), 'pock|et');
    expect(split('lawyer', 2), 'law|yer');
    expect(split('beyond', 2), 'be|yond');
    expect(split('engineer', 3), 'en|gi|neer');
    expect(split('production', 3), 'pro|duc|tion');
    expect(split('evaluation', 5), 'e|va|lu|a|tion');
  });

  test('the stressed syllable of an important word; small words and one syllable unmarked', () {
    // "Most of my time goes into building Python services."
    expect(marked('Most', [1]), isNull, reason: 'one syllable: the whole word');
    expect(marked('into', [1, 0]), isNull, reason: 'a small word the sentence does not lean on');
    expect(marked('building', [1, 0]), '[build]ing');
    expect(marked('Python', [1, 0]), '[Py]thon');
    expect(marked('services.', [1, 0, 0]), '[ser]vices.');
    expect(marked('“experience,”', [0, 1, 0, 0]), '“ex[pe]rience,”');
    expect(marked('conversational', [2, 0, 1, 0, 0]), 'conver[sa]tional');
    expect(marked("didn't", [1, 0]), isNull, reason: 'the spelling has one vowel for two syllables: better none than a wrong one');
    expect(marked('hmm', [0, 0]), isNull, reason: 'no primary stress');
  });
}
