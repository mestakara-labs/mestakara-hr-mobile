/// Aturan menu Layanan di beranda (HOME-07).
///
/// Ikon, warna, teks, dan tujuan tiap pintasan ada di
/// presentation/home_labels.dart.
library;

import '../../../auth/domain/auth_entities.dart';

/// Pintasan yang bisa muncul di menu Layanan.
enum HomeService {
  proxy,
  history,
  schedule,
  recorded,
  pending,
  leave,
  overtime,
  payslips,
  approvals,
  profile,
}

/// Maksimal ikon di menu Layanan (2 baris × 4 kolom).
const maxHomeServices = 8;

/// Daftar pintasan menu Layanan sesuai kemampuan (HOME-07).
List<HomeService> homeServices(Capabilities c) {
  final items = <HomeService>[
    if (c.canClockForSubordinates) HomeService.proxy,
    if (c.canClockSelf) ...const [HomeService.history, HomeService.schedule],
    if (!c.canClockSelf) HomeService.recorded,
    HomeService.pending,
    // Tahap 2
    if (c.canSelfService) HomeService.leave,
    // Lembur: dilihat pemilik layanan mandiri (lembur yang diajukan
    // untuknya) dan diajukan Mandor / BRM-5 ke atas.
    if (c.canSelfService || c.canSubmitOvertime) HomeService.overtime,
    if (c.canSelfService) HomeService.payslips,
    if (c.canApprove) HomeService.approvals,
  ];
  // "Profil & Akun" hanya bila masih ada tempat (maks 8 ikon, 2 baris).
  if (items.length < maxHomeServices) items.add(HomeService.profile);
  return items;
}
