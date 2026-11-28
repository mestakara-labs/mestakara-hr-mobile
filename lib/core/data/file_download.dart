import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Mengunduh file biner (xlsx/pdf) dari API ke folder privat aplikasi.
///
/// Nama file diambil dari header Content-Disposition; bila tidak ada,
/// dipakai [fallbackName]. Mengembalikan path lengkap file tersimpan.
/// Boleh melempar exception; repository membungkusnya dengan guard().
Future<({String path, String name})> downloadToAppDir(
  Dio dio,
  String url, {
  Map<String, dynamic>? query,
  required String fallbackName,
}) async {
  final res = await dio.get<List<int>>(
    url,
    queryParameters: query,
    options: Options(responseType: ResponseType.bytes),
  );
  final name = fileNameFromDisposition(
        res.headers.value('content-disposition'),
      ) ??
      fallbackName;
  final dir = await getApplicationDocumentsDirectory();
  final folder = Directory(p.join(dir.path, 'unduhan'));
  await folder.create(recursive: true);
  final file = File(p.join(folder.path, name));
  await file.writeAsBytes(res.data ?? const [], flush: true);
  return (path: file.path, name: name);
}

/// Nama file dari header Content-Disposition (filename* UTF-8 diutamakan).
String? fileNameFromDisposition(String? header) {
  if (header == null) return null;
  final star = RegExp(r"filename\*=(?:UTF-8'')?([^;]+)", caseSensitive: false)
      .firstMatch(header);
  if (star != null) {
    return Uri.decodeComponent(star.group(1)!.trim().replaceAll('"', ''));
  }
  final plain = RegExp(r'filename="?([^";]+)"?', caseSensitive: false)
      .firstMatch(header);
  final name = plain?.group(1)?.trim();
  // Buang karakter yang tidak boleh ada di nama file.
  return name?.replaceAll(RegExp(r'[\/:*?"<>|]'), '_');
}
