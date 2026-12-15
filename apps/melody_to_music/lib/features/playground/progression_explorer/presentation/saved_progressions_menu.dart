import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import '../application/progression_explorer_cubit.dart';
import '../application/saved_progressions_cubit.dart';
import '../domain/saved_progression.dart';

enum _Action { save, open }

/// The "Saved" menu of the progression builder: save the progression under a
/// name, or open (or delete) a saved one.
class SavedProgressionsMenu extends StatefulWidget {
  const SavedProgressionsMenu({
    super.key,
    required this.state,
    required this.onOpen,
  });

  final ProgressionExplorerState state;
  final ValueChanged<SavedProgression> onOpen;

  @override
  State<SavedProgressionsMenu> createState() => _SavedProgressionsMenuState();
}

class _SavedProgressionsMenuState extends State<SavedProgressionsMenu> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<SavedProgressionsCubit>().load());
  }

  Future<void> _save() async {
    final cubit = context.read<SavedProgressionsCubit>();
    final progression = widget.state.progression;
    final bpm = widget.state.bpm;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(progression: progression),
    );
    if (name != null) await cubit.save(name, progression, bpm);
  }

  Future<void> _open() async {
    final cubit = context.read<SavedProgressionsCubit>();
    final chosen = await showModalBottomSheet<SavedProgression>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const _SavedList()),
    );
    if (chosen != null && mounted) widget.onOpen(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final canSave =
        widget.state.numerals.isNotEmpty && widget.state.chords != null;
    return BlocListener<SavedProgressionsCubit, SavedProgressionsState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.message!))),
      child: PopupMenuButton<_Action>(
        tooltip: 'Saved progressions',
        onSelected: (action) => unawaited(switch (action) {
          _Action.save => _save(),
          _Action.open => _open(),
        }),
        itemBuilder: (_) => [
          PopupMenuItem(
            value: _Action.save,
            enabled: canSave,
            child: const Text('Save this progression…'),
          ),
          const PopupMenuItem(value: _Action.open, child: Text('Open saved…')),
        ],
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Text('Saved'), Icon(Icons.arrow_drop_down)],
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.progression});

  final Progression progression;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(
    text: SavedProgressionsCubit.suggestedName(widget.progression),
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_name.text);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Save progression'),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: SavedProgressionsCubit.maxNameLength,
        decoration: const InputDecoration(labelText: 'Name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

class _SavedList extends StatelessWidget {
  const _SavedList();

  Future<void> _delete(BuildContext context, SavedProgression saved) async {
    final cubit = context.read<SavedProgressionsCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this progression?'),
        content: Text(saved.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.delete(saved);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SavedProgressionsCubit, SavedProgressionsState>(
      builder: (context, state) {
        if (state.loading) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(heightFactor: 1, child: CircularProgressIndicator()),
          );
        }
        if (state.items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Text(
              'Nothing saved yet. Build a progression, then choose Saved → '
              'Save this progression.',
            ),
          );
        }
        return ListView(
          shrinkWrap: true,
          children: [
            for (final s in state.items)
              ListTile(
                title: Text(s.name),
                subtitle: Text(
                  '${s.progression.chordSymbols} · ${s.progression.key.name} · '
                  '♩ = ${s.bpm}',
                ),
                onTap: () => Navigator.of(context).pop(s),
                trailing: IconButton(
                  tooltip: 'Delete ${s.name}',
                  onPressed: () => unawaited(_delete(context, s)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
          ],
        );
      },
    );
  }
}
