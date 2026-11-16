import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/profile/data/profile_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/profile_repository.dart';
import 'package:mestakara_hr_mobile/features/profile/presentation/screens/change_password_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ProfileRepository {}

void main() {
  late _MockRepo repo;

  setUpAll(() async {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID');
  });

  setUp(() => repo = _MockRepo());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileRepositoryProvider.overrideWithValue(repo)],
        // Layar memakai context.pop() go_router, jadi butuh GoRouter
        // dengan halaman Profil di bawahnya.
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/profile/password',
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const Scaffold(body: Text('Profil')),
                routes: [
                  GoRoute(
                    path: 'password',
                    builder: (_, _) => const ChangePasswordScreen(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String a, String b, String c) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), a);
    await tester.enterText(fields.at(1), b);
    await tester.enterText(fields.at(2), c);
    await tester.tap(find.text('Simpan Kata Sandi'));
    await tester.pumpAndSettle();
  }

  void stubChange(Future<Result<void>> Function() answer) {
    when(
      () => repo.changePassword(
        currentPassword: any(named: 'currentPassword'),
        newPassword: any(named: 'newPassword'),
      ),
    ).thenAnswer((_) => answer());
  }

  testWidgets('isian tidak valid -> pesan di layar, tidak dikirim', (
    tester,
  ) async {
    await pump(tester);
    await fill(tester, 'lama', 'baru', 'baru');

    expect(find.text('Kata sandi baru minimal 8 karakter.'), findsOneWidget);
    verifyZeroInteractions(repo);
  });

  testWidgets('server menolak -> pesan server tampil di layar', (
    tester,
  ) async {
    stubChange(
      () async => const Err(ServerFailure('Kata sandi saat ini salah.')),
    );

    await pump(tester);
    await fill(tester, 'salah', 'baru12345', 'baru12345');

    expect(find.text('Kata sandi saat ini salah.'), findsOneWidget);
  });

  testWidgets('berhasil -> snackbar sukses dan kembali ke Profil', (
    tester,
  ) async {
    stubChange(() async => const Ok(null));

    await pump(tester);
    await fill(tester, 'lama123', 'baru12345', 'baru12345');

    expect(find.text('Kata sandi berhasil diganti.'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.byType(ChangePasswordScreen), findsNothing);
  });
}
