// Memeriksa aturan import antar-lapisan (lihat README, bagian Arsitektur).
//
// Jalankan:  dart run tool/check_imports.dart
// Keluar dengan kode 1 jika ada pelanggaran.
//
// Aturan:
//  1. File di `domain/` (fitur maupun lib/core/domain/) hanya boleh import
//     `dart:*`, paket Dart murni di [_pureDartPackages], dan file lain di
//     dalam folder `domain/`. Flutter, Dio, Riverpod, dsb. dilarang.
//  2. Sebuah fitur hanya boleh import `domain/` milik fitur lain.
//  3. `data/` tidak boleh import `presentation/`.
import 'dart:io';

const _package = 'package:mestakara_hr_mobile/';

/// Paket tanpa Flutter/IO yang boleh dipakai domain (hitungan murni).
const _pureDartPackages = {'latlong2'};

void main() {
  final lib = Directory('lib').absolute;
  final libPath = _norm(lib.path);
  final violations = <String>[];

  for (final file in lib.listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    final from = _norm(file.absolute.path).substring(libPath.length + 1);
    final lines = file.readAsLinesSync();

    for (var i = 0; i < lines.length; i++) {
      final match = RegExp(r'''^\s*(import|export)\s+['"]([^'"]+)['"]''')
          .firstMatch(lines[i]);
      if (match == null) continue;
      final uri = match.group(2)!;
      final target = _resolve(from, uri);
      final error = _check(from, uri, target);
      if (error != null) violations.add('lib/$from:${i + 1}  $uri\n    -> $error');
    }
  }

  if (violations.isEmpty) {
    stdout.writeln('Aturan import terpenuhi.');
    return;
  }
  stderr.writeln('${violations.length} pelanggaran aturan import:\n');
  violations.forEach(stderr.writeln);
  exit(1);
}

/// Path target relatif terhadap lib/, atau null jika di luar aplikasi ini.
String? _resolve(String from, String uri) {
  if (uri.startsWith(_package)) return uri.substring(_package.length);
  if (uri.startsWith('package:') || uri.startsWith('dart:')) return null;
  final parts = from.split('/')..removeLast();
  for (final seg in uri.split('/')) {
    if (seg == '..') {
      parts.removeLast();
    } else if (seg != '.') {
      parts.add(seg);
    }
  }
  return parts.join('/');
}

String? _check(String from, String uri, String? target) {
  final fromLayer = _layer(from);
  final fromFeature = _feature(from);

  if (fromLayer == 'domain') {
    if (uri.startsWith('dart:')) return null;
    if (target == null) {
      final pkg = uri.startsWith('package:') ? uri.substring(8).split('/').first : '';
      if (_pureDartPackages.contains(pkg)) return null;
      return 'domain hanya boleh import dart:* (bukan $uri)';
    }
    if (_layer(target) != 'domain') return 'domain hanya boleh import domain';
  }

  if (target == null) return null;
  final toFeature = _feature(target);
  // Selama refactor bertahap, fitur yang belum berlapis (tanpa domain/,
  // data/, presentation/) dilewati untuk aturan 2.
  final bothLayered = fromLayer != null && _layer(target) != null;
  if (bothLayered &&
      fromFeature != null &&
      toFeature != null &&
      fromFeature != toFeature &&
      _layer(target) != 'domain') {
    return 'fitur $fromFeature hanya boleh import domain/ fitur $toFeature';
  }

  if (fromLayer == 'data' && _layer(target) == 'presentation') {
    return 'data tidak boleh import presentation';
  }
  return null;
}

/// 'domain' | 'data' | 'presentation' | null (file belum berlapis).
String? _layer(String path) {
  final parts = path.split('/');
  for (final layer in const ['domain', 'data', 'presentation']) {
    if (parts.contains(layer)) return layer;
  }
  return null;
}

String? _feature(String path) {
  final parts = path.split('/');
  return parts.length > 2 && parts[0] == 'features' ? parts[1] : null;
}

String _norm(String p) => p.replaceAll(r'\', '/');
