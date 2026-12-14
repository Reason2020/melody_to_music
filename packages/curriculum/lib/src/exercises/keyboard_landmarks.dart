import 'package:music_theory/music_theory.dart';

/// How to find each white key from the pattern of black keys (groups of two
/// and three). These are the standard keyboard "landmarks" taught in
/// beginner theory and piano method books.
String landmarkFor(NoteLetter letter) => switch (letter) {
  NoteLetter.c => 'C is the white key just left of a group of two black keys.',
  NoteLetter.d => 'D sits between the two black keys of a group of two.',
  NoteLetter.e => 'E is the white key just right of a group of two black keys.',
  NoteLetter.f =>
    'F is the white key just left of a group of three black keys.',
  NoteLetter.g =>
    'G sits between the first and second black keys of a group of three.',
  NoteLetter.a =>
    'A sits between the second and third black keys of a group of three.',
  NoteLetter.b =>
    'B is the white key just right of a group of three black keys.',
};
