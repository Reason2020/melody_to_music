import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/application/keyboard_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/application/keyboard_explorer_state.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';

void main() {
  late FakeAudioEngine audio;

  setUp(() async {
    audio = FakeAudioEngine();
    await audio.initialize();
  });

  test('pressing and releasing a key plays and releases a note', () {
    final cubit = KeyboardExplorerCubit(audio)
      ..keyDown(60)
      ..keyUp(60);
    expect(audio.log, ['on 60', 'off 60']);
    expect(cubit.state.description!.name.toString(), 'C4');
  });

  test('pressing a key that is already sounding retriggers it', () {
    KeyboardExplorerCubit(audio)
      ..keyDown(60)
      ..keyDown(60);
    expect(audio.log, ['on 60', 'off 60', 'on 60']);
  });

  test('does not play before audio is ready, but still names the key', () {
    final cubit = KeyboardExplorerCubit(FakeAudioEngine())..keyDown(61);
    expect(cubit.state.description!.name.toString(), 'C#4');
  });

  test('closing releases sounding notes', () async {
    final cubit = KeyboardExplorerCubit(audio)..keyDown(64);
    await cubit.close();
    expect(audio.log.last, 'off 64');
  });

  blocTest<KeyboardExplorerCubit, KeyboardExplorerState>(
    'steps mode: two taps measure, a third starts over',
    build: () => KeyboardExplorerCubit(audio),
    act: (c) => c
      ..setMode(ExplorerMode.steps)
      ..keyDown(64)
      ..keyDown(65)
      ..keyDown(67),
    verify: (c) => expect(c.state.selection, [67]),
    expect: () => [
      isA<KeyboardExplorerState>().having(
        (s) => s.mode,
        'mode',
        ExplorerMode.steps,
      ),
      isA<KeyboardExplorerState>().having((s) => s.step, 'step', isNull),
      isA<KeyboardExplorerState>()
          .having((s) => s.step!.semitones, 'semitones', 1)
          .having((s) => s.step!.isWhiteKeyHalfStep, 'E–F', isTrue),
      isA<KeyboardExplorerState>().having((s) => s.selection, 'selection', [
        67,
      ]),
    ],
  );

  test('switching mode clears the selection', () {
    final cubit = KeyboardExplorerCubit(audio)
      ..keyDown(60)
      ..setMode(ExplorerMode.steps);
    expect(cubit.state.selection, isEmpty);
  });

  test('flat preference changes the spelling of black keys', () {
    final cubit = KeyboardExplorerCubit(audio)
      ..togglePreference()
      ..keyDown(70);
    expect(cubit.state.preference, AccidentalPreference.flats);
    expect(cubit.state.description!.name.toString(), 'Bb4');
  });

  test('octave shifting stays within C1–C8', () {
    final cubit = KeyboardExplorerCubit(audio);
    expect(cubit.state.firstMidi, 48);
    for (var i = 0; i < 10; i++) {
      cubit.shiftOctave(-1);
    }
    expect(cubit.state.firstMidi, 24);
    for (var i = 0; i < 10; i++) {
      cubit.shiftOctave(1);
    }
    expect(cubit.state.lastMidi, 108);
  });

  test('more octaves never run past C8', () {
    final cubit = KeyboardExplorerCubit(audio);
    for (var i = 0; i < 10; i++) {
      cubit.shiftOctave(1);
    }
    cubit.setOctaves(4);
    expect(cubit.state.lastMidi, lessThanOrEqualTo(108));
    expect(cubit.state.octaves, 4);
  });
}
