import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/api_client.dart';
import '../../core/domain/failure.dart';
import 'buttons.dart';

/// Kerangka halaman turunan: tombol kembali + judul di tengah.
/// Dipakai oleh layar seperti "Absen Tertunda", "Izin & Cuti", dll.
class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
    this.scrollable = true,
  });

  final String title;
  final Widget body;

  /// Area tetap di bawah (mis. tombol "Kirim Sekarang").
  final Widget? bottom;
  final List<Widget>? actions;
  final EdgeInsets padding;

  /// false jika [body] sudah punya ListView/scroll sendiri.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: actions,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: scrollable
          ? SingleChildScrollView(padding: padding, child: body)
          : Padding(padding: padding, child: body),
      bottomNavigationBar: bottom == null ? null : BottomBar(child: bottom!),
    );
  }
}

/// Halaman utama di tab (Riwayat, Jadwal, Upah): judul besar rata kiri.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.title, required this.children, this.onRefresh});

  final String title;
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(title, style: AppText.pageTitle),
        const SizedBox(height: 16),
        ...children,
      ],
    );
    return SafeArea(
      bottom: false,
      child: onRefresh == null ? list : RefreshIndicator(onRefresh: onRefresh!, child: list),
    );
  }
}

/// Area putih di bawah layar berisi tombol (dengan garis atas).
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(top: false, child: child),
    );
  }
}

/// Header hijau gelap bergradien dengan lingkaran dekoratif
/// (Login, Beranda, Profil, layar hasil absen).
class GreenHeader extends StatelessWidget {
  const GreenHeader({
    super.key,
    required this.child,
    this.height,
    this.colors = const [AppColors.headerTop, AppColors.headerBottom],
  });

  final Widget child;
  final double? height;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    // Latar gelap → ikon status bar putih saat header ini di bawah status bar.
    return DarkSurface(child: _content());
  }

  Widget _content() {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: const BoxDecoration(
                color: Color(0x0FFFFFFF),
                shape: BoxShape.circle,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Penanda "latar gelap": selama widget ini berada di bawah status bar,
/// ikon status bar berwarna putih. Bungkus setiap kartu/header berlatar
/// gelap yang bisa sampai ke bagian atas layar.
class DarkSurface extends StatelessWidget {
  const DarkSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      AnnotatedRegion<SystemUiOverlayStyle>(value: AppStatusBar.light, child: child);
}

/// Kotak info biru (atau warna lain) dengan ikon.
class InfoBanner extends StatelessWidget {
  const InfoBanner(
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.color = AppColors.blue,
    this.background = AppColors.blueSoft,
  });

  final String text;
  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppText.custom(12, FontWeight.w500, color))),
        ],
      ),
    );
  }
}

/// Deretan pil filter, mis. "Semua · Menunggu · Disetujui · Ditolak".
class FilterPills<T> extends StatelessWidget {
  const FilterPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  /// Pasangan nilai → teks yang ditampilkan.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final entry in options.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => onSelected(entry.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: entry.key == selected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: entry.key == selected ? AppColors.primary : AppColors.borderStrong,
                    ),
                  ),
                  child: Text(
                    entry.value,
                    style: AppText.custom(
                      12,
                      FontWeight.w600,
                      entry.key == selected ? Colors.white : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Menampilkan isi FutureProvider: putaran saat memuat, pesan saat error
/// (dengan tombol "Coba lagi"), dan [builder] saat data siap.
///
/// Contoh:
///   AsyncView(
///     value: ref.watch(todayProvider),
///     onRetry: () => ref.invalidate(todayProvider),
///     builder: (today) => Text(today.shiftName),
///   )
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, this.onRetry});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorView(
        // Fitur yang sudah direfactor melempar Failure (lihat Result.valueOrThrow).
        message: e is Failure ? e.message : ApiException.from(e).message,
        onRetry: onRetry,
      ),
    );
  }
}

/// Pesan error sederhana dengan tombol "Coba lagi".
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 40, color: AppColors.textFaint),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: AppText.body),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: AppButton(label: 'Coba lagi', onPressed: onRetry, height: 44, kind: ButtonKind.soft),
            ),
          ],
        ],
      ),
    );
  }
}

/// Teks kosong, mis. "Belum ada pengajuan".
class EmptyView extends StatelessWidget {
  const EmptyView(this.message, {super.key, this.icon = Icons.inbox_outlined});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppColors.textFaint),
          const SizedBox(height: 8),
          Text(message, style: AppText.small, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Tampilkan pesan singkat di bawah layar.
void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.red : AppColors.text,
      ),
    );
}
