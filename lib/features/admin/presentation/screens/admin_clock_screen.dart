import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../locations/domain/location_entities.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/admin_entities.dart';
import '../admin_providers.dart';
import '../widgets/admin_widgets.dart' show noManagedEmployeesText;
import '../../../overtime/presentation/widgets/overtime_widgets.dart' show SegmentToggle;

/// Absenkan Karyawan — pilih karyawan (desain page 09).
///
/// Tab Absen Masuk / Absen Pulang, cari, filter Belum masuk/pulang · Semua,
/// "Pilih semua". Karyawan yang sudah diabsenkan atasan, sedang izin, atau
/// periodenya dikunci terkunci (tidak bisa dipilih). "Lanjut" → konfirmasi.
class AdminClockScreen extends ConsumerStatefulWidget {
  const AdminClockScreen({super.key});

  @override
  ConsumerState<AdminClockScreen> createState() => _AdminClockScreenState();
}

class _AdminClockScreenState extends ConsumerState<AdminClockScreen> {
  String _type = 'in';
  String _status = 'pending';
  String _search = '';
  final _searchCtrl = TextEditingController();
  final _selected = <String, ClockCandidate>{};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  ClockCandidatesQuery get _query => (clockType: _type, status: _status, search: _search);

  Future<void> _next() async {
    final done = await context.push<bool>(
      '/admin/clock/confirm',
      extra: (clockType: _type, employees: _selected.values.toList()),
    );
    if (done == true && mounted) setState(_selected.clear);
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(currentUserProvider).admin;
    final value = ref.watch(clockCandidatesProvider(_query));
    final data = value.value;

    return SubPage(
      title: 'Absenkan Karyawan',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_selected.length} karyawan dipilih · dicatat dengan GPS Anda',
            style: AppText.caption,
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Lanjut (${_selected.length} karyawan)',
            onPressed: _selected.isEmpty ? null : _next,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  admin?.isSuperadmin ?? false
                      ? 'Seluruh sub unit'
                      : 'Karyawan yang Anda kelola',
                  style: AppText.small,
                ),
              ),
              const StatusPill('Akses Admin', tone: Tone.indigo),
            ],
          ),
          const SizedBox(height: 10),
          SegmentToggle(
            labels: const ['Absen Masuk', 'Absen Pulang'],
            selected: _type == 'in' ? 0 : 1,
            onSelected: (i) => setState(() {
              _type = i == 0 ? 'in' : 'out';
              _selected.clear();
            }),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => setState(() => _search = v.trim()),
            decoration: const InputDecoration(
              hintText: 'Cari nama atau NIK karyawan',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          FilterPills<String>(
            options: {
              'pending': _type == 'in'
                  ? 'Belum masuk${data == null ? '' : ' · ${data.notClockedIn}'}'
                  : 'Belum pulang${data == null ? '' : ' · ${data.notClockedOut}'}',
              'all': 'Semua${data == null ? '' : ' · ${data.all}'}',
            },
            selected: _status,
            onSelected: (v) => setState(() => _status = v),
          ),
          const SizedBox(height: 10),
          AsyncView(
            value: value,
            onRetry: () => ref.invalidate(clockCandidatesProvider(_query)),
            builder: _list,
          ),
        ],
      ),
    );
  }

  Widget _list(ClockCandidates c) {
    final selectable = c.items.where((e) => !e.locked).toList();
    final allSelected =
        selectable.isNotEmpty && selectable.every((e) => _selected.containsKey(e.employeeId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_type == 'in' ? 'Belum absen masuk' : 'Belum absen pulang'} · '
                '${_type == 'in' ? c.notClockedIn : c.notClockedOut} karyawan',
                style: AppText.small,
              ),
            ),
            TextButton(
              onPressed: selectable.isEmpty
                  ? null
                  : () => setState(() {
                      if (allSelected) {
                        _selected.clear();
                      } else {
                        for (final e in selectable) {
                          _selected[e.employeeId] = e;
                        }
                      }
                    }),
              child: Text(allSelected ? 'Batal pilih' : 'Pilih semua'),
            ),
          ],
        ),
        if (c.items.isEmpty)
          // Daftar karyawan dikelola Admin Sub Unit belum diisi Superadmin.
          ref.read(currentUserProvider).admin?.hasNoManagedEmployees ?? false
              ? const EmptyView(noManagedEmployeesText)
              : const EmptyView('Tidak ada karyawan.'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(children: [for (final e in c.items) _row(e)]),
        ),
        if (c.total > c.items.length)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Menampilkan ${c.items.length} dari ${c.total} · persempit dengan pencarian',
              style: AppText.caption,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _row(ClockCandidate e) {
    final checked = _selected.containsKey(e.employeeId);
    void toggle() => setState(
      () => checked ? _selected.remove(e.employeeId) : _selected[e.employeeId] = e,
    );
    final sub = e.locked
        ? (e.lockLabel ?? 'Tidak bisa diabsenkan')
        : [e.positionTitle, e.workGroupName, e.employmentStatus?.replaceFirst('Karyawan ', '')]
              .whereType<String>()
              .where((s) => s.isNotEmpty)
              .join(' · ');
    return InkWell(
      onTap: e.locked ? null : toggle,
      child: Opacity(
        opacity: e.locked ? 0.55 : 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          child: Row(
            children: [
              InitialsAvatar(e.initials, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: AppText.custom(14, FontWeight.w600)),
                    Text(sub, style: AppText.caption),
                  ],
                ),
              ),
              if (e.locked)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.lock_outline, size: 18, color: AppColors.textSubtle),
                )
              else
                Checkbox(
                  value: checked,
                  onChanged: (_) => toggle(),
                  activeColor: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Isi rute konfirmasi.
typedef AdminClockDraft = ({String clockType, List<ClockCandidate> employees});

/// Konfirmasi Absen oleh admin (desain page 09): waktu = saat ini (tidak bisa
/// mundur), posisi GPS admin, daftar karyawan, alasan wajib. Tercatat
/// "Oleh Admin" + log audit. Mengembalikan true (lewat pop) bila tercatat.
class AdminClockConfirmScreen extends ConsumerStatefulWidget {
  const AdminClockConfirmScreen({super.key, required this.draft});

  final AdminClockDraft draft;

  @override
  ConsumerState<AdminClockConfirmScreen> createState() => _ConfirmState();
}

class _ConfirmState extends ConsumerState<AdminClockConfirmScreen> {
  static const _reasons = [
    'Tidak membawa HP',
    'HP rusak / baterai habis',
    'Gangguan GPS / aplikasi',
    'Lainnya',
  ];

  String _reasonChoice = _reasons.first;
  final _noteCtrl = TextEditingController();
  GpsFix? _fix;
  String _gpsStatus = 'Mencari GPS…';
  String? _gpsError;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _fix = null;
      _gpsError = null;
      _gpsStatus = 'Mencari GPS…';
    });
    try {
      final fix = await ref.read(gpsBestFixProvider)(
        onProgress: (done, latest) {
          if (mounted) {
            setState(() => _gpsStatus = 'Titik $done · akurasi ${latest.accuracyM.round()} m');
          }
        },
      );
      if (mounted) setState(() => _fix = fix);
    } on GpsException catch (e) {
      if (mounted) setState(() => _gpsError = e.message);
    }
  }

  /// Pilihan + teks digabung jadi satu alasan (5–500 karakter).
  String get _reason {
    final note = _noteCtrl.text.trim();
    if (_reasonChoice == 'Lainnya') return note;
    return note.isEmpty ? _reasonChoice : '$_reasonChoice – $note';
  }

  Future<void> _submit() async {
    final fix = _fix;
    if (fix == null) return;
    if (_reason.length < 5) {
      setState(() => _error = 'Alasan wajib diisi (minimal 5 karakter).');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final result = await ref.read(adminActionsProvider).clock(
      AdminClockSubmission(
        clockType: widget.draft.clockType,
        employeeIds: [for (final e in widget.draft.employees) e.employeeId],
        latitude: fix.latitude,
        longitude: fix.longitude,
        accuracyM: fix.accuracyM,
        reason: _reason,
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    switch (result) {
      case Ok(:final value):
        await _showResult(value);
        if (mounted) context.pop(true);
      case Err(:final failure):
        setState(() => _error = failure.message);
    }
  }

  Future<void> _showResult(AdminClockResult r) => showInfoDialog(
    context,
    title: '${r.createdNames.length} karyawan diabsenkan',
    message: [
      'Absen ${r.clockType == 'in' ? 'masuk' : 'pulang'} ${Fmt.time(r.at)} WIB'
          '${r.locationName == null ? '' : ' · ${r.locationName}'}',
      if (r.skipped.isNotEmpty) ...[
        '',
        'Dilewati:',
        for (final s in r.skipped) '• ${s.name}: ${s.message ?? _skipLabel(s.reason)}',
      ],
    ].join('\n'),
  );

  static String _skipLabel(String reason) => switch (reason) {
    'already_clocked' => 'sudah absen',
    'already_complete' => 'absen sudah lengkap',
    'on_leave' => 'sedang izin/cuti',
    'period_locked' => 'periode dikunci',
    'not_found' => 'di luar cakupan',
    _ => 'gagal dicatat',
  };

  @override
  Widget build(BuildContext context) {
    final d = widget.draft;
    final user = ref.watch(currentUserProvider);
    final now = DateTime.now();
    final verb = d.clockType == 'in' ? 'Masuk' : 'Pulang';

    return SubPage(
      title: 'Konfirmasi Absen',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            label: 'Absenkan $verb (${d.employees.length})',
            loading: _sending,
            onPressed: _fix == null ? null : _submit,
          ),
          const SizedBox(height: 6),
          Text('Waktu absen = saat ini, tidak bisa diisi mundur.', style: AppText.caption),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Absen $verb · waktu saat ini', style: AppText.small),
                Text('${Fmt.time(now)} WIB', style: AppText.display(28)),
                Text(Fmt.dayDate(now), style: AppText.small),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Row(
              children: [
                const Icon(Icons.my_location, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Posisi GPS Anda', style: AppText.custom(13, FontWeight.w700)),
                      Text(
                        _gpsError ??
                            (_fix == null
                                ? _gpsStatus
                                : '${_fix!.latitude.toStringAsFixed(4)}, '
                                      '${_fix!.longitude.toStringAsFixed(4)} · '
                                      '±${_fix!.accuracyM.round()} m'),
                        style: AppText.custom(
                          12,
                          FontWeight.w400,
                          _gpsError == null ? AppColors.textMuted : AppColors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_gpsError != null)
                  TextButton(onPressed: _locate, child: const Text('Coba lagi')),
              ],
            ),
          ),
          SectionHeader('Karyawan (${d.employees.length})'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final e in d.employees)
                  ListTile(
                    dense: true,
                    leading: InitialsAvatar(e.initials, size: 32),
                    title: Text(e.name, style: AppText.custom(13, FontWeight.w600)),
                    subtitle: Text(e.workGroupName ?? '-', style: AppText.caption),
                    trailing: e.employmentStatus == null
                        ? null
                        : StatusPill(
                            e.employmentStatus!.replaceFirst('Karyawan ', ''),
                            tone: Tone.neutral,
                          ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text('Alasan diabsenkan admin (wajib)', style: AppText.label),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in _reasons)
                ChoiceChip(
                  label: Text(r),
                  selected: _reasonChoice == r,
                  onSelected: (_) => setState(() => _reasonChoice = r),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            maxLength: 400,
            decoration: InputDecoration(
              hintText: _reasonChoice == 'Lainnya'
                  ? 'Tulis alasan (wajib)'
                  : 'Keterangan tambahan (opsional)',
            ),
          ),
          if (_error != null)
            Text(_error!, style: AppText.custom(12, FontWeight.w600, AppColors.red)),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: [
                InfoRow('Dicatat sebagai', 'Oleh Admin · ${user.name}'),
                InfoRow('Sub unit', user.admin?.subUnitName ?? 'Seluruh sub unit'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Absen oleh admin tercatat di log audit. Lembur tidak diajukan di '
            'sini — diajukan Mandor dan disetujui Superadmin.',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
