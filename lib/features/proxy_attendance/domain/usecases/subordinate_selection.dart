import '../proxy_attendance_entities.dart';

/// Aturan pemilihan bawahan di layar "Pilih Bawahan" & konfirmasi
/// (PROXY-01, 02).

/// Jenis absen yang relevan untuk filter daftar: "Belum pulang" → pulang,
/// selain itu → masuk.
ProxyEventType eventTypeForFilter(SubordinateFilter filter) =>
    filter == SubordinateFilter.notClockedOut ? ProxyEventType.clockOut : ProxyEventType.clockIn;

/// Bawahan yang masih bisa dipilih untuk [type] ("Pilih semua").
/// Yang sudah diabsen untuk jenis ini dilewati.
List<Subordinate> selectableSubordinates(List<Subordinate> items, ProxyEventType type) =>
    items.where((s) => !s.isDoneFor(type)).toList();

/// Jenis absen awal di layar konfirmasi: masuk bila ada bawahan terpilih
/// yang belum absen masuk, selain itu pulang.
ProxyEventType defaultEventType(List<Subordinate> chosen) =>
    chosen.any((s) => s.clockIn == null) ? ProxyEventType.clockIn : ProxyEventType.clockOut;
