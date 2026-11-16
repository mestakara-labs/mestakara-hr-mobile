import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/notifications_repository_impl.dart';
import '../domain/notifications_entities.dart';

/// Daftar notifikasi dari server. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).
///
/// "Tandai semua dibaca" belum punya endpoint, jadi tidak ada kelas aksi;
/// statusnya disimpan di state layar (lihat NotificationsScreen).
final notificationsProvider = FutureProvider<List<AppNotification>>(
  (ref) async => (await ref.watch(notificationsRepositoryProvider).list()).valueOrThrow,
);
