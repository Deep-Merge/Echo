// Offline coaching text (plan §6.4): one observation and one exercise per
// cue, in the spec's tone. Placeholders in {braces} come from Observation
// values; a template is only chosen when all its placeholders are filled.

class CueTemplate {
  const CueTemplate(this.id, this.observation, this.exercise);
  final String id;
  final String observation;
  final String exercise;
}

/// Templates by observation kind; variants rotate between attempts.
const cueTemplates = <String, List<CueTemplate>>{
  // Melody, per word
  'opposite': [
    CueTemplate('melody.opposite.1', "On ‘{word}’ the speaker's voice {refVerb}. Yours {takeVerb}.",
        "Hear ‘{word}’ on its own, then say it with the {refNoun}."),
    CueTemplate('melody.opposite.2', "‘{word}’ went the other way: the speaker {refVerb}, you {takeVerb}.",
        "Hum the melody of ‘{word}’ with the original, then say it."),
  ],
  'flatter': [
    CueTemplate('melody.flatter.1', "The speaker's voice {refVerb} on ‘{word}’. Yours stayed level.",
        "Exaggerate the {refNoun} on ‘{word}’ once, then say it naturally."),
    CueTemplate('melody.flatter.2', "‘{word}’ needs more movement: the speaker {refVerb} there.",
        "Listen to ‘{word}’ twice and follow the {refNoun} with your voice."),
  ],
  'smaller_move': [
    CueTemplate('melody.smaller.1', "Right direction on ‘{word}’. The speaker's {refNoun} is bigger.",
        "Try ‘{word}’ with a wider {refNoun}."),
    CueTemplate('melody.smaller.2', "You {takeVerbSame} on ‘{word}’ like the speaker, just less.",
        "Give ‘{word}’ a little more {refNoun} than feels natural."),
  ],
  // Melody, phrase ending
  'ending_opposite': [
    CueTemplate('melody.ending_opposite.1', "Your ending {takeVerb}. The speaker's {refVerb}.",
        "Try the {refAdj} version if you want to match this take."),
    CueTemplate('melody.ending_opposite.2', "On ‘{word}’, at the end, your voice {takeVerb} where the speaker's {refVerb}.",
        "Hear the last phrase, then finish with a {refAdj} tone."),
  ],
  'ending_flatter': [
    CueTemplate('melody.ending_flatter.1', "The speaker's voice {refVerb} at the end, on ‘{word}’. Yours stayed level.",
        "Hear the ending again and let your voice {refInfinitive} on ‘{word}’."),
  ],
  'ending_smaller_move': [
    CueTemplate('melody.ending_smaller.1', "Your ending {takeVerbSame} like the speaker's, but less.",
        "Let ‘{word}’ {refInfinitive} further at the end."),
  ],
  // Melody, whole line
  'inverted': [
    CueTemplate('melody.inverted.1', "Your melody moved the opposite way to the speaker's across the line.",
        "Hum the line along with the original, then say the words."),
  ],
  'monotone': [
    CueTemplate('melody.monotone.1', "Your voice stayed close to one note. The speaker moved through about {refRange} semitones.",
        "Hum the line along with the original, then say the words."),
    CueTemplate('melody.monotone.2', "This line has more melody than your take: the speaker's voice rises and falls more.",
        "Say it once with exaggerated highs and lows, then once naturally."),
  ],
  // Pitch range
  'narrower_range': [
    CueTemplate('range.narrower.1', "Same shape, smaller range: about {takeRange} semitones against the speaker's {refRange}.",
        "Say it once with bigger highs and lows than feels natural."),
    CueTemplate('range.narrower.2', "Your melody follows the speaker's, in a narrower band.",
        "Let the high points go higher on the next try."),
  ],
  'wider_range': [
    CueTemplate('range.wider.1', "Your range was wider than the speaker's: {takeRange} against {refRange} semitones.",
        "Try it calmer, with smaller jumps."),
  ],
  // Emphasis
  'emphasis_moved': [
    CueTemplate('emphasis.moved.1', "The speaker stressed ‘{word}’. You stressed ‘{instead}’.",
        "Make ‘{word}’ longer and higher, and let ‘{instead}’ go lighter."),
    CueTemplate('emphasis.moved.2', "The key word here is ‘{word}’, but ‘{instead}’ stood out in your take.",
        "Hear the group again and lean on ‘{word}’."),
  ],
  'emphasis_weak': [
    CueTemplate('emphasis.weak.1', "The speaker leaned on ‘{word}’. In your take no word stood out.",
        "Lean on ‘{word}’: a little longer, a little higher."),
  ],
  // Rhythm
  'stretched': [
    CueTemplate('rhythm.stretched.1', "You held ‘{word}’ longer than the speaker did.",
        "Hear ‘{word}’ in context and keep it short."),
  ],
  'compressed': [
    CueTemplate('rhythm.compressed.1', "‘{word}’ was rushed compared with the original.",
        "Give ‘{word}’ its full length."),
  ],
  // Pauses
  'extra_pause': [
    CueTemplate('pauses.extra.1', "You paused between ‘{before}’ and ‘{after}’.",
        "Listen to the two words together, then try them in one breath."),
    CueTemplate('pauses.extra.2', "There's a {takeMs} ms break after ‘{before}’ that the speaker doesn't make.",
        "Link ‘{before}’ straight into ‘{after}’."),
  ],
  'missing_pause': [
    CueTemplate('pauses.missing.1', "The speaker pauses after ‘{before}’. You ran straight on.",
        "Leave a short break after ‘{before}’."),
  ],
  'longer_pause': [
    CueTemplate('pauses.longer.1', "Your pause after ‘{before}’ was longer: {takeMs} ms against {refMs} ms.",
        "Hear both, then shorten the break."),
  ],
  'shorter_pause': [
    CueTemplate('pauses.shorter.1', "The speaker takes a longer pause after ‘{before}’: {refMs} ms against your {takeMs} ms.",
        "Hear both, then let the pause breathe."),
  ],
  // Pace
  'slower': [
    CueTemplate('pace.slower.1', "You took {percent} % longer than the speaker.", "Try it once at the original's pace."),
  ],
  'slower_pauses': [
    CueTemplate('pace.slower_pauses.1', "You took {percent} % longer, mostly in the pauses.", "Keep the words, shorten the breaks."),
  ],
  'faster': [
    CueTemplate('pace.faster.1', "You were {percent} % faster than the speaker.", "Slow down a touch and give each group room."),
  ],
  // Content
  'omitted': [
    CueTemplate('content.omitted.1', "I didn't hear ‘{word}’.", "Hear the line again and include ‘{word}’."),
  ],
  'substituted': [
    CueTemplate('content.substituted.1', "I heard ‘{heard}’ where the line has ‘{word}’.",
        "Hear ‘{word}’ on its own, then try the line again."),
  ],
  'repeated': [
    CueTemplate('content.repeated.1', "You repeated ‘{word}’.", "Try the line once through without restarting."),
  ],
  'inserted': [
    CueTemplate('content.inserted.1', "I heard an extra ‘{heard}’ near ‘{word}’.", "Hear the line again and say just its words."),
  ],
  // Limited evidence
  'ending_untracked': [
    CueTemplate('evidence.ending_untracked.1', "I couldn't track the end of ‘{word}’.", "Replay it or record just the last phrase."),
  ],
  'no_voice': [
    CueTemplate('evidence.no_voice.1', "I couldn't hear enough voice to compare.",
        "Speak a little louder, closer to the microphone, and try again."),
  ],
  'no_speech': [
    CueTemplate('evidence.no_speech.1', "I didn't hear any words in that take.", "Check the microphone and try again."),
  ],
  'different_words': [
    CueTemplate('evidence.different_words.1', "That sounded like different words from this line.", "Hear the line again, then try it."),
  ],
  'low_coverage': [
    CueTemplate('evidence.low_coverage.1', "I could only compare part of that take.", "Try the line again, all the way through."),
  ],
  // Matches
  'lift_settle': [
    CueTemplate('match.lift_settle.1', "Your voice lifted on ‘{lift}’ and settled on ‘{settle}’.", "Try the whole line without the guide."),
  ],
  'ending_match': [
    CueTemplate('match.ending.1', "Your ending {takeVerb} just like the speaker's.", "Try the whole line without the guide."),
  ],
  'shape_match': [
    CueTemplate('match.shape.1', "Your melody follows the speaker's closely.", "Try the whole line without the guide."),
    CueTemplate('match.shape.2', "That's the speaker's melody.", "Now try it with hints hidden."),
  ],
  'emphasis_match': [
    CueTemplate('match.emphasis.1', "You stressed ‘{word}’, like the speaker.", "Now try it without hints."),
  ],
  'general_match': [
    CueTemplate('match.general.1', "Close to the original in melody, stress and timing.", "Move on, or try the whole line without the guide."),
  ],
};

int get cueTemplateCount => cueTemplates.values.fold(0, (n, v) => n + v.length);
