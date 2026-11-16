import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/env.dart';
import '../../../app/providers.dart';
import '../../../core/domain/result.dart';
import '../../../core/platform/device_integrity.dart';
import '../../field_duty/domain/field_duty_entities.dart';
import '../../locations/domain/location_entities.dart';
import '../../locations/domain/usecases/check_area.dart';
import '../../wellbeing/domain/wellbeing_entities.dart';
import '../domain/attendance_entities.dart';
import '../domain/usecases/clock_rules.dart';
import '../domain/usecases/submit_clock.dart';
import 'attendance_providers.dart';

/// Pemeriksaan integritas dimatikan (hanya untuk pengembangan)?
/// Di tes, ganti dengan `skipIntegrityCheckProvider.overrideWithValue(...)`.
final skipIntegrityCheckProvider = Provider<bool>((ref) => Env.skipIntegrityCheck);

/// State layar absen masuk / pulang. Satu per jenis absen; dibuang saat
/// layar ditutup, sehingga setiap kali dibuka mulai dari awal.
final clockControllerProvider = NotifierProvider.autoDispose
    .family<ClockController, ClockState, ClockEventType>(ClockController.new);

const _unset = Object();

/// Isi layar absen.
class ClockState {
  const ClockState({
    this.phase = ClockPhase.checking,
    this.error,
    this.integrity = IntegrityResult.safe,
    this.locations = const [],
    this.fix,
    this.latest,
    this.samplesDone = 0,
    this.area,
    this.isFieldDuty = false,
    this.submitting = false,
    this.mood,
    this.note = const MoodNote(),
    this.fieldDuty = const FieldDutyInfo(),
  });

  final ClockPhase phase;

  /// Pesan GPS gagal (tahap [ClockPhase.failed]).
  final String? error;

  /// Hasil pemeriksaan HP; ikut terkirim bersama absen (SEC-06).
  final IntegrityResult integrity;

  /// Lokasi kerja (dari cache bila offline); kosong bila gagal dimuat.
  final List<WorkLocation> locations;

  /// Titik GPS terbaik (final).
  final GpsFix? fix;

  /// Titik terakhir saat mencari.
  final GpsFix? latest;

  /// Jumlah titik GPS yang sudah diambil ("Titik 3 dari 5").
  final int samplesDone;

  /// Hasil cek area (pratinjau). Ada bila tahap [ClockPhase.ready].
  final AreaCheck? area;

  /// Mode Dinas Luar (DL-01).
  final bool isFieldDuty;

  /// Sedang menyimpan & mengirim absen.
  final bool submitting;

  /// Mood (MOOD-01), opsional.
  final Mood? mood;

  /// Curhat (MOOD-02), opsional. Isinya pribadi: jangan dicatat ke log.
  final MoodNote note;

  /// Keterangan dinas luar (DL-03); dipakai hanya bila [isFieldDuty].
  final FieldDutyInfo fieldDuty;

  /// Keadaan tombol absen (lihat [clockAction]).
  ClockAction get action =>
      clockAction(phase: phase, isFieldDuty: isFieldDuty, insideArea: area?.inside ?? false);

  /// Tombol absen boleh ditekan (lihat [canSubmitClock]).
  bool get canSubmit =>
      canSubmitClock(phase: phase, isFieldDuty: isFieldDuty, fieldDutyComplete: fieldDuty.isComplete);

  ClockState copyWith({
    ClockPhase? phase,
    Object? error = _unset,
    IntegrityResult? integrity,
    List<WorkLocation>? locations,
    GpsFix? fix,
    GpsFix? latest,
    int? samplesDone,
    AreaCheck? area,
    bool? isFieldDuty,
    bool? submitting,
    Object? mood = _unset,
    MoodNote? note,
    FieldDutyInfo? fieldDuty,
  }) => ClockState(
    phase: phase ?? this.phase,
    error: identical(error, _unset) ? this.error : error as String?,
    integrity: integrity ?? this.integrity,
    locations: locations ?? this.locations,
    fix: fix ?? this.fix,
    latest: latest ?? this.latest,
    samplesDone: samplesDone ?? this.samplesDone,
    area: area ?? this.area,
    isFieldDuty: isFieldDuty ?? this.isFieldDuty,
    submitting: submitting ?? this.submitting,
    mood: identical(mood, _unset) ? this.mood : mood as Mood?,
    note: note ?? this.note,
    fieldDuty: fieldDuty ?? this.fieldDuty,
  );
}

/// Alur layar absen sendiri (PRD 4.3, alur 7.3):
///  1. Periksa integritas HP → bila bermasalah, layar pindah ke "Diblokir".
///  2. Ambil beberapa titik GPS, pakai yang paling akurat.
///  3. Cek area terhadap lokasi kerja (pratinjau).
///  4. Karyawan mengisi mood/curhat (opsional) lalu menekan tombol absen.
///  5. Absen disimpan & dikirim oleh [SubmitClock].
///
/// Navigasi tetap di layar: [start] mengembalikan hasil integritas yang
/// memblokir, [submit] mengembalikan hasil absen.
class ClockController extends Notifier<ClockState> {
  ClockController(this.type);

  final ClockEventType type;

  @override
  ClockState build() => const ClockState();

  /// Periksa HP, ambil GPS, cek area. Dipanggil saat layar dibuka dan saat
  /// "Coba lagi" ditekan.
  ///
  /// Mengembalikan [IntegrityResult] bila absen harus diblokir (SEC-01..05):
  /// layar lalu pindah ke /clock-blocked. null = tidak diblokir.
  Future<IntegrityResult?> start() async {
    state = state.copyWith(phase: ClockPhase.checking, error: null, samplesDone: 0);

    // 1. Integritas HP (SEC-01..05).
    final integrity = await ref.read(deviceIntegrityProvider).check();
    if (!ref.mounted) return null;
    state = state.copyWith(integrity: integrity);
    if (integrity.isBlocked) return integrity;

    // 2. Lokasi kerja (dari cache bila offline) & titik GPS terbaik.
    state = state.copyWith(phase: ClockPhase.locating);
    List<WorkLocation> locations;
    // Hasil gagal sebelumnya tersimpan di provider (tidak autoDispose):
    // muat ulang agar lokasi kerja diambil lagi saat sinyal sudah kembali.
    if (ref.read(workLocationsProvider).hasError) {
      ref.invalidate(workLocationsProvider);
    }
    try {
      locations = await ref.read(workLocationsProvider.future);
    } catch (_) {
      locations = []; // tetap boleh absen; server yang memutuskan
    }
    if (!ref.mounted) return null;
    state = state.copyWith(locations: locations);

    final GpsFix fix;
    try {
      fix = await ref.read(gpsBestFixProvider)(
        onProgress: (done, latest) {
          if (!ref.mounted) return;
          state = state.copyWith(samplesDone: done, latest: latest);
        },
      );
    } on GpsException catch (e) {
      if (ref.mounted) state = state.copyWith(phase: ClockPhase.failed, error: e.message);
      return null;
    }
    if (!ref.mounted) return null;

    // Lokasi palsu (SEC-02).
    final skip = ref.read(skipIntegrityCheckProvider);
    if (blocksMockedLocation(isMocked: fix.isMocked, skipIntegrityCheck: skip)) {
      return state.integrity.copyWith(mockedLocation: true);
    }

    // 3. Cek area (pratinjau).
    state = state.copyWith(
      fix: fix,
      area: checkArea(fix, state.locations),
      phase: ClockPhase.ready,
    );
    return null;
  }

  /// Pilih mode Lokasi Kerja / Dinas Luar (DL-01).
  void setFieldDuty(bool value) => state = state.copyWith(isFieldDuty: value);

  /// Pilih mood; menekan mood yang sama lagi = batal pilih (MOOD-03).
  void selectMood(Mood value) =>
      state = state.copyWith(mood: state.mood == value ? null : value);

  void setNoteText(String value) => state = state.copyWith(
    note: MoodNote(text: value, tags: state.note.tags, anonymous: state.note.anonymous),
  );

  /// Pilih / batal pilih pilihan cepat curhat.
  void toggleTag(String tag) {
    final tags = Set.of(state.note.tags);
    tags.contains(tag) ? tags.remove(tag) : tags.add(tag);
    state = state.copyWith(
      note: MoodNote(text: state.note.text, tags: tags, anonymous: state.note.anonymous),
    );
  }

  void setAnonymous(bool value) => state = state.copyWith(
    note: MoodNote(text: state.note.text, tags: state.note.tags, anonymous: value),
  );

  void setFieldDutyInfo(FieldDutyInfo value) => state = state.copyWith(fieldDuty: value);

  /// Simpan & kirim absen (lihat [SubmitClock]).
  ///
  /// [online] dan [shift] dibaca layar saat tombol ditekan. Berhasil →
  /// layar pindah ke hasil (tetap "mengirim" agar tombol tidak bisa ditekan
  /// lagi). Gagal disimpan → tombol aktif kembali.
  Future<Result<ClockOutcome>> submit({required bool online, ShiftInfo? shift}) async {
    state = state.copyWith(submitting: true);
    final s = state;
    final result = await ref.read(submitClockProvider)(
      ClockRequest(
        userId: ref.read(currentUserProvider).id,
        type: type,
        fix: s.fix!,
        area: s.area!,
        integrity: s.integrity.toJson(),
        online: online,
        shift: shift,
        mood: s.mood,
        note: s.note,
        fieldDuty: s.isFieldDuty ? s.fieldDuty : null,
      ),
    );
    if (result is Err && ref.mounted) state = state.copyWith(submitting: false);
    return result;
  }
}
