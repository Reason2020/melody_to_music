import '../model/lesson.dart';

/// Sources for the fundamentals and interval lessons.
const List<Reference> fundamentalsReferences = [
  Reference(
    title: 'Open Music Theory (Gotham et al.): Fundamentals',
    url: 'https://viva.pressbooks.pub/openmusictheory/',
  ),
  Reference(
    title: 'musictheory.net: Lessons',
    url: 'https://www.musictheory.net/lessons',
  ),
];

/// Sources for the harmony lessons.
const List<Reference> harmonyReferences = [
  Reference(
    title: 'Open Music Theory (Gotham et al.): Diatonic harmony',
    url: 'https://viva.pressbooks.pub/openmusictheory/',
  ),
  Reference(
    title: 'musictheory.net: Diatonic triads, Roman numeral analysis',
    url: 'https://www.musictheory.net/lessons',
  ),
];

const Reference _openMusicTheory = Reference(
  title: 'Open Music Theory (Gotham et al.)',
  url: 'https://viva.pressbooks.pub/openmusictheory/',
);

/// Sources for key signatures and the circle of fifths.
const List<Reference> keyReferences = [
  _openMusicTheory,
  Reference(
    title: 'musictheory.net: Key Signatures',
    url: 'https://www.musictheory.net/lessons/24',
  ),
];

/// Sources for minor scales and minor-key harmony.
const List<Reference> minorReferences = [
  _openMusicTheory,
  Reference(
    title: 'musictheory.net: The Minor Scales',
    url: 'https://www.musictheory.net/lessons/22',
  ),
];

/// Sources for seventh chords and applied dominants.
const List<Reference> seventhReferences = [
  _openMusicTheory,
  Reference(
    title: 'musictheory.net: Seventh Chords',
    url: 'https://www.musictheory.net/lessons/45',
  ),
  Reference(
    title: 'musictheory.net: Diatonic Seventh Chords',
    url: 'https://www.musictheory.net/lessons/46',
  ),
];

/// Sources for the modes.
const List<Reference> modeReferences = [_openMusicTheory];
