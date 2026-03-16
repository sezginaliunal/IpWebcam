sealed class Failure {
  final String message;
  const Failure(this.message);
}

final class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

final class WebSocketFailure extends Failure {
  const WebSocketFailure(super.message);
}

final class CameraFailure extends Failure {
  const CameraFailure(super.message);
}

final class WebRTCFailure extends Failure {
  const WebRTCFailure(super.message);
}

final class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}

final class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}

// Result type
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  final T data;
  const Success(this.data);
}

final class Failure$<T> extends Result<T> {
  final Failure failure;
  const Failure$(this.failure);
}

extension ResultExtension<T> on Result<T> {
  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure$<T>;

  T? get dataOrNull => switch (this) {
        Success<T>(:final data) => data,
        Failure$<T>() => null,
      };

  Failure? get failureOrNull => switch (this) {
        Success<T>() => null,
        Failure$<T>(:final failure) => failure,
      };
}
