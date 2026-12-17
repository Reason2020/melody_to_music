import 'package:curriculum/curriculum.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/result.dart';
import '../domain/lesson_progress.dart';
import '../domain/progress_repository.dart';

final class LessonPlayerState extends Equatable {
  const LessonPlayerState({
    required this.lesson,
    required this.progress,
    this.loading = true,
    this.sectionIndex = 0,
    this.completedBlocks = const {},
    this.finished = false,
    this.saveError,
  });

  final Lesson lesson;
  final LessonProgress progress;
  final bool loading;
  final int sectionIndex;

  /// "section:block" keys of required blocks finished in this session.
  final Set<String> completedBlocks;

  /// The lesson was just completed (shows the summary).
  final bool finished;

  /// Set when progress could not be saved; the lesson still works.
  final String? saveError;

  LessonSection get section => lesson.sections[sectionIndex];
  bool get isLastSection => sectionIndex == lesson.sections.length - 1;

  static String blockKey(int section, int block) => '$section:$block';

  bool isBlockDone(int block) =>
      completedBlocks.contains(blockKey(sectionIndex, block)) ||
      progress.completedSections.contains(sectionIndex);

  /// Required blocks still to do in the current section.
  int get remainingInSection => [
    for (final (i, b) in section.blocks.indexed)
      if (b.requiresCompletion && !isBlockDone(i)) i,
  ].length;

  bool get canContinue => remainingInSection == 0;

  /// Only sections already reached can be revisited: the current one and any
  /// earlier one, or one whose previous section is finished.
  bool canGoTo(int index) =>
      index >= 0 &&
      index < lesson.sections.length &&
      (index <= sectionIndex || progress.completedSections.contains(index - 1));

  LessonPlayerState copyWith({
    LessonProgress? progress,
    bool? loading,
    int? sectionIndex,
    Set<String>? completedBlocks,
    bool? finished,
    String? saveError,
    bool clearSaveError = false,
  }) => LessonPlayerState(
    lesson: lesson,
    progress: progress ?? this.progress,
    loading: loading ?? this.loading,
    sectionIndex: sectionIndex ?? this.sectionIndex,
    completedBlocks: completedBlocks ?? this.completedBlocks,
    finished: finished ?? this.finished,
    saveError: clearSaveError ? null : saveError ?? this.saveError,
  );

  @override
  List<Object?> get props => [
    lesson.id,
    progress,
    loading,
    sectionIndex,
    completedBlocks,
    finished,
    saveError,
  ];
}

/// Walks the learner through a lesson's sections and records progress.
class LessonPlayerCubit extends Cubit<LessonPlayerState> {
  LessonPlayerCubit({
    required Lesson lesson,
    required this._repository,
    DateTime Function()? clock,
    this.onProgress,
  }) : _clock = clock ?? DateTime.now,
       super(
         LessonPlayerState(
           lesson: lesson,
           progress: LessonProgress(lessonId: lesson.id),
         ),
       );

  final ProgressRepository _repository;
  final DateTime Function() _clock;

  /// Called with every change of progress, e.g. to update the lesson list.
  final void Function(LessonProgress progress)? onProgress;

  /// Loads progress and resumes at the first unfinished section.
  Future<void> start() async {
    final result = await _repository.load(state.lesson.id);
    final progress = switch (result) {
      Ok(:final value) => value,
      Err() => state.progress,
    };
    var resumeAt = 0;
    if (!progress.isComplete) {
      while (resumeAt < state.lesson.sections.length - 1 &&
          progress.completedSections.contains(resumeAt)) {
        resumeAt++;
      }
    }
    emit(
      state.copyWith(
        progress: progress,
        loading: false,
        sectionIndex: resumeAt,
        saveError: result is Err<LessonProgress>
            ? 'Your earlier progress could not be loaded.'
            : null,
      ),
    );
  }

  void completeBlock(int blockIndex) {
    final key = LessonPlayerState.blockKey(state.sectionIndex, blockIndex);
    if (state.completedBlocks.contains(key)) return;
    emit(state.copyWith(completedBlocks: {...state.completedBlocks, key}));
  }

  Future<void> recordScore(String exerciseId, ExerciseScore score) =>
      _save(state.progress.withScore(exerciseId, score, _clock()));

  /// Finishes the current section and moves on (or completes the lesson).
  Future<void> next() async {
    if (!state.canContinue) return;
    var progress = state.progress.withSectionCompleted(
      state.sectionIndex,
      _clock(),
    );
    if (state.isLastSection) {
      progress = progress.completed(_clock());
      emit(state.copyWith(progress: progress, finished: true));
    } else {
      emit(
        state.copyWith(
          progress: progress,
          sectionIndex: state.sectionIndex + 1,
        ),
      );
    }
    await _save(progress);
  }

  void goToSection(int index) {
    if (!state.canGoTo(index)) return;
    emit(state.copyWith(sectionIndex: index, finished: false));
  }

  void reviewFromStart() =>
      emit(state.copyWith(sectionIndex: 0, finished: false));

  Future<void> _save(LessonProgress progress) async {
    emit(state.copyWith(progress: progress));
    onProgress?.call(progress);
    final result = await _repository.save(progress);
    emit(
      result is Err<void>
          ? state.copyWith(saveError: 'Progress could not be saved.')
          : state.copyWith(clearSaveError: true),
    );
  }
}
