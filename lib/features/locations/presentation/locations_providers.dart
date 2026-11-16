import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/locations_repository_impl.dart';
import '../domain/location_entities.dart';

/// Lokasi kerja karyawan. Sengaja tidak autoDispose: dipakai berulang di
/// layar absen dan jarang berubah selama aplikasi terbuka.
///
/// `retry` dimatikan: bawaan Riverpod 3 mengulang provider yang gagal dengan
/// jeda bertingkat, dan `.future` baru selesai setelah semua percobaan habis
/// (±38 detik). Layar absen tidak boleh menunggu selama itu; tanpa lokasi
/// kerja absen tetap boleh (server yang memutuskan area). Pemakai yang
/// mendapati error cukup `ref.invalidate` untuk mencoba lagi.
final workLocationsProvider = FutureProvider<List<WorkLocation>>(
  (ref) async =>
      (await ref.watch(locationsRepositoryProvider).workLocations()).valueOrThrow,
  retry: (_, _) => null,
);
