import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/connectivity.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/field_duty_form.dart';
import '../../../../shared/widgets/mood_note_section.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/attendance_entities.dart';
import '../../domain/usecases/clock_rules.dart';
import '../attendance_labels.dart';
import '../attendance_providers.dart';
import '../clock_controller.dart';
import '../widgets/clock_map.dart';

/// Layar absen masuk / pulang untuk diri sendiri (PRD 4.3, alur 7.3).
///
/// Alur ada di [ClockController]:
///  1. Periksa integritas HP → bila bermasalah pindah ke layar "Diblokir".
///  2. Ambil beberapa titik GPS, pakai yang paling akurat.
///  3. Cek area terhadap lokasi kerja (pratinjau).
///  4. Karyawan mengisi mood/curhat (opsional) lalu menekan tombol absen.
///  5. Absen disimpan & dikirim oleh use case SubmitClock.
///
/// Layar ini hanya menampilkan state dan berpindah halaman.
class ClockScreen extends ConsumerStatefulWidget {
  const ClockScreen({super.key, required this.type});

  /// Absen masuk atau pulang.
  final ClockEventType type;

  @override
  ConsumerState<ClockScreen> createState() => _ClockScreenState();
}

class _ClockScreenState extends ConsumerState<ClockScreen> {
  DateTime _now = DateTime.now();
  Timer? _clock;

  bool get _isClockIn => widget.type.isClockIn;

  ClockController get _controller => ref.read(clockControllerProvider(widget.type).notifier);

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
    // Setelah frame pertama: state provider tidak boleh diubah saat widget
    // sedang dibangun.
    Future.microtask(_start);
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------------ alur

  Future<void> _start() async {
    if (!mounted) return;
    final blocked = await _controller.start();
    if (blocked != null && mounted) context.pushReplacement('/clock-blocked', extra: blocked);
  }

  Future<void> _submit(ShiftInfo? shift) async {
    final result = await _controller.submit(
      online: ref.read(isOnlineProvider).isOnline,
      shift: shift,
    );
    if (!mounted) return;
    switch (result) {
      case Ok(value: final outcome):
        // Ganti layar absen dengan hasilnya (Back → beranda, bukan keluar
        // aplikasi dan bukan kembali ke form absen).
        context.pushReplacement('/clock-result', extra: outcome);
      case Err(:final failure):
        showMessage(context, 'Absen gagal disimpan: ${failure.message}', error: true);
    }
  }

  // -------------------------------------------------------------- tampilan

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(clockControllerProvider(widget.type));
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
              fix: s.fix ?? s.latest,
              locations: s.locations,
              nearest: s.area?.nearest,
              showAreas: !s.isFieldDuty,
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
                  _locationCard(s),
                  if (canFieldDuty) ...[const SizedBox(height: 16), _modeToggle(s)],
                  ..._banners(s, online),
                  const SizedBox(height: 12),
                  _chips(s),
                  const SizedBox(height: 12),
                  _detailCard(online, shift),
                  if (s.isFieldDuty) ...[
                    const SizedBox(height: 16),
                    FieldDutyForm(value: s.fieldDuty, onChanged: _controller.setFieldDutyInfo),
                  ],
                  const SizedBox(height: 18),
                  MoodNoteSection(
                    mood: s.mood,
                    note: s.note,
                    isClockIn: _isClockIn,
                    onMoodTap: _controller.selectMood,
                    onTextChanged: _controller.setNoteText,
                    onTagTap: _controller.toggleTag,
                    onAnonymousChanged: _controller.setAnonymous,
                  ),
                  const SizedBox(height: 18),
                  _confirmButton(s, shift),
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
  Widget _locationCard(ClockState s) {
    String title;
    String subtitle;
    Widget pill;
    var iconColor = AppColors.primary;

    switch (s.phase) {
      case ClockPhase.checking:
        title = 'Memeriksa HP…';
        subtitle = 'Pemeriksaan keamanan perangkat';
        pill = const StatusPill('Memproses', tone: Tone.neutral);
      case ClockPhase.locating:
        title = 'Mencari GPS terbaik…';
        subtitle = 'Titik ${s.samplesDone} dari $gpsSamples'
            '${s.latest == null ? '' : ' · akurasi ${s.latest!.accuracyM.round()} m'}';
        pill = const StatusPill('Memproses', tone: Tone.neutral);
      case ClockPhase.failed:
        title = 'Lokasi tidak didapat';
        subtitle = s.error ?? '';
        pill = GestureDetector(onTap: _start, child: const StatusPill('Coba lagi', tone: Tone.red));
        iconColor = AppColors.red;
      case ClockPhase.ready:
        final fix = s.fix!;
        final area = s.area!;
        final acc = fix.accuracyM.round();
        final dist = area.distanceM.isFinite ? '${area.distanceM.round()} m · ' : '';
        if (s.isFieldDuty) {
          title = 'Lokasi Saat Ini';
          subtitle = '${fix.latitude.toStringAsFixed(4)}, ${fix.longitude.toStringAsFixed(4)} · ±$acc m';
          pill = const StatusPill('Dinas Luar', tone: Tone.orange);
        } else if (area.inside) {
          title = area.nearest?.name ?? 'Lokasi kerja';
          subtitle = '${dist}akurasi GPS $acc m';
          pill = const StatusPill('Di dalam area');
        } else {
          title = '${area.nearest?.name ?? 'Lokasi kerja'} (terdekat)';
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
  Widget _modeToggle(ClockState s) {
    Widget option(String label, IconData icon, bool fieldDuty) {
      final selected = s.isFieldDuty == fieldDuty;
      return Expanded(
        child: GestureDetector(
          onTap: () => _controller.setFieldDuty(fieldDuty),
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
  List<Widget> _banners(ClockState s, bool online) {
    final banners = <Widget>[
      if (s.isFieldDuty)
        const InfoBanner(
          'Dinas luar tidak dicek terhadap lokasi kerja. Absen ditandai "dinas luar", '
          'perlu persetujuan atasan, dan ditinjau Superadmin.',
          color: AppColors.indigo,
          background: AppColors.indigoSoft,
        ),
      if (!s.isFieldDuty && s.phase == ClockPhase.ready && !s.area!.inside)
        const InfoBanner(
          'Anda di luar area lokasi kerja. Absen tetap bisa dikirim, tetapi ditandai '
          '"di luar area" dan ditinjau Superadmin.',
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
  Widget _chips(ClockState s) {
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

    final ready = s.phase == ClockPhase.ready;
    final gps = s.fix ?? s.latest;
    final (areaText, areaTone) = s.isFieldDuty
        ? ('Tanpa cek area', Tone.green)
        : !ready
            ? ('Cek area…', Tone.neutral)
            : s.area!.inside
                ? ('Dalam area', Tone.green)
                : ('Luar area', Tone.orange);

    return Row(
      children: [
        chip(Icons.location_on_outlined, areaText, areaTone),
        const SizedBox(width: 8),
        chip(Icons.shield_outlined, gps == null ? 'GPS…' : 'GPS ±${gps.accuracyM.round()} m',
            ready ? Tone.green : Tone.neutral),
        const SizedBox(width: 8),
        chip(Icons.smartphone, s.phase == ClockPhase.checking ? 'Cek HP…' : 'HP aman',
            s.phase == ClockPhase.checking ? Tone.neutral : Tone.green),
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
          if (_isClockIn && shift?.onTimeLabel != null)
            InfoRow('Tepat waktu sampai', '${shift!.onTimeLabel}'),
          InfoRow(
            'Koneksi',
            online ? 'Online · pakai waktu server' : 'Offline · pakai jam HP',
            valueColor: online ? AppColors.primary : AppColors.orange,
          ),
        ],
      ),
    );
  }

  /// Tombol absen: teks & aktif/tidaknya mengikuti aturan di clock_rules.dart.
  Widget _confirmButton(ClockState s, ShiftInfo? shift) {
    return AppButton(
      label: s.action.label(isClockIn: _isClockIn),
      icon: _isClockIn ? Icons.login : Icons.logout,
      loading: s.submitting,
      onPressed: s.canSubmit ? () => _submit(shift) : null,
    );
  }
}
