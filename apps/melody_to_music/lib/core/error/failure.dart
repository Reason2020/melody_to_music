import 'package:equatable/equatable.dart';

/// Base type for expected, recoverable errors crossing layer boundaries.
///
/// Repositories return failures explicitly instead of throwing; unexpected
/// programmer errors may still throw.
sealed class Failure extends Equatable {
  const Failure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

final class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

final class AudioFailure extends Failure {
  const AudioFailure(super.message);
}

final class ContentFailure extends Failure {
  const ContentFailure(super.message);
}
