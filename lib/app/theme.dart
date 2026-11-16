import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warna aplikasi, diambil dari desain FigCraft (hr-mobile-login.figcraft)
/// dan design token @mestakara/ui.
///
/// Ubah warna di sini saja — semua layar memakai konstanta ini.
class AppColors {
  // Hijau utama (tombol, status aktif)
  static const primary = Color(0xFF158C40);
  static const primaryDark = Color(0xFF116E33);
  static const primarySoft = Color(0xFFE9F7EE);
  static const primaryBorder = Color(0xFFC8EBD4);

  // Header hijau gelap (gradien)
  static const headerTop = Color(0xFF0F2820);
  static const headerBottom = Color(0xFF1E4A3C);

  // Teks
  static const text = Color(0xFF1A1A17);
  static const textMuted = Color(0xFF5E5B53);
  static const textSubtle = Color(0xFF7D796E);
  static const textFaint = Color(0xFFA29D90);

  // Latar & garis
  static const background = Color(0xFFFCFBF8);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF7F5F0);
  static const surfaceSunken = Color(0xFFF3F1EC);
  static const border = Color(0xFFEFECE5);
  static const borderStrong = Color(0xFFDEDAD0);
  static const disabled = Color(0xFFC5C0B4);
  static const map = Color(0xFFEAEFE6);

  // Status
  static const orange = Color(0xFFDB6F12);
  static const orangeSoft = Color(0xFFFEF3E8);
  static const red = Color(0xFFD93B3B);
  static const redSoft = Color(0xFFFDECEC);
  static const blue = Color(0xFF1A73E8);
  static const blueSoft = Color(0xFFDCEFFA);
  static const indigo = Color(0xFF363A96);
  static const indigoSoft = Color(0xFFE8E9F6);

  // Teks status (design system: status/*-text), dipakai toast & dialog
  // di atas latar status yang lembut (*Soft).
  static const successText = Color(0xFF116E33);
  static const warningText = Color(0xFFB0570C);
  static const dangerText = Color(0xFFA82626);
  static const info = Color(0xFF2B7DAE);
  static const infoSoft = Color(0xFFDCEFFA);
  static const infoText = Color(0xFF222562);

  /// Garis kartu & input (design system: border/default).
  static const borderDefault = Color(0xFFDEDAD0);

  /// Garis tombol outline (design system: border/strong).
  static const borderButton = Color(0xFFC5C0B4);

  /// Latar gelap di balik dialog & bottom sheet (bg/inverse 50%).
  static const scrim = Color(0x800F2820);
}

/// Bayangan design system (DESIGN.md §4), bernuansa hijau gelap #0F2921.
class AppShadows {
  /// Elevation/2: toast, dropdown.
  static const elevation2 = [
    BoxShadow(color: Color(0x140F2921), offset: Offset(0, 4), blurRadius: 12),
    BoxShadow(color: Color(0x0A0F2921), offset: Offset(0, 2), blurRadius: 4),
  ];

  /// Elevation/3: dialog, bottom sheet.
  static const elevation3 = [
    BoxShadow(color: Color(0x1F0F2921), offset: Offset(0, 12), blurRadius: 32),
    BoxShadow(color: Color(0x0F0F2921), offset: Offset(0, 4), blurRadius: 8),
  ];
}

/// Gaya teks. Font: Plus Jakarta Sans (isi) dan Fraunces (angka besar).
class AppText {
  static TextStyle _jakarta(double size, FontWeight weight, [Color? color]) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.text,
      );

  /// Angka besar (jam, nominal upah).
  static TextStyle display(double size, [Color? color]) => GoogleFonts.fraunces(
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: color ?? AppColors.text,
    height: 1.1,
  );

  static TextStyle get pageTitle => _jakarta(24, FontWeight.w700);
  static TextStyle get appBarTitle => _jakarta(17, FontWeight.w600);
  static TextStyle get sectionTitle => _jakarta(16, FontWeight.w700);
  static TextStyle get cardTitle => _jakarta(14, FontWeight.w700);
  static TextStyle get body => _jakarta(13, FontWeight.w400);
  static TextStyle get bodyStrong => _jakarta(13, FontWeight.w600);
  static TextStyle get small => _jakarta(12, FontWeight.w400, AppColors.textMuted);
  static TextStyle get smallStrong => _jakarta(12, FontWeight.w600);
  static TextStyle get caption => _jakarta(11, FontWeight.w400, AppColors.textSubtle);
  static TextStyle get captionStrong => _jakarta(11, FontWeight.w600);
  static TextStyle get label => _jakarta(13, FontWeight.w600);
  static TextStyle get button => _jakarta(16, FontWeight.w700, Colors.white);

  static TextStyle custom(double size, FontWeight weight, [Color? color]) =>
      _jakarta(size, weight, color);
}

/// Gaya status bar (jam, sinyal, baterai di bagian paling atas layar).
///
/// Aturan: latar TERANG → ikon GELAP, latar GELAP → ikon PUTIH.
/// Berlaku juga untuk bar navigasi bawah Android (dinilai dari widget yang
/// berada di bagian paling bawah layar).
/// - [dark] dipakai otomatis untuk semua layar (lihat app.dart).
/// - [light] dipakai otomatis oleh widget berlatar gelap: GreenHeader dan
///   DarkSurface (lib/shared/widgets/layout.dart).
/// Flutter memilih gaya dari widget yang sedang berada TEPAT di bawah
/// status bar, jadi warnanya ikut berubah saat layar digulir.
class AppStatusBar {
  /// Ikon gelap — untuk latar terang.
  static const dark = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // Android
    statusBarBrightness: Brightness.light, // iOS
    // Bar navigasi bawah (Android) — transparan, aplikasi edge-to-edge.
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  /// Ikon putih — untuk latar gelap.
  static const light = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );
}

/// ThemeData Material untuk seluruh aplikasi.
ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      surface: AppColors.surface,
    ),
    scaffoldBackgroundColor: AppColors.background,
  );

  return base.copyWith(
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: AppText.appBarTitle,
      systemOverlayStyle: AppStatusBar.dark,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: AppText.custom(14, FontWeight.w400, AppColors.textFaint),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _inputBorder(AppColors.borderStrong),
      enabledBorder: _inputBorder(AppColors.borderStrong),
      focusedBorder: _inputBorder(AppColors.primary),
      errorBorder: _inputBorder(AppColors.red),
      focusedErrorBorder: _inputBorder(AppColors.red),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    // Dialog bawaan Material (kalender, jam) mengikuti design system:
    // radius xl 24, latar putih, latar belakang gelap bg/inverse 50%.
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      barrierColor: AppColors.scrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: AppText.custom(18, FontWeight.w600, AppColors.text),
      contentTextStyle: AppText.custom(14, FontWeight.w400, AppColors.textMuted),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    // Bottom sheet: radius xl 24 di sudut atas (design system: Sheet).
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: AppColors.scrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
  );
}

OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: color),
);
