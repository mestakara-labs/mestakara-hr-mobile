import 'failure.dart';

/// Hasil pemanggilan repository: berhasil ([Ok]) atau gagal ([Err]).
///
/// Repository tidak pernah melempar exception ke atas; semua kegagalan
/// dibungkus menjadi [Err] berisi [Failure].
///
/// Cara pakai:
///   switch (await repo.summary()) {
///     case Ok(:final value): ...
///     case Err(:final failure): showMessage(failure.message);
///   }
sealed class Result<T> {
  const Result();

  /// Nilai jika berhasil, null jika gagal.
  T? get valueOrNull => switch (this) {
    Ok(:final value) => value,
    Err() => null,
  };

  /// Nilai jika berhasil; jika gagal, [Failure] dilempar.
  ///
  /// Dipakai di FutureProvider agar kegagalan tampil lewat AsyncValue.error.
  T get valueOrThrow => switch (this) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}
