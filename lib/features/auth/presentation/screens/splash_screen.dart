import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/env.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/widgets.dart';
import '../auth_providers.dart';

/// Layar splash (desain: "0. Splash Screen" → "Mestakara HR / Splash").
///
/// Tampil saat aplikasi dibuka, selama SessionController memeriksa sesi
/// (lihat `_restore()` di auth_providers.dart). Router otomatis pindah ke beranda
/// atau login setelah pemeriksaan selesai — minimal 2 detik.
///
/// BINGKAI PERTAMA = SPLASH NATIVE ANDROID/iOS (flutter_native_splash.yaml):
/// latar hijau polos #0F2820 + kotak logo putih 96dp tepat di tengah layar.
/// Karena sama persis, perpindahan dari splash native ke layar ini tidak
/// terasa. Logo TIDAK bergerak; elemen lain muncul setelahnya:
///   0,0 – 0,4 s  gradien latar, lingkaran dekorasi, bayangan logo, cincin
///   0,5 s        judul "Absensi Mestakara" muncul naik
///   0,65 s       tagline muncul naik
///   0,8 s        bar progres, teks langkah, dan footer muncul
/// Animasi berulang: cincin beriak keluar & glow hijau "bernapas" (2,4 s).
/// Bar progres mengikuti langkah startup nyata (StartupStep).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Ukuran kotak logo — harus sama dengan gambar di assets/splash/.
  static const logoSize = 96.0;

  /// Warna latar splash native (flutter_native_splash.yaml): #0F2820.
  static const nativeBackground = AppColors.headerTop;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  /// Animasi masuk, berjalan sekali.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();

  /// Animasi cincin & glow, berulang terus.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Muat gambar logo dulu, baru tampilkan bingkai pertama (lihat main.dart).
    // Tanpa ini, kotak logo sempat tampil kosong sekejap.
    precacheImage(const AssetImage(_Logo.asset), context).whenComplete(releaseFirstFrame);
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  /// Potongan waktu animasi masuk. [start] dan [end] dalam detik.
  Animation<double> _part(double start, double end, [Curve curve = Curves.easeOut]) =>
      CurvedAnimation(
        parent: _intro,
        curve: Interval(start / 1.2, end / 1.2, curve: curve),
      );

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(sessionProvider).startupStep;
    final backdrop = _part(0.0, 0.4); // gradien, dekorasi, bayangan, cincin

    return Scaffold(
      backgroundColor: SplashScreen.nativeBackground,
      body: DarkSurface(
        child: LayoutBuilder(
          builder: (context, box) {
            // Titik tengah layar = posisi logo di splash native.
            final centerY = box.maxHeight / 2;

            return Stack(
              children: [
                // Gradien + lingkaran dekorasi, memudar masuk di atas latar polos.
                Positioned.fill(
                  child: FadeTransition(opacity: backdrop, child: const _GradientBackdrop()),
                ),

                // Cincin beriak + glow, di belakang logo.
                Center(
                  child: FadeTransition(
                    opacity: backdrop,
                    child: OverflowBox(
                      maxWidth: 560,
                      maxHeight: 560,
                      child: AnimatedBuilder(
                        animation: _loop,
                        builder: (context, _) => CustomPaint(
                          size: const Size(560, 560),
                          painter: _RipplePainter(_loop.value),
                        ),
                      ),
                    ),
                  ),
                ),

                // Logo: diam di tengah sejak bingkai pertama; hanya bayangannya
                // yang muncul perlahan.
                Center(
                  child: AnimatedBuilder(
                    animation: backdrop,
                    builder: (context, _) => _Logo(shadowOpacity: backdrop.value),
                  ),
                ),

                // Judul & tagline: 28dp di bawah kotak logo.
                Positioned(
                  top: centerY + SplashScreen.logoSize / 2 + 28,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      _SlideFade(
                        animation: _part(0.5, 0.9),
                        child: Text(
                          'Absensi Mestakara',
                          style: AppText.custom(26, FontWeight.w700, Colors.white),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _SlideFade(
                        animation: _part(0.65, 1.05),
                        child: Text(
                          'Absensi Karyawan · Agrowisata',
                          style: AppText.custom(14, FontWeight.w400, AppColors.primaryBorder),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bar progres + footer di bawah.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: FadeTransition(
                      opacity: _part(0.8, 1.2),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: _Footer(step: step),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Gradien latar + dua lingkaran dekorasi di pojok.
class _GradientBackdrop extends StatelessWidget {
  const _GradientBackdrop();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.headerTop, AppColors.headerBottom],
        ),
      ),
      child: const Stack(
        children: [
          Positioned(top: -70, right: -86, child: _Circle(size: 240, opacity: 0.05)),
          Positioned(bottom: 4, left: -90, child: _Circle(size: 200, opacity: 0.03)),
        ],
      ),
    );
  }
}

/// Bar progres, teks langkah, nama perusahaan, dan versi.
class _Footer extends StatelessWidget {
  const _Footer({required this.step});

  final StartupStep step;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProgressBar(progress: step.progress),
        const SizedBox(height: 12),
        Text(
          step.label,
          style: AppText.custom(12, FontWeight.w400, AppColors.primaryBorder.withValues(alpha: 0.7)),
        ),
        const SizedBox(height: 46),
        Text(
          'PTPN I (Persero) Regional 2',
          style: AppText.custom(12, FontWeight.w600, Colors.white.withValues(alpha: 0.8)),
        ),
        const SizedBox(height: 2),
        Text(
          'Versi ${Env.appVersion}',
          style: AppText.custom(11, FontWeight.w400, Colors.white.withValues(alpha: 0.4)),
        ),
      ],
    );
  }
}

// ------------------------------------------------- bingkai pertama ditahan

bool _firstFrameReleased = false;

/// Melepas bingkai pertama yang ditahan di main.dart
/// (`WidgetsBinding.instance.deferFirstFrame()`). Aman dipanggil berkali-kali.
void releaseFirstFrame() {
  if (_firstFrameReleased) return;
  _firstFrameReleased = true;
  WidgetsBinding.instance.allowFirstFrame();
}

/// Kotak putih bersudut bulat berisi mark Mestakara (belah ketupat).
/// Ukuran & posisi logo sama dengan gambar splash native (assets/splash/).
class _Logo extends StatelessWidget {
  const _Logo({required this.shadowOpacity});

  static const asset = 'assets/images/mestakara_mark.png';

  /// 0 = tanpa bayangan (seperti splash native), 1 = bayangan penuh.
  final double shadowOpacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: SplashScreen.logoSize,
      height: SplashScreen.logoSize,
      padding: const EdgeInsets.all(18), // mark 60dp, sama dengan assets/splash/
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3 * shadowOpacity),
            offset: const Offset(0, 16),
            blurRadius: 40,
          ),
        ],
      ),
      child: Image.asset(asset),
    );
  }
}

/// Menggambar glow hijau dan 3 cincin yang beriak keluar.
///
/// [t] = posisi animasi berulang, 0.0 → 1.0.
/// Ukuran cincin sesuai desain: 300, 420, dan 560 px.
class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t);

  final double t;

  static const _minRadius = 90.0; // tepi glow
  static const _maxRadius = 280.0; // cincin terluar (560 / 2)

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);

    // Glow hijau "bernapas": membesar-mengecil sekali tiap putaran.
    final breath = (math.sin(t * 2 * math.pi) + 1) / 2; // 0..1
    canvas.drawCircle(
      center,
      90 + breath * 12,
      Paint()
        ..color = const Color(0xFF3DBE6E).withValues(alpha: 0.30 + breath * 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );

    // 3 cincin, berjarak sepertiga putaran, membesar sambil memudar.
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1.0;
      final radius = _minRadius + (_maxRadius - _minRadius) * p;
      final opacity = 0.12 * (1 - p);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}

/// Bar progres 80×4 px. Lebarnya berubah halus mengikuti [progress].
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 4,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(2),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: progress),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        builder: (context, value, _) => Container(
          width: 80 * value,
          decoration: BoxDecoration(
            color: AppColors.primaryBorder,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

/// Muncul sambil bergerak naik 12 px.
class _SlideFade extends StatelessWidget {
  const _SlideFade({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Opacity(
        opacity: animation.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 12 * (1 - animation.value)), child: child),
      ),
      child: child,
    );
  }
}

/// Lingkaran putih transparan untuk dekorasi.
class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: opacity),
        shape: BoxShape.circle,
      ),
    );
  }
}
