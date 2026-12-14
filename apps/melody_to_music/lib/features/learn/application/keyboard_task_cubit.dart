import 'package:flutter_bloc/flutter_bloc.dart';

/// "Find every C": tracks which target keys have been played.
class KeyboardTaskCubit extends Cubit<Set<int>> {
  KeyboardTaskCubit(this.targets) : super(const {});

  final Set<int> targets;

  bool get done => state.containsAll(targets);

  void played(int midi) {
    if (targets.contains(midi) && !state.contains(midi)) {
      emit({...state, midi});
    }
  }
}
