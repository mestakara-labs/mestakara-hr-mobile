import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/platform/device_integrity.dart';
import '../features/admin/domain/admin_entities.dart';
import '../features/admin/presentation/screens/admin_attendance_screen.dart';
import '../features/admin/presentation/screens/admin_clock_screen.dart';
import '../features/admin/presentation/screens/admin_employee_attendance_screen.dart';
import '../features/admin/presentation/screens/admin_leave_approval_screen.dart';
import '../features/admin/presentation/screens/admin_overtime_approval_screen.dart';
import '../features/admin/presentation/screens/admin_overtime_detail_screen.dart';
import '../features/admin/presentation/screens/admin_recap_screens.dart';
import '../features/approval/presentation/screens/approval_detail_screen.dart';
import '../features/approval/presentation/screens/approvals_screen.dart';
import '../features/approval/presentation/screens/reject_approval_screen.dart';
import '../features/attendance/domain/attendance_entities.dart';
import '../features/attendance/presentation/screens/blocked_screen.dart';
import '../features/attendance/presentation/screens/clock_result_screen.dart';
import '../features/attendance/presentation/screens/clock_screen.dart';
import '../features/attendance/presentation/screens/history_detail_screen.dart';
import '../features/attendance/presentation/screens/history_screen.dart';
import '../features/attendance/presentation/screens/pending_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/leave/presentation/screens/leave_screen.dart';
import '../features/leave/presentation/screens/permit_request_screen.dart';
import '../features/notifications/presentation/screens/notifications_screen.dart';
import '../features/organization/presentation/screens/assignment_history_screen.dart';
import '../features/organization/presentation/screens/org_chart_screen.dart';
import '../features/organization/presentation/screens/work_group_screen.dart';
import '../features/overtime/presentation/screens/overtime_batch_screen.dart';
import '../features/overtime/presentation/screens/overtime_request_screen.dart';
import '../features/overtime/presentation/screens/overtime_screen.dart';
import '../features/payroll/presentation/screens/payslip_detail_screen.dart';
import '../features/payroll/presentation/screens/payslips_screen.dart';
import '../features/profile/presentation/screens/change_password_screen.dart';
import '../features/profile/presentation/screens/personal_data_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/proxy_attendance/domain/proxy_attendance_entities.dart';
import '../features/proxy_attendance/presentation/screens/proxy_confirm_screen.dart';
import '../features/proxy_attendance/presentation/screens/proxy_result_screen.dart';
import '../features/proxy_attendance/presentation/screens/recorded_events_screen.dart';
import '../features/proxy_attendance/presentation/screens/select_subordinates_screen.dart';
import '../features/schedule/presentation/screens/schedule_screen.dart';
import 'main_shell.dart';

/// DAFTAR SEMUA HALAMAN APLIKASI.
///
/// Pindah halaman dari mana saja:
///   context.go('/home')          → ganti halaman (tab)
///   context.push('/pending')     → buka halaman baru di atas (bisa kembali)
///
/// Menambah halaman baru: buat widget layar, lalu tambah satu GoRoute di bawah.
final routerProvider = Provider<GoRouter>((ref) {
  // Router dibuat ulang hanya sekali; perubahan sesi memicu redirect.
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,

    // Arahkan ke login bila belum masuk, dan ke beranda bila sudah.
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final status = session.status;
      final atLogin = state.matchedLocation == '/login';
      final atSplash = state.matchedLocation == '/splash';
      if (status == SessionStatus.checking) return atSplash ? null : '/splash';
      if (status == SessionStatus.loggedOut) return atLogin ? null : '/login';
      if (atLogin || atSplash) return '/home';
      // Peran admin dicabut saat aplikasi terbuka → tutup layar panel admin.
      if (state.matchedLocation.startsWith('/admin/') && session.user?.admin == null) {
        return '/home';
      }
      return null;
    },

    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),

      // ---------------- Tab dengan menu bawah (lihat main_shell.dart)
      ShellRoute(
        builder: (context, state, child) =>
            MainShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
          GoRoute(path: '/schedule', builder: (_, _) => const ScheduleScreen()),
          GoRoute(path: '/payslips', builder: (_, _) => const PayslipsScreen()),
          GoRoute(path: '/recorded', builder: (_, _) => const RecordedEventsScreen()),
          GoRoute(
            path: '/subordinates',
            builder: (_, _) => const SelectSubordinatesScreen(asTab: true),
          ),
          GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        ],
      ),

      // ---------------- Absen sendiri (PRD 4.3, 4.7, 4.8)
      GoRoute(
        path: '/clock/:type', // type: in | out
        builder: (_, s) => ClockScreen(
          type: s.pathParameters['type'] == 'out' ? ClockEventType.clockOut : ClockEventType.clockIn,
        ),
      ),
      GoRoute(
        path: '/clock-result',
        builder: (_, s) => ClockResultScreen(outcome: s.extra as ClockOutcome),
      ),
      GoRoute(
        path: '/clock-blocked',
        builder: (_, s) => BlockedScreen(integrity: s.extra as IntegrityResult),
      ),
      GoRoute(path: '/pending', builder: (_, _) => const PendingScreen()),
      GoRoute(
        path: '/history/:date',
        builder: (_, s) => HistoryDetailScreen(date: s.pathParameters['date']!),
      ),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),

      // ---------------- Absenkan bawahan (PRD 4.4)
      GoRoute(path: '/proxy', builder: (_, _) => const SelectSubordinatesScreen()),
      GoRoute(
        path: '/proxy/confirm',
        builder: (_, s) => ProxyConfirmScreen(subordinates: s.extra as List<Subordinate>),
      ),
      GoRoute(
        path: '/proxy/result',
        builder: (_, s) => ProxyResultScreen(outcome: s.extra as ProxyOutcome),
      ),
      GoRoute(path: '/proxy/recorded', builder: (_, _) => const RecordedEventsScreen(showBack: true)),

      // ---------------- Profil (AUTH-12, AUTH-13, ORG-03)
      GoRoute(path: '/profile/password', builder: (_, _) => const ChangePasswordScreen()),
      GoRoute(path: '/profile/personal', builder: (_, _) => const PersonalDataScreen()),
      GoRoute(path: '/profile/work-group', builder: (_, _) => const WorkGroupScreen()),
      GoRoute(path: '/profile/assignments', builder: (_, _) => const AssignmentHistoryScreen()),
      GoRoute(path: '/profile/organization', builder: (_, _) => const OrgChartScreen()),

      // ---------------- Tahap 2: layanan mandiri
      GoRoute(
        path: '/payslips/:period', // period: 2026-10
        builder: (_, s) => PayslipDetailScreen(period: s.pathParameters['period']!),
      ),
      GoRoute(path: '/overtime', builder: (_, _) => const OvertimeScreen()),
      GoRoute(path: '/overtime/new', builder: (_, _) => const OvertimeRequestScreen()),
      // Panel Admin Sub Unit & Superadmin (hak akses dicek server per ability).
      GoRoute(path: '/admin/attendance', builder: (_, _) => const AdminAttendanceScreen()),
      GoRoute(
        path: '/admin/employees/:id',
        builder: (_, state) => AdminEmployeeAttendanceScreen(
          employeeId: state.pathParameters['id']!,
          employee: state.extra as AdminEmployee?,
        ),
      ),
      GoRoute(path: '/admin/clock', builder: (_, _) => const AdminClockScreen()),
      GoRoute(
        path: '/admin/clock/confirm',
        builder: (_, state) => AdminClockConfirmScreen(draft: state.extra! as AdminClockDraft),
      ),
      GoRoute(path: '/admin/recap/attendance', builder: (_, _) => const AdminAttendanceRecapScreen()),
      GoRoute(path: '/admin/recap/overtime', builder: (_, _) => const AdminOvertimeRecapScreen()),
      GoRoute(path: '/admin/recap/payroll', builder: (_, _) => const AdminPayrollRecapScreen()),
      GoRoute(path: '/admin/approval/leave', builder: (_, _) => const AdminLeaveApprovalScreen()),
      GoRoute(path: '/admin/approval/overtime', builder: (_, _) => const AdminOvertimeApprovalScreen()),
      GoRoute(
        path: '/admin/approval/overtime/:id',
        builder: (_, state) => AdminOvertimeDetailScreen(
          id: state.pathParameters['id']!,
          adjust: state.uri.queryParameters['adjust'] == '1',
        ),
      ),
      GoRoute(
        path: '/overtime/batch/:id',
        builder: (_, state) => OvertimeBatchScreen(batchId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/leave', builder: (_, _) => const LeaveScreen()),
      GoRoute(path: '/leave/permit', builder: (_, _) => const PermitRequestScreen()),

      // ---------------- Tahap 2: persetujuan atasan
      GoRoute(path: '/approvals', builder: (_, _) => const ApprovalsScreen()),
      GoRoute(
        path: '/approvals/:id',
        builder: (_, s) => ApprovalDetailScreen(id: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/approvals/:id/reject',
        builder: (_, s) => RejectApprovalScreen(id: s.pathParameters['id']!),
      ),
    ],
  );
});
