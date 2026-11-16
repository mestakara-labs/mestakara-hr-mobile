import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/features/auth/data/auth_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_entities.dart';
import 'package:mestakara_hr_mobile/features/auth/domain/auth_repository.dart';
import 'package:mestakara_hr_mobile/features/auth/presentation/auth_providers.dart';
import 'package:mestakara_hr_mobile/features/auth/presentation/screens/login_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements AuthRepository {}

void main() {
  late _MockRepo repo;
  late ProviderContainer container;

  setUpAll(() {
    // Font diunduh google_fonts saat aplikasi berjalan; di tes tidak ada jaringan.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    repo = _MockRepo();
    // Belum ada sesi tersimpan → setelah splash, status menjadi loggedOut.
    when(() => repo.hasSavedSession()).thenAnswer((_) async => const Ok(false));
  });

  Future<void> pump(WidgetTester tester) async {
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    // Lewati pemeriksaan sesi saat start (splash minimal 2 detik).
    await tester.pump(const Duration(seconds: 3));
  }

  Future<void> submit(WidgetTester tester, String login, String password) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), login);
    await tester.enterText(fields.at(1), password);
    final button = find.text('Masuk');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  void stubLogin(Result<AppUser> result) {
    when(
      () => repo.login(
        login: any(named: 'login'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => result);
  }

  testWidgets('isian kosong -> "Data belum lengkap", tidak dikirim', (tester) async {
    await pump(tester);
    await submit(tester, '  ', '');

    expect(find.text('Data belum lengkap'), findsOneWidget);
    expect(find.text('Isi pengenal akun dan kata sandi.'), findsOneWidget);
    verifyNever(
      () => repo.login(
        login: any(named: 'login'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('kata sandi salah -> pesan dari server', (tester) async {
    stubLogin(const Err(ServerFailure('Pengenal akun atau kata sandi salah.', statusCode: 422)));
    await pump(tester);
    await submit(tester, 'siti.rahma', 'salah');

    expect(find.text('Gagal masuk'), findsOneWidget);
    expect(find.text('Pengenal akun atau kata sandi salah.'), findsOneWidget);
    expect(container.read(sessionProvider).status, SessionStatus.loggedOut);
  });

  testWidgets('akun terikat HP lain -> judul khusus + pesan server', (tester) async {
    const message =
        'Satu akun hanya untuk satu HP. Untuk pindah HP, minta Admin SDM '
        'melepas ikatan HP lama.';
    stubLogin(const Err(ServerFailure(message, code: 'device_bound', statusCode: 403)));
    await pump(tester);
    await submit(tester, 'hp.lain', '123456');

    expect(find.text('Akun terikat ke HP lain'), findsOneWidget);
    expect(find.text(message), findsOneWidget);
  });

  testWidgets('tanpa koneksi -> "Gagal masuk" + pesan koneksi', (tester) async {
    stubLogin(const Err(NetworkFailure()));
    await pump(tester);
    await submit(tester, 'siti.rahma', '123456');

    expect(find.text('Gagal masuk'), findsOneWidget);
    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });

  testWidgets('berhasil -> sesi loggedIn', (tester) async {
    stubLogin(
      const Ok(
        AppUser(
          id: '1',
          name: 'Siti Rahma',
          username: 'siti.rahma',
          email: '',
          nik: '',
          registrationNumber: '',
          positionName: '',
          subUnitName: '',
          employmentStatus: '',
          workGroupName: '-',
          supervisorName: '-',
          capabilities: Capabilities(
            canClockSelf: true,
            canClockForSubordinates: false,
            canApprove: false,
            canSelfService: false,
          ),
        ),
      ),
    );
    await pump(tester);
    await submit(tester, ' siti.rahma ', '123456');

    final session = container.read(sessionProvider);
    expect(session.status, SessionStatus.loggedIn);
    expect(session.user?.id, '1');
    verify(() => repo.login(login: 'siti.rahma', password: '123456')).called(1);
  });
}
