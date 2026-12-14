import 'package:equatable/equatable.dart';
import 'package:music_theory/music_theory.dart';

import '../domain/note_description.dart';
import '../domain/step_description.dart';

enum ExplorerMode {
  /// Tap a key to learn its name.
  identify,

  /// Tap two keys to measure the distance between them.
  steps,
}

enum LabelMode { all, cOnly, none }

final class KeyboardExplorerState extends Equatable {
  const KeyboardExplorerState({
    this.mode = ExplorerMode.identify,
    this.labelMode = LabelMode.all,
    this.preference = AccidentalPreference.sharps,
    this.firstMidi = 48, // C3
    this.octaves = 2,
    this.selection = const [],
  });

  final ExplorerMode mode;
  final LabelMode labelMode;
  final AccidentalPreference preference;

  /// Lowest key shown; always a C.
  final int firstMidi;
  final int octaves;

  /// identify: the last key played. steps: the first and (once tapped) second
  /// key of the measurement.
  final List<int> selection;

  int get lastMidi => firstMidi + 12 * octaves;

  static const int lowestC = 24; // C1
  static const int highestC = 108; // C8

  bool get canShiftDown => firstMidi - 12 >= lowestC;
  bool get canShiftUp => lastMidi + 12 <= highestC;

  /// The note shown in identify mode.
  NoteDescription? get description => selection.isEmpty
      ? null
      : NoteDescription.ofKey(selection.last, prefer: preference);

  /// The measurement shown in steps mode, once two keys are chosen.
  StepDescription? get step =>
      mode == ExplorerMode.steps && selection.length == 2
      ? StepDescription.between(selection[0], selection[1])
      : null;

  KeyboardExplorerState copyWith({
    ExplorerMode? mode,
    LabelMode? labelMode,
    AccidentalPreference? preference,
    int? firstMidi,
    int? octaves,
    List<int>? selection,
  }) => KeyboardExplorerState(
    mode: mode ?? this.mode,
    labelMode: labelMode ?? this.labelMode,
    preference: preference ?? this.preference,
    firstMidi: firstMidi ?? this.firstMidi,
    octaves: octaves ?? this.octaves,
    selection: selection ?? this.selection,
  );

  @override
  List<Object?> get props => [
    mode,
    labelMode,
    preference,
    firstMidi,
    octaves,
    selection,
  ];
}
