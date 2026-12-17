import 'dart:async';

import 'package:curriculum/curriculum.dart'
    show explainBarlineCrossing, explainBarFill;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/note_symbol.dart';
import '../../../../shared/music_ui/rhythm_grid.dart';
import '../application/rhythm_explorer_cubit.dart';

/// Playground → Rhythm: build a bar from note values and rests, see it on
/// the beat grid, and hear it over the metronome.
class RhythmExplorerPage extends StatefulWidget {
  const RhythmExplorerPage({super.key});

  @override
  State<RhythmExplorerPage> createState() => _RhythmExplorerPageState();
}

class _RhythmExplorerPageState extends State<RhythmExplorerPage> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<RhythmExplorerCubit>().start());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rhythm')),
      body: BlocBuilder<RhythmExplorerCubit, RhythmExplorerState>(
        builder: (context, state) {
          final cubit = context.read<RhythmExplorerCubit>();
          final text = Theme.of(context).textTheme;
          final layout = state.layout;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Text(
                'Pick a note value, then add notes and rests until the bar is '
                'full. Every note is a C, so you only hear the rhythm.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 16),
              const _Label('Time signature'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final m in RhythmExplorerCubit.meters)
                    ChoiceChip(
                      label: Text('$m'),
                      tooltip: '${m.beatCount} beats in a bar',
                      selected: m == state.meter,
                      onSelected: (_) => cubit.setMeter(m),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              const _Label('Tempo'),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  IconButton.outlined(
                    tooltip: 'Slower',
                    onPressed: state.bpm > RhythmExplorerCubit.minBpm
                        ? cubit.slower
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Text('${state.bpm} beats a minute', style: text.titleMedium),
                  IconButton.outlined(
                    tooltip: 'Faster',
                    onPressed: state.bpm < RhythmExplorerCubit.maxBpm
                        ? cubit.faster
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _Label('Length'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final n in [1, 2])
                    ChoiceChip(
                      label: Text(n == 1 ? '1 bar' : '$n bars'),
                      selected: n == state.bars,
                      onSelected: (_) => cubit.setBars(n),
                    ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Metronome'),
                subtitle: const Text('Clicks on every beat, after a count-in'),
                value: state.metronome,
                onChanged: cubit.setMetronome,
              ),
              const SizedBox(height: 4),
              const _Label('Note value'),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final v in RhythmExplorerCubit.palette)
                    ChoiceChip(
                      label: NoteSymbol(value: v),
                      selected: v == state.pen,
                      onSelected: (_) => cubit.setPen(v),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: cubit.addNote,
                    icon: const Icon(Icons.music_note_rounded),
                    label: Text('Add ${valueWords(state.pen)} note'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: cubit.addRest,
                    icon: const Icon(Icons.pause_rounded),
                    label: Text('Add ${valueWords(state.pen, rest: true)}'),
                  ),
                  TextButton(
                    onPressed: state.events.isEmpty ? null : cubit.undo,
                    child: const Text('Undo'),
                  ),
                  TextButton(
                    onPressed: state.events.isEmpty ? null : cubit.clear,
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              RhythmGrid(
                layout: layout,
                bars: state.bars,
                highlighted: state.playingIndex,
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  state.events.isEmpty
                      ? 'Nothing yet: add a note or a rest.'
                      : explainBarFill(
                          layout,
                          state.bars,
                          palette: RhythmExplorerCubit.palette,
                        ),
                  style: text.bodyMedium?.copyWith(
                    color: state.fill == BarFill.exact
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    fontWeight: state.fill == BarFill.exact
                        ? FontWeight.w700
                        : null,
                  ),
                ),
              ),
              for (final crossing in layout.barlineCrossings)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    explainBarlineCrossing(crossing),
                    style: text.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: state.playing
                      ? cubit.stop
                      : state.events.isEmpty
                      ? null
                      : cubit.play,
                  icon: Icon(
                    state.playing
                        ? Icons.stop_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(state.playing ? 'Stop' : 'Play'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        header: true,
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      ),
    );
  }
}
