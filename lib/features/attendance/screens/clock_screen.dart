import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/env.dart';
import '../../../app/theme.dart';
import '../../../core/connectivity.dart';
import '../../../core/formatters.dart';
import '../../../core/platform/device_integrity.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../app/providers.dart';
import '../../field_duty/presentation/field_duty_controller.dart';
import '../../field_duty/presentation/widgets/field_duty_form.dart';
import '../../locations/data/gps_service.dart';
import '../../locations/domain/location_entities.dart';
import '../../locations/domain/usecases/check_area.dart';
import '../../locations/presentation/locations_providers.dart';
import '../../wellbeing/presentation/mood_note_controller.dart';
import '../../wellbeing/presentation/widgets/mood_note_section.dart';
import '../../../core/domain/result.dart';
import '../domain/attendance_entities.dart';
import '../domain/usecases/submit_clock.dart';
import '../presentation/attendance_providers.dart';
import '../widgets/clock_map.dart';

/// Tahap layar absen.
enum _Phase { checking, locating, ready, failed }

/// Layar absen masuk / pulang untuk diri sendiri (PRD 4.3, alur 7.3).
///
/// Alur:
///  1. Periksa integritas HP → bila bermasalah pindah ke layar "Diblokir".
///  2. Ambil beberapa titik GPS, pakai yang paling akurat.
///  3. Cek area terhadap lokasi kerja (pratinjau).
///  4. Karyawan mengisi mood/curhat (opsional) lalu menekan tombol absen.
///  5. Absen disimpan & dikirim oleh `submitClock` (clock_service.dart).
class ClockScreen extends ConsumerStatefulWidget {
  const ClockScreen({super.key, required this.eventType});

  /// 'clock_in' atau 'clock_out'.
  final String eventType;

  @override
  ConsumerState<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends ConsumerState<ClockScreen> {
  final _moodNote = MoodNoteController();
  final _fieldDuty = FieldDutyController();

  _Phase _phase = _Phase.checking;
  String? _error;
  IntegrityResult _integrity = IntegrityResult.safe;
  List<WorkLocation> _locations = [];
  GpsFix? _fix; // titik terbaik (final)
  GpsFix? _latest; // titik terakhir saat mencari
  int _samplesDone = 0;
  AreaCheck? _area;
  bool _isFieldDuty = false; // mode Dinas Luar (DL-01)
  bool _submitting = false;

  DateTime _now = DateTime.now();
  Timer? _clock;

  bool get _isClockIn => widget.eventType == 'clock_in';

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
    _start();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _moodNote.dispose();
    _fieldDuty.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ alur

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.checking;
      _error = null;
      _samplesDone = 0;
    });

    // 1. Integritas HP (SEC-01..05).
    _integrity = await DeviceIntegrity.instance.check();
    if (_integrity.isBlocked) return _block(_integrity);

    // 2. Lokasi kerja (dari cache bila offline) & titik GPS terbaik.
    setState(() => _phase = _Phase.locating);
    try {
      _locations = await ref.read(workLocationsProvider.future);
    } catch (_) {
      _locations = []; // tetap boleh absen; server yang memutuskan
    }
    final GpsFix fix;
    try {
      fix = await GpsService.bestFix(
        onProgress: (done, latest) {
          if (!mounted) return;
          setState(() {
            _samplesDone = done;
            _latest = latest;
          });
        },
      );
    } on GpsException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _Phase.failed;
          _error = e.message;
        });
      }
      return;
    }

    // Lokasi palsu (SEC-02).
    if (fix.isMocked && !Env.skipIntegrityCheck) {
      return _block(_integrity.copyWith(mockedLocation: true));
    }

    // 3. Cek area (pratinjau).
    if (!mounted) return;
    setState(() {
      _fix = fix;
      _area = checkArea(fix, _locations);
      _phase = _Phase.ready;
    });
  }

  void _block(IntegrityResult result) {
    if (mounted) context.pushReplacement('/clock-blocked', extra: result);
  }

  Future<void> _submit(ShiftInfo? shift) async {
    setState(() => _submitting = true);
    final result = await ref.read(submitClockProvider)(
      ClockRequest(
        userId: ref.read(currentUserProvider).id,
        type: _isClockIn ? ClockEventType.clockIn : ClockEventType.clockOut,
        fix: _fix!,
        area: _area!,
        integrity: _integrity.toJson(),
        online: ref.read(isOnlineProvider).isOnline,
        shift: shift,
        mood: _moodNote.mood,
        note: _moodNote.note,
        fieldDuty: _isFieldDuty ? _fieldDuty.value : null,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case Ok(value: final outcome):
        context.go('/clock-result', extra: outcome);
      case Err(:final failure):
        setState(() => _submitting = false);
        showMessage(context, 'Absen gagal disimpan: ${failure.message}', error: true);
    }
  }

  // -------------------------------------------------------------- tampilan

  @override
  Widget build(BuildContext context) {
    final online = ref.watch(isOnlineProvider).isOnline;
    final shift = ref.watch(clockShiftProvider).value;
    final user = ref.watch(currentUserProvider);
    final canFieldDuty = _isClockIn && user.capabilities.canSelfService;

    return Scaffold(
      backgroundColor: AppColors.map,
      body: Stack(
        children: [
          Positioned.fill(
            bottom: 300,
            child: ClockMap(
              fix: _fix ?? _latest,
              locations: _locations,
              nearest: _area?.nearest,
              showAreas: !_isFieldDuty,
            ),
          ),
          _topBar(online, shift),
          DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            builder: (context, scroll) => Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 16)],
              ),
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _locationCard(),
                  if (canFieldDuty) ...[const SizedBox(height: 16), _modeToggle()],
                  ..._banners(online),
                  const SizedBox(height: 12),
                  _chips(),
                  const SizedBox(height: 12),
                  _detailCard(online, shift),
                  if (_isFieldDuty) ...[
                    const SizedBox(height: 16),
                    FieldDutyForm(controller: _fieldDuty),
                  ],
                  const SizedBox(height: 18),
                  MoodNoteSection(controller: _moodNote, isClockIn: _isClockIn),
                  const SizedBox(height: 18),
                  _confirmButton(shift),
                  const SizedBox(height: 10),
                  Text(
                    'Lokasi di HP hanya pratinjau. Server yang memutuskan absen valid atau tidak.',
                    textAlign: TextAlign.center,
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tombol tutup, judul, dan jam berjalan di atas peta.
  Widget _topBar(bool online, ShiftInfo? shift) {
    final clockText = online
        ? '${Fmt.timeWithSeconds(_now)} WIB${shift == null ? '' : ' · Shift ${shift.name}'}'
        : '${Fmt.timeWithSeconds(_now)} · jam HP (offline)';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          children: [
            Row(
              children: [
                _roundButton(Icons.close, () => context.canPop() ? context.pop() : context.go('/home')),
                Expanded(
                  child: Text(
                    _isClockIn ? 'Absen Masuk' : 'Absen Pulang',
                    textAlign: TextAlign.center,
                    style: AppText.appBarTitle,
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 8, color: online ? AppColors.primary : AppColors.orange),
                  const SizedBox(width: 6),
                  Text(clockText, style: AppText.custom(12, FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 22)),
    ),
  );

  /// Kartu atas: status pencarian GPS / hasil cek area.
  Widget _locationCard() {
    String title;
    String subtitle;
    Widget pill;
    var iconColor = AppColors.primary;

    switch (_phase) {
      case _Phase.checking:
        title = 'Memeriksa HP…';
        subtitle = 'Pemeriksaan keamanan perangkat';
        pill = const StatusPill('Memproses', tone: Tone.neutral);
      case _Phase.locating:
        title = 'Mencari GPS terbaik…';
        subtitle = 'Titik $_samplesDone dari ${GpsService.samples}'
            '${_latest == null ? '' : ' · akurasi ${_latest!.accuracyM.round()} m'}';
        pill = const StatusPill('Memproses', tone: Tone.neutral);
      case _Phase.failed:
        title = 'Lokasi tidak didapat';
        subtitle = _error ?? '';
        pill = GestureDetector(onTap: _start, child: const StatusPill('Coba lagi', tone: Tone.red));
        iconColor = AppColors.red;
      case _Phase.ready:
        final acc = _fix!.accuracyM.round();
        final dist = _area!.distanceM.isFinite ? '${_area!.distanceM.round()} m · ' : '';
        if (_isFieldDuty) {
          title = 'Lokasi Saat Ini';
          subtitle = '${_fix!.latitude.toStringAsFixed(4)}, ${_fix!.longitude.toStringAsFixed(4)} · ±$acc m';
          pill = const StatusPill('Dinas Luar', tone: Tone.orange);
        } else if (_area!.inside) {
          title = _area!.nearest?.name ?? 'Lokasi kerja';
          subtitle = '${dist}akurasi GPS $acc m';
          pill = const StatusPill('Di dalam area');
        } else {
          title = '${_area!.nearest?.name ?? 'Lokasi kerja'} (terdekat)';
          subtitle = '${dist}akurasi GPS $acc m';
          pill = const StatusPill('Di luar area', tone: Tone.orange);
          iconColor = AppColors.orange;
        }
    }

    return AppCard(
      color: AppColors.surfaceMuted,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconTile(icon: Icons.location_on_outlined, color: iconColor, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.custom(15, FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.small, maxLines: 2),
              ],
            ),
          ),
          const SizedBox(width: 6),
          pill,
        ],
      ),
    );
  }

  /// Pilihan mode: Lokasi Kerja / Dinas Luar (DL-01, tahap 2).
  Widget _modeToggle() {
    Widget option(String label, IconData icon, bool fieldDuty) {
      final selected = _isFieldDuty == fieldDuty;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _isFieldDuty = fieldDuty),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? AppColors.primary : AppColors.borderStrong),
            ),
            child: Column(
              children: [
                Icon(icon, size: 20, color: selected ? Colors.white : AppColors.textMuted),
                const SizedBox(height: 4),
                Text(label, style: AppText.custom(12, FontWeight.w600, selected ? Colors.white : AppColors.text)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mode Absen', style: AppText.custom(14, FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            option('Lokasi Kerja', Icons.apartment, false),
            const SizedBox(width: 10),
            option('Dinas Luar', Icons.work_outline, true),
          ],
        ),
      ],
    );
  }

  /// Kotak penjelasan: luar area, offline, dinas luar.
  List<Widget> _banners(bool online) {
    final banners = <Widget>[
      if (_isFieldDuty)
        const InfoBanner(
          'Dinas luar tidak dicek terhadap lokasi kerja. Absen ditandai "dinas luar", '
          'perlu persetujuan atasan, dan ditinjau Admin SDM.',
          color: AppColors.indigo,
          background: AppColors.indigoSoft,
        ),
      if (!_isFieldDuty && _phase == _Phase.ready && !_area!.inside)
        const InfoBanner(
          'Anda di luar area lokasi kerja. Absen tetap bisa dikirim, tetapi ditandai '
          '"di luar area" dan ditinjau Admin SDM.',
          icon: Icons.warning_amber_rounded,
          color: AppColors.orange,
          background: AppColors.orangeSoft,
        ),
      if (!online)
        const InfoBanner(
          'Tidak ada sinyal. Absen disimpan di HP dengan tanda offline dan dikirim '
          'otomatis saat sinyal kembali.',
          icon: Icons.wifi_off,
        ),
    ];
    return [for (final b in banners) Padding(padding: const EdgeInsets.only(top: 12), child: b)];
  }

  /// Chip ringkas: area · akurasi GPS · keamanan HP.
  Widget _chips() {
    Widget chip(IconData icon, String text, Tone tone) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(10)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: tone.foreground),
            const SizedBox(width: 5),
            Flexible(
              child: Text(text, overflow: TextOverflow.ellipsis,
                  style: AppText.custom(11, FontWeight.w600, tone.foreground)),
            ),
          ],
        ),
      ),
    );

    final ready = _phase == _Phase.ready;
    final gps = _fix ?? _latest;
    final (areaText, areaTone) = _isFieldDuty
        ? ('Tanpa cek area', Tone.green)
        : !ready
            ? ('Cek area…', Tone.neutral)
            : _area!.inside
                ? ('Dalam area', Tone.green)
                : ('Luar area', Tone.orange);

    return Row(
      children: [
        chip(Icons.location_on_outlined, areaText, areaTone),
        const SizedBox(width: 8),
        chip(Icons.shield_outlined, gps == null ? 'GPS…' : 'GPS ±${gps.accuracyM.round()} m',
            ready ? Tone.green : Tone.neutral),
        const SizedBox(width: 8),
        chip(Icons.smartphone, _phase == _Phase.checking ? 'Cek HP…' : 'HP aman',
            _phase == _Phase.checking ? Tone.neutral : Tone.green),
      ],
    );
  }

  /// Rincian shift, jendela absen, dan sumber waktu (ATT-09).
  Widget _detailCard(bool online, ShiftInfo? shift) {
    return AppCard(
      color: AppColors.surfaceMuted,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        children: [
          InfoRow('Shift hari ini', shift?.label ?? 'Tidak ada jadwal'),
          InfoRow(
            _isClockIn ? 'Jendela absen masuk' : 'Jendela absen pulang',
            shift?.window(_isClockIn) ?? '-',
          ),
          InfoRow(
            'Koneksi',
            online ? 'Online · pakai waktu server' : 'Offline · pakai jam HP',
            valueColor: online ? AppColors.primary : AppColors.orange,
          ),
        ],
      ),
    );
  }

  Widget _confirmButton(ShiftInfo? shift) {
    return ListenableBuilder(
      listenable: _fieldDuty,
      builder: (context, _) {
        final kind = _isClockIn ? 'Masuk' : 'Pulang';
        final ready = _phase == _Phase.ready;
        final String label;
        if (!ready) {
          label = _phase == _Phase.failed ? 'Lokasi belum didapat' : 'Mengambil lokasi…';
        } else if (_isFieldDuty) {
          label = 'Absen Masuk Dinas Luar';
        } else if (!_area!.inside) {
          label = 'Tetap Absen $kind';
        } else {
          label = 'Absen $kind Sekarang';
        }
        final formOk = !_isFieldDuty || _fieldDuty.isComplete;
        return AppButton(
          label: label,
          icon: _isClockIn ? Icons.login : Icons.logout,
          loading: _submitting,
          onPressed: ready && formOk ? () => _submit(shift) : null,
        );
      },
    );
  }
}
