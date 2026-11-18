import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mestakara_hr_mobile/core/api_client.dart';

/// Menangkap header request tanpa jaringan.
class _EchoAdapter implements HttpClientAdapter {
  Map<String, dynamic>? headers;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers = Map.of(options.headers);
    return ResponseBody.fromString('{}', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<Map<String, dynamic>?> send(PendingEventsInterceptor i) async {
    final adapter = _EchoAdapter();
    final dio = Dio()
      ..httpClientAdapter = adapter
      ..interceptors.add(i);
    await dio.get('https://contoh.test/mobile/today');
    return adapter.headers;
  }

  test('mengirim X-Pending-Events berisi jumlah antrean', () async {
    final h = await send(PendingEventsInterceptor(count: () async => 2));
    expect(h?['X-Pending-Events'], '2');
  });

  test('antrean kosong tetap dikirim sebagai 0', () async {
    final h = await send(PendingEventsInterceptor(count: () async => 0));
    expect(h?['X-Pending-Events'], '0');
  });

  test('antrean tak terbaca: request tetap jalan tanpa header', () async {
    final h = await send(
      PendingEventsInterceptor(count: () async => throw StateError('db')),
    );
    expect(h, isNotNull);
    expect(h!.containsKey('X-Pending-Events'), isFalse);
  });
}
