import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/theme.dart';
import '../../../core/connectivity.dart';
import '../../../core/formatters.dart';
import '../../../core/platform/device_identity.dart';
import '../../../core/platform/device_integrity.dart';
import '../../../shared/widgets/widgets.dart';
import '../../attendance/attendance_queue.dart';
import '../../attendance/sync_service.dart';
import '../../../app/providers.dart';
import '../../locations/data/gps_service.dart';
import '../../locations/domain/location_entities.dart';
import '../../schedule/data/schedule_repository_impl.dart';
import '../../schedule/domain/schedule_entities.dart';
import '../../schedule/presentation/schedule_labels.dart';
import '../proxy_models.dart';
import 'proxy_map.dart';
import 'proxy_result_screen.dart';

/// Layar "Absenkan Bawahan / Konfirmasi (GPS Atasan)" (PRD 7.4).
///
/// Alur:
///  1. Periksa integritas HP atasan (SEC-05). Bermasalah → layar diblokir.
///  2. Ambil GPS atasan satu kali (PROXY-05). Lokasi palsu → diblokir.
///  3. Atasan memilih Absen Masuk / Pulang lalu menekan tombol.
///  4. Satu absen per bawahan disimpan ke antrean HP (kind 'proxy'),
///     lalu langsung dicoba kirim lewat SyncService.
///  5. Pindah ke layar hasil per bawahan.
class ProxyConfirmScreen extends ConsumerStatefulWidget {
  const ProxyConfirmScreen({super.key, required this.subordinates});

  final List<Subordinate> subordinates;

  @override
  ConsumerState<ProxyConfirmScreen> createState() => _ProxyConfirmScreenState();
}

class _ProxyConfirmScreenState extends ConsumerState<ProxyConfirmScreen> {
  late String _eventType;
  IntegrityResult _integrity = IntegrityResult.safe;
  GpsFix? _fix;
  String _gpsStatus = 'Mencari GPS terbaik…';
  String? _gpsError;
  ScheduleDay? _today;
  bool _online = true;
  bool _submitting = false;
  DateTime _now = DateTime.now();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    // Default: masuk bila ada bawahan yang belum absen masuk.
    _eventType = widget.subordinates.any((s) => s.clockIn == null) ? 'clock_in' : 'clock_out';
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
    _prepare();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _prepare() async {
    setState(() {
      _gpsError = null;
      _fix = null;
      _gpsStatus = 'Mencari GPS terbaik…';
    });

    // 1. Integritas HP atasan.
    _integrity = await DeviceIntegrity.instance.check();
    if (_integrity.isBlocked) return _block();

    // 2. GPS satu kali (titik terbaik dari beberapa sampel).
    try {
      final fix = await GpsService.bestFix(
        onProgress: (done, latest) {
          if (mounted) {
            setState(() => _gpsStatus =
                'Titik $done dari ${GpsService.samples} · akurasi ${latest.accuracyM.round()} m');
          }
        },
      );
      _integrity = _integrity.copyWith(mockedLocation: fix.isMocked);
      if (_integrity.isBlocked) return _block();
      _fix = fix;
    } on GpsException catch (e) {
      _gpsError = e.message;
    }

    // 3. Jendela absen hari ini & status koneksi.
    // Gagal (mis. belum ada cache jadwal) → null.
    _today = (await ref.read(scheduleRepositoryProvider).day(DateTime.now())).valueOrNull;
    _online = await checkOnline();
    if (mounted) setState(() {});
  }

  void _block() {
    if (mounted) context.pushReplacement('/clock-blocked', extra: _integrity);
  }

  Future<void> _submit() async {
    final fix = _fix;
    if (fix == null) return;
    setState(() => _submitting = true);

    final user = ref.read(currentUserProvider);
    final deviceId = await DeviceIdentity.deviceId();
    final online = await checkOnline();
    final now = DateTime.now();
    final typeLabel = _eventType == 'clock_in' ? 'Masuk' : 'Pulang';
    final ids = <String, Subordinate>{};

    // Satu absen per bawahan, masing-masing dengan UUID sendiri.
    // Tanpa mood & curhat (MOOD-07).
    for (final s in widget.subordinates) {
      final id = const Uuid().v4();
      ids[id] = s;
      await AttendanceQueue.add(QueuedEvent(
        id: id,
        userId: user.id,
        kind: 'proxy',
        eventType: _eventType,
        deviceTime: now,
        title: s.name,
        subtitle: '$typeLabel · oleh atasan',
        payload: {
          'id': id,
          'employee_id': s.id,
          'employee_name': s.name, // untuk tampilan di layar Absen Tertunda
          'event_type': _eventType,
          'device_time': now.toUtc().toIso8601String(),
          'latitude': fix.latitude,
          'longitude': fix.longitude,
          'accuracy_m': fix.accuracyM,
          'device_id': deviceId,
          'is_offline': !online,
          'integrity': _integrity.toJson(),
        },
      ));
    }

    final results = await SyncService.syncNow();

    final outcome = ProxyOutcome(
      eventType: _eventType,
      time: now,
      accuracyM: fix.accuracyM,
      items: [
        for (final entry in ids.entries)
          ProxyResultItem(
            subordinate: entry.value,
            status: switch (results[entry.key]) {
              null => ProxyItemStatus.waiting,
              final r when r.accepted => ProxyItemStatus.accepted,
              _ => ProxyItemStatus.rejected,
            },
            message: results[entry.key]?.message,
          ),
      ],
    );
    if (mounted) context.pushReplacement('/proxy/result', extra: outcome);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.map,
      body: Stack(
        children: [
          Positioned(top: 0, left: 0, right: 0, height: 400, child: ProxyMap(fix: _fix)),
          _topBar(),
          Positioned.fill(top: 360, child: _sheet()),
        ],
      ),
    );
  }

  Widget _topBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          children: [
            Row(
              children: [
                _circleButton(Icons.close, () => context.pop()),
                Expanded(
                  child: Text('Absenkan Bawahan', textAlign: TextAlign.center, style: AppText.appBarTitle),
                ),
                const SizedBox(width: 40),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.circle, size: 8, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text('${Fmt.timeWithSeconds(_now)} WIB · waktu saat ini', style: AppText.smallStrong),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    child: IconButton(icon: Icon(icon), onPressed: onTap),
  );

  Widget _sheet() {
    final count = widget.subordinates.length;
    final ready = _fix != null && !_submitting;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.borderStrong, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                _positionCard(),
                const SizedBox(height: 14),
                _typeToggle(),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _chip(Icons.group_outlined, '$count bawahan')),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _chip(Icons.verified_user_outlined,
                          _fix == null ? 'GPS …' : 'GPS ±${_fix!.accuracyM.round()} m'),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _chip(Icons.smartphone, 'HP aman')),
                  ],
                ),
                const SizedBox(height: 14),
                _details(),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                children: [
                  AppButton(
                    label: _fix == null
                        ? 'Mengambil lokasi…'
                        : 'Absenkan ${_eventType == 'clock_in' ? 'Masuk' : 'Pulang'} ($count)',
                    icon: Icons.how_to_reg_outlined,
                    loading: _submitting,
                    onPressed: ready ? _submit : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tidak ada cek area: lokasi yang disimpan adalah GPS Anda. '
                    'Waktu absen = saat ini, tidak bisa diisi mundur.',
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

  Widget _positionCard() {
    final fix = _fix;
    return AppCard(
      color: AppColors.surfaceMuted,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const IconTile(icon: Icons.location_on_outlined, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fix == null ? 'Mencari GPS terbaik…' : 'Posisi GPS Anda', style: AppText.cardTitle),
                const SizedBox(height: 2),
                Text(
                  _gpsError ??
                      (fix == null
                          ? _gpsStatus
                          : '${fix.latitude.toStringAsFixed(4)}, ${fix.longitude.toStringAsFixed(4)}'
                              ' · ±${fix.accuracyM.round()} m'),
                  style: AppText.custom(12, FontWeight.w400, _gpsError == null ? AppColors.textMuted : AppColors.red),
                ),
                if (_gpsError != null)
                  TextButton(onPressed: _prepare, child: const Text('Coba lagi')),
              ],
            ),
          ),
          const StatusPill('Tanpa cek area', tone: Tone.neutral),
        ],
      ),
    );
  }

  /// Pilihan Absen Masuk / Absen Pulang.
  Widget _typeToggle() {
    Widget option(String type, String label) {
      final active = _eventType == type;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _eventType = type),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppText.custom(14, FontWeight.w600, active ? AppColors.primary : AppColors.textMuted),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceSunken, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [option('clock_in', 'Absen Masuk'), option('clock_out', 'Absen Pulang')]),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Flexible(child: Text(text, style: AppText.custom(12, FontWeight.w600, AppColors.primaryDark))),
        ],
      ),
    );
  }

  Widget _details() {
    final user = ref.watch(currentUserProvider);
    final names = widget.subordinates.map((s) => s.shortName).join(', ');
    final isIn = _eventType == 'clock_in';
    final day = _today;

    // Jendela absen tetap berlaku untuk absen oleh atasan (PROXY-13).
    String window = 'Tidak ada jadwal hari ini';
    if (day != null && !day.isOff) {
      final open = day.at(isIn ? day.checkinOpen : day.checkoutOpen);
      final close = day.at(isIn ? day.checkinClose : day.checkoutClose);
      final inside = open != null && close != null && !_now.isBefore(open) && !_now.isAfter(close);
      window = '${isIn ? day.checkinWindow : day.checkoutWindow} · ${inside ? 'berlaku' : 'di luar jendela'}';
    }

    return AppCard(
      color: AppColors.surfaceMuted,
      child: Column(
        children: [
          InfoRow('Bawahan', names),
          InfoRow('Jendela absen ${isIn ? 'masuk' : 'pulang'}', window),
          InfoRow(
            'Dicatat sebagai',
            'Oleh atasan · ${shortPersonName(user.name)}',
            valueColor: AppColors.indigo,
          ),
          InfoRow(
            'Koneksi',
            _online ? 'Online · waktu server' : 'Offline · jam HP',
            valueColor: _online ? AppColors.primary : AppColors.orange,
          ),
        ],
      ),
    );
  }
}
