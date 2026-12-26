// Which letters of a word carry its stress: the dictionary gives the stressed
// syllable as sounds ("services": S ER1 | V AH0 | S AH0 Z), and this splits
// the spelling into as many syllables to find it ("ser|vi|ces"). Only the
// words a sentence leans on are marked: not "the", "into" or "about".

import 'prosody.dart';

/// The letters of [word]'s stressed syllable, as [start, end) in its text,
/// when it is an important word of two or more syllables; null otherwise,
/// and whenever the spelling can't be matched to the syllables.
(int, int)? stressedLetters(SpokenWord word) {
  final syllables = word.syllables;
  if (syllables.length < 2) return null;
  final k = syllables.indexWhere((s) => s.stress == 1);
  if (k < 0) return null;
  final letters = RegExp(r"[A-Za-z][A-Za-z'’-]*[A-Za-z]|[A-Za-z]").firstMatch(word.text);
  if (letters == null) return null;
  if (isFunctionWord(letters[0]!)) return null;
  final parts = spellingSyllables(letters[0]!, syllables.length);
  if (parts == null) return null;
  return (letters.start + parts[k].$1, letters.start + parts[k].$2);
}

/// Words that carry no stress in a sentence, though they have a stressed
/// syllable of their own.
bool isFunctionWord(String word) => _functionWords.contains(word.toLowerCase().replaceAll('’', "'"));

const _functionWords = {
  'about', 'above', 'across', 'after', 'again', 'against', 'along', 'although', 'among', 'amongst', 'another', 'any', 'anybody', 'anyone',
  'anything', 'around', 'because', 'before', 'behind', 'below', 'beneath', 'beside', 'besides', 'between', 'beyond', 'during', 'either',
  'every', 'everybody', 'everyone', 'everything', 'except', 'herself', 'himself', 'into', 'itself', 'many', 'myself', 'neither', 'nobody',
  'onto', 'other', 'others', 'ourselves', 'over', 'somebody', 'someone', 'something', 'themselves', 'through', 'throughout', 'toward',
  'towards', 'under', 'underneath', 'unless', 'until', 'upon', 'whatever', 'whenever', 'whether', 'whichever', 'whoever', 'within',
  'without', 'yourself', 'yourselves', 'being', 'having', 'gonna', 'wanna', 'gotta', 'per', 'via', 'whereas', 'wherever',
};

/// The spelling of [word] split into [count] syllables, as [start, end)
/// letter ranges that cover it; null when it can't be.
List<(int, int)>? spellingSyllables(String word, int count) {
  final w = word.toLowerCase();
  if (count < 1) return null;
  if (count == 1) return [(0, w.length)];
  // Vowel letters, in runs: each run a syllable's nucleus.
  bool vowel(int i) {
    final c = w[i];
    if ('aeiou'.contains(c)) return !(c == 'u' && i > 0 && w[i - 1] == 'q');
    // "y" is a vowel in "Python" and "play", a consonant in "yes" and "beyond".
    if (c == 'y') return i > 0 && !(i + 1 < w.length && 'aeiou'.contains(w[i + 1]));
    return false;
  }

  final nuclei = <(int, int)>[];
  for (var i = 0; i < w.length; i++) {
    if (!vowel(i)) continue;
    if (nuclei.isNotEmpty && nuclei.last.$2 == i) {
      nuclei.last = (nuclei.last.$1, i + 1);
    } else {
      nuclei.add((i, i + 1));
    }
  }
  if (nuclei.isEmpty) return null;
  // A silent final "e" ("time"), but not a syllabic "-le" ("table").
  final last = nuclei.last;
  if (nuclei.length > 1 && last.$1 == w.length - 1 && w.endsWith('e') && last.$2 - last.$1 == 1) {
    final syllabicLe = w.length >= 3 && w[w.length - 2] == 'l' && !vowel(w.length - 3);
    if (!syllabicLe) nuclei.removeLast();
  }
  while (nuclei.length > count) {
    // A silent "e" of "-es" or "-ed" ("makes"); else the two closest runs.
    final end = nuclei.last;
    if (nuclei.length > 1 && w[end.$1] == 'e' && end.$2 == end.$1 + 1 && end.$2 >= w.length - 2 && RegExp(r'e[sd]$').hasMatch(w)) {
      nuclei.removeLast();
      continue;
    }
    var at = nuclei.length - 2;
    for (var i = nuclei.length - 2; i >= 0; i--) {
      if (nuclei[i + 1].$1 - nuclei[i].$2 < nuclei[at + 1].$1 - nuclei[at].$2) at = i;
    }
    nuclei.replaceRange(at, at + 2, [(nuclei[at].$1, nuclei[at + 1].$2)]);
  }
  while (nuclei.length < count) {
    // Two vowels that are two syllables ("ac-tu-al", "ex-pe-ri-ence").
    var at = -1;
    for (var i = 0; i < nuclei.length; i++) {
      if (nuclei[i].$2 - nuclei[i].$1 >= 2 && (at < 0 || nuclei[i].$2 - nuclei[i].$1 > nuclei[at].$2 - nuclei[at].$1)) at = i;
    }
    if (at < 0) return null;
    final (a, b) = nuclei[at];
    nuclei.replaceRange(at, at + 1, [(a, a + 1), (a + 1, b)]);
  }
  final cuts = [for (var i = 0; i + 1 < nuclei.length; i++) _cut(w, nuclei[i].$2, nuclei[i + 1].$1, last: i + 2 == nuclei.length)];
  return [for (var i = 0; i < nuclei.length; i++) (i == 0 ? 0 : cuts[i - 1], i == nuclei.length - 1 ? w.length : cuts[i])];
}

/// Where the syllable boundary falls in the consonants w[a, b) between two
/// vowel runs: the next syllable takes the longest onset English allows.
int _cut(String w, int a, int b, {required bool last}) {
  if (a == b) return b;
  final cons = w.substring(a, b);
  // "build-ing", "want-ed": the ending is its own syllable, unless the
  // consonant was doubled for it ("run-ning").
  final doubled = cons.length >= 2 && cons[cons.length - 1] == cons[cons.length - 2];
  if (last && !doubled && RegExp(r'^(ing|ings|ed)$').hasMatch(w.substring(b))) return b;
  // Consonant units: "th", "ch", "ck" and the like are one sound.
  final units = <String>[];
  for (var i = 0; i < cons.length;) {
    final two = i + 1 < cons.length ? cons.substring(i, i + 2) : '';
    // "ng" is one sound in "length", two before a vowel ("en-gi-neer").
    if (_digraphs.contains(two) && !(two == 'ng' && i + 2 == cons.length)) {
      units.add(two);
      i += 2;
    } else {
      units.add(cons[i]);
      i += 1;
    }
  }
  for (var k = 0; k < units.length; k++) {
    final onset = units.sublist(k).join();
    if (units.length - k == 1 ? !_neverOnset.contains(onset) && onset != "'" && onset != '-' : _onsets.contains(onset)) {
      return a + units.sublist(0, k).join().length;
    }
  }
  return b;
}

const _digraphs = {'th', 'sh', 'ch', 'ph', 'wh', 'gh', 'ck', 'ng', 'qu'};
const _neverOnset = {'ck', 'ng', 'x', 'gh'};
const _onsets = {
  'bl', 'br', 'cl', 'cr', 'dr', 'fl', 'fr', 'gl', 'gr', 'pl', 'pr', 'tr', 'tw', 'sc', 'sk', 'sl', 'sm', 'sn', 'sp', 'st', 'sw', //
  'str', 'spr', 'spl', 'scr', 'squ', 'sch', 'thr', 'shr', 'chr', 'phr', 'dw', 'sq',
};
