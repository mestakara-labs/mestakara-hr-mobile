import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/domain/result.dart';
import '../../../../core/formatters.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../domain/proxy_attendance_entities.dart';
import '../../domain/usecases/subordinate_selection.dart';
import '../proxy_attendance_labels.dart';
import '../proxy_attendance_providers.dart';

/// Layar "Absenkan Bawahan / Pilih Bawahan" (PROXY-01, 02, 05, 12).
///
/// Alur:
///  1. Muat halaman pertama daftar bawahan (filter default: Belum masuk).
///  2. Gulir ke bawah → muat halaman berikutnya.
///  3. Atasan mencentang satu atau beberapa bawahan.
///  4. "Lanjut" → layar konfirmasi (/proxy/confirm) membawa bawahan terpilih.
class SelectSubordinatesScreen extends ConsumerStatefulWidget {
  const SelectSubordinatesScreen({super.key, this.asTab = false});

  /// true jika tampil sebagai tab "Bawahan" (tanpa tombol kembali).
  final bool asTab;

  @override
  ConsumerState<SelectSubordinatesScreen> createState() => _SelectSubordinatesScreenState();
}

class _SelectSubordinatesScreenState extends ConsumerState<SelectSubordinatesScreen> {
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  Timer? _searchDelay;

  SubordinateFilter _filter = SubordinateFilter.notClockedIn;
  final List<Subordinate> _items = [];
  final Map<String, Subordinate> _selected = {};
  Map<SubordinateFilter, int> _counts = {};
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  /// Jenis absen yang relevan untuk filter saat ini.
  ProxyEventType get _eventType => eventTypeForFilter(_filter);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) _loadMore();
    });
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _searchCtrl.dispose();
    _searchDelay?.cancel();
    super.dispose();
  }

  /// Muat ulang dari halaman pertama (saat ganti filter / pencarian).
  Future<void> _reload() async {
    setState(() {
      _items.clear();
      _page = 0;
      _hasMore = true;
      _error = null;
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);
    final result = await ref.read(proxyAttendanceActionsProvider).subordinates(
      filter: _filter,
      search: _searchCtrl.text.trim(),
      page: _page + 1,
    );
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Ok(value: final page):
          _items.addAll(page.items);
          _page = page.currentPage;
          _hasMore = page.hasMore;
          _counts = page.counts;
        case Err(:final failure):
          _error = failure.message;
      }
      _loading = false;
    });
  }

  void _onSearchChanged(String _) {
    _searchDelay?.cancel();
    _searchDelay = Timer(const Duration(milliseconds: 400), _reload);
  }

  void _toggle(Subordinate s) {
    setState(() {
      if (_selected.containsKey(s.id)) {
        _selected.remove(s.id);
      } else {
        _selected[s.id] = s;
      }
    });
  }

  void _selectAll() {
    setState(() {
      for (final s in selectableSubordinates(_items, _eventType)) {
        _selected[s.id] = s;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final groups = _items.map((s) => s.groupName).toSet().take(2).join(' & ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Absenkan Bawahan'),
        automaticallyImplyLeading: false,
        leading: widget.asTab
            ? null
            : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Cari nama atau NIK bawahan',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: FilterPills<SubordinateFilter>(
              options: {
                for (final f in SubordinateFilter.values)
                  f: '${f.label} · ${_counts[f] ?? 0}',
              },
              selected: _filter,
              onSelected: (f) {
                _filter = f;
                _selected.clear();
                _reload();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    groups.isEmpty ? 'Bawahan Casual' : 'Bawahan Casual · $groups',
                    style: AppText.cardTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: _selectAll,
                  child: Text('Pilih semua', style: AppText.custom(12, FontWeight.w600, AppColors.primary)),
                ),
              ],
            ),
          ),
          Expanded(child: _list()),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_selected.length} bawahan dipilih · diabsenkan dengan GPS Anda',
              style: AppText.small,
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Lanjut (${_selected.length} bawahan)',
              icon: Icons.how_to_reg_outlined,
              onPressed: _selected.isEmpty
                  ? null
                  : () => context.push('/proxy/confirm', extra: _selected.values.toList()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list() {
    if (_error != null && _items.isEmpty) {
      return ErrorView(message: _error!, onRetry: _reload);
    }
    if (!_loading && _items.isEmpty) {
      return const EmptyView('Tidak ada bawahan pada filter ini.', icon: Icons.groups_outlined);
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i == _items.length) return _footer();
          final s = _items[i];
          return _SubordinateTile(
            subordinate: s,
            eventType: _eventType,
            selected: _selected.containsKey(s.id),
            onTap: () => _toggle(s),
          );
        },
      ),
    );
  }

  Widget _footer() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final total = _counts[_filter] ?? _items.length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Text(
          _hasMore
              ? 'Menampilkan ${_items.length} dari $total · gulir untuk memuat lebih banyak'
              : 'Menampilkan ${_items.length} dari $total',
          style: AppText.caption,
        ),
      ),
    );
  }
}

/// Satu baris bawahan dengan kotak centang.
class _SubordinateTile extends StatelessWidget {
  const _SubordinateTile({
    required this.subordinate,
    required this.eventType,
    required this.selected,
    required this.onTap,
  });

  final Subordinate subordinate;
  final ProxyEventType eventType;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = subordinate;
    final done = s.isDoneFor(eventType);
    final clock = s.clockFor(eventType);

    return AppCard(
      onTap: done ? null : onTap,
      padding: const EdgeInsets.all(14),
      color: done
          ? AppColors.surfaceSunken
          : (selected ? AppColors.primarySoft : AppColors.surface),
      borderColor: selected ? AppColors.primary : AppColors.border,
      child: Row(
        children: [
          InitialsAvatar(s.initials, tone: done ? Tone.neutral : Tone.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name,
                  style: AppText.custom(15, FontWeight.w600, done ? AppColors.textSubtle : AppColors.text),
                ),
                const SizedBox(height: 2),
                Text(
                  done ? 'Sudah diabsen ${clock!.byName}' : '${s.positionName} · ${s.groupName}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          if (done)
            Text(
              '${eventType.label} ${Fmt.time(clock!.time)}',
              style: AppText.custom(11, FontWeight.w600, AppColors.primary),
            )
          else
            Icon(
              selected ? Icons.check_box : Icons.check_box_outline_blank,
              color: selected ? AppColors.primary : AppColors.borderStrong,
              size: 28,
            ),
        ],
      ),
    );
  }
}
