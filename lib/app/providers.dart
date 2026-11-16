import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/notifications/data/local_notifications.dart';
import '../features/notifications/domain/reminder_scheduler.dart';

// Sesi login (sessionProvider, currentUserProvider, …) adalah state seluruh
// aplikasi milik fitur auth. Diteruskan dari sini agar fitur lain tidak
// import `presentation/` auth secara langsung.
export '../features/auth/presentation/auth_providers.dart'
    show
        SessionController,
        SessionState,
        SessionStatus,
        StartupStep,
        currentUserProvider,
        sessionProvider;

/// Provider lintas fitur (composition root).
///
/// Kenapa di sini, bukan di fitur pemiliknya: provider butuh Riverpod
/// sehingga tidak boleh di `domain/`, sedangkan fitur lain hanya boleh
/// import `domain/` fitur pemilik (tool/check_imports.dart). File di lib/app/
/// boleh merangkai implementasi `data/` mana pun, jadi fitur pemakai cukup
/// mengenal kontrak domain-nya.

/// Penjadwal pengingat absen (NOTIF-01), dipakai jadwal shift & beranda.
/// Di tes, ganti dengan `reminderSchedulerProvider.overrideWithValue(...)`.
final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => const LocalReminderScheduler(),
);
