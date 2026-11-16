import 'dart:developer' as developer;

import '../api_client.dart';
import '../domain/failure.dart';
import '../domain/result.dart';

/// Menjalankan [body] dan mengubah exception apa pun menjadi [Result].
///
/// Satu-satunya tempat exception diterjemahkan menjadi [Failure].
/// Dipakai di setiap file `*_repository_impl.dart`:
///
/// ```dart
/// Future<Result<LeaveSummary>> summary() =>
///     guard(() => _remote.summary());
/// ```
Future<Result<T>> guard<T>(Future<T> Function() body) async {
  try {
    return Ok(await body());
  } on Failure catch (f) {
    return Err(f);
  } catch (error, stack) {
    final failure = failureFrom(error);
    if (failure is UnexpectedFailure) {
      // Hanya jenis error & stack yang dicatat, bukan isinya: pesan bisa
      // memuat data pribadi (curhat, upah) yang tidak boleh keluar (PRD 6).
      developer.log(
        'Kesalahan tak terduga: ${error.runtimeType}',
        name: 'guard',
        stackTrace: stack,
      );
    }
    return Err(failure);
  }
}

/// Menerjemahkan exception dari lapisan data menjadi [Failure].
Failure failureFrom(Object error) {
  final api = ApiException.from(error);
  if (api.isNetworkError) return NetworkFailure(api.message);
  if (api.statusCode == 401) return const UnauthorizedFailure();
  if (api.statusCode != null) {
    return ServerFailure(
      api.message,
      code: api.code,
      statusCode: api.statusCode,
      data: api.data,
    );
  }
  return const UnexpectedFailure();
}
