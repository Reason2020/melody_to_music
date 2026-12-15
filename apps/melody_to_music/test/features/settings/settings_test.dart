import 'dart:convert';

import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/app/app.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/core/error/result.dart';
import 'package:melody_to_music/features/learn/application/lesson_catalog_cubit.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/lesson_progress.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';
import 'package:melody_to_music/features/playground/chord_explorer/application/chord_explorer_cubit.dart';
import 'package:melody_to_music/features/playground/keyboard_explorer/application/keyboard_explorer_cubit.dart';
import 'package:melody_to_music/features/settings/application/settings_cubit.dart';
import 'package:melody_to_music/features/settings/data/local_settings_repository.dart';
import 'package:melody_to_music/features/settings/domain/app_settings.dart';
import 'package:music_theory/music_theory.dart';

import '../../helpers/fake_audio_engine.dart';
import '../../helpers/test_dependencies.dart';

void main() {
  group('AppSettings', () {
    test('round-trips through JSON', () {
      const s = AppSettings(
        tuningA4: 432,
        volume: 0.5,
        preference: AccidentalPreference.flats,
        onboardingDone: true,
      );
      expect(AppSettings.fromJson(s.toJson()), s);
    });

    test('bad or missing values fall back to defaults', () {
      expect(AppSettings.fromJson(const {}), const AppSettings());
      expect(
        AppSettings.fromJson(const {
          'tuningA4': 'loud',
          'volume': 7,
          'preference': 'neither',
        }),
        const AppSettings(volume: 1),
      );
    });
  });

  group('SettingsCubit', () {
    late InMemoryKeyValueStore store;
    late FakeAudioEngine audio;
    late SettingsCubit cubit;

    setUp(() {
      store = InMemoryKeyValueStore();
      audio = FakeAudioEngine();
      cubit = SettingsCubit(
        LocalSettingsRepository(store),
        audio,
        LocalProgressRepository(store),
      );
    });

    test(
      'loads stored settings and applies them to the audio engine',
      () async {
        store.values[LocalSettingsRepository.key] = jsonEncode(
          const AppSettings(tuningA4: 442, volume: 0.25).toJson(),
        );
        await cubit.load();
        expect(cubit.settings.tuningA4, 442);
        expect(audio.tuningA4, 442);
        expect(audio.volume, 0.25);
      },
    );

    test('changes apply at once and are saved', () async {
      await cubit.load();
      await cubit.setTuning(415);
      await cubit.setVolume(0.6);
      await cubit.setPreference(AccidentalPreference.flats);
      expect(audio.tuningA4, 415);
      expect(audio.volume, 0.6);
      final stored = AppSettings.fromJson(
        jsonDecode(store.values[LocalSettingsRepository.key]!)
            as Map<String, Object?>,
      );
      expect(stored, cubit.settings);
      // Out-of-range values are clamped.
      await cubit.setTuning(1000);
      expect(cubit.settings.tuningA4, 480);
      await cubit.setVolume(-1);
      expect(cubit.settings.volume, 0);
    });

    test('a damaged document gives defaults and reports the problem', () async {
      store.values[LocalSettingsRepository.key] = '{not json';
      await cubit.load();
      expect(cubit.settings, const AppSettings());
      expect(cubit.state.error, contains('Could not read settings'));
    });

    test('reset progress forgets every lesson', () async {
      final progress = LocalProgressRepository(store);
      await progress.save(
        LessonProgress(lessonId: 'a', completedAt: DateTime.utc(2026)),
      );
      expect(await cubit.resetProgress(['a', 'b']), isTrue);
      final loaded = (await progress.load('a')) as Ok<LessonProgress>;
      expect(loaded.value.isStarted, isFalse);
    });

    test('test tone plays A4', () async {
      await audio.initialize();
      cubit.playTestTone();
      expect(audio.log, ['chord [69]']);
    });
  });

  test('explorers start with the chosen note names', () {
    final audio = FakeAudioEngine();
    final chords = ChordExplorerCubit(
      audio,
      preference: AccidentalPreference.flats,
    )..keyDown(61);
    expect(chords.state.chord!.symbol, 'D♭');
    final keyboard = KeyboardExplorerCubit(
      audio,
      preference: AccidentalPreference.flats,
    );
    expect(keyboard.state.preference, AccidentalPreference.flats);
  });

  testWidgets('settings page: pitch, volume, names and reset', (tester) async {
    tester.view.physicalSize = const Size(500, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final audio = await registerTestDependencies();
    final progress = getIt<ProgressRepository>();
    await progress.save(
      LessonProgress(
        lessonId: Curriculum.lessons.first.id,
        completedAt: DateTime.utc(2026),
      ),
    );
    await tester.pumpWidget(const MelodyToMusicApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Concert pitch: A4 = 440 Hz'), findsOneWidget);

    await tester.tap(find.text('Baroque (415)'));
    await tester.pumpAndSettle();
    expect(find.text('Concert pitch: A4 = 415 Hz'), findsOneWidget);
    expect(audio.tuningA4, 415);

    await tester.tap(find.text('Flats (D♭)'));
    await tester.pumpAndSettle();
    expect(
      getIt<SettingsCubit>().settings.preference,
      AccidentalPreference.flats,
    );

    await tester.tap(find.text('Reset all progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Progress has been reset.'), findsOneWidget);
    final catalog = tester
        .element(find.byType(Scaffold).first)
        .read<LessonCatalogCubit>();
    expect(catalog.state.completed, 0);
  });
}
