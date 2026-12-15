import 'dart:async';

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import '../../../app/router/app_routes.dart';
import '../../learn/application/lesson_catalog_cubit.dart';
import '../application/settings_cubit.dart';

/// Sound, note names, progress and the welcome tour.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  /// Common concert pitches offered as shortcuts.
  static const pitches = [
    (415.0, 'Baroque'),
    (432.0, '432'),
    (440.0, 'Standard'),
    (442.0, 'Orchestra'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (a, b) => b.error != null && a.error != b.error,
        listener: (context, state) =>
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.error!))),
        builder: (context, state) {
          final cubit = context.read<SettingsCubit>();
          final s = state.settings;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Sound', style: text.titleMedium),
              const SizedBox(height: 8),
              Text('Volume: ${(s.volume * 100).round()}%'),
              Slider(
                value: s.volume,
                divisions: 20,
                label: '${(s.volume * 100).round()}%',
                semanticFormatterCallback: (v) =>
                    '${(v * 100).round()} percent',
                onChanged: (v) => unawaited(cubit.setVolume(v)),
              ),
              const SizedBox(height: 8),
              Text('Concert pitch: A4 = ${s.tuningA4.round()} Hz'),
              Slider(
                value: s.tuningA4,
                min: AudioEngine.minTuningA4,
                max: AudioEngine.maxTuningA4,
                divisions: (AudioEngine.maxTuningA4 - AudioEngine.minTuningA4)
                    .round(),
                label: '${s.tuningA4.round()} Hz',
                semanticFormatterCallback: (v) => 'A4 = ${v.round()} hertz',
                onChanged: (v) => unawaited(cubit.setTuning(v.roundToDouble())),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (hz, name) in pitches)
                    ChoiceChip(
                      label: Text('$name (${hz.round()})'),
                      selected: s.tuningA4 == hz,
                      onSelected: (_) => unawaited(cubit.setTuning(hz)),
                    ),
                ],
              ),
              Text(
                '440 Hz is the international standard. The app teaches equal '
                'temperament; changing the pitch moves every note together.',
                style: text.bodySmall,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: cubit.playTestTone,
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Play A4'),
                ),
              ),
              const Divider(height: 32),
              Text('Note names', style: text.titleMedium),
              const SizedBox(height: 8),
              Text(
                'How the Playground names black keys at first. Lessons always '
                'use the spelling the music needs.',
                style: text.bodySmall,
              ),
              const SizedBox(height: 8),
              SegmentedButton<AccidentalPreference>(
                segments: const [
                  ButtonSegment(
                    value: AccidentalPreference.sharps,
                    label: Text('Sharps (C♯)'),
                  ),
                  ButtonSegment(
                    value: AccidentalPreference.flats,
                    label: Text('Flats (D♭)'),
                  ),
                ],
                selected: {s.preference},
                onSelectionChanged: (v) =>
                    unawaited(cubit.setPreference(v.first)),
              ),
              const Divider(height: 32),
              Text('Progress', style: text.titleMedium),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmReset(context),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset all progress'),
                ),
              ),
              const Divider(height: 32),
              Text('Help', style: text.titleMedium),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.push(AppRoutes.welcome),
                  icon: const Icon(Icons.waving_hand_outlined),
                  label: const Text('Show the welcome tour'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();
    final catalog = context.read<LessonCatalogCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset all progress?'),
        content: const Text(
          'Completed lessons and exercise scores will be forgotten. This '
          'cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final done = await cubit.resetProgress([
      for (final l in Curriculum.lessons) l.id,
    ]);
    await catalog.refresh();
    if (done) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Progress has been reset.')),
      );
    }
  }
}
