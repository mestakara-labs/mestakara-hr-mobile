import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mestakara_hr_mobile/core/domain/failure.dart';
import 'package:mestakara_hr_mobile/core/domain/result.dart';
import 'package:mestakara_hr_mobile/core/formatters.dart';
import 'package:mestakara_hr_mobile/features/profile/data/profile_repository_impl.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/profile_entities.dart';
import 'package:mestakara_hr_mobile/features/profile/domain/profile_repository.dart';
import 'package:mestakara_hr_mobile/features/profile/presentation/screens/personal_data_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements ProfileRepository {}

final _data = PersonalData(
  fullName: 'Siti Rahmawati',
  nik: '3203001',
  birthPlace: 'Cianjur',
  birthDate: DateTime(1990, 1, 12),
  phone: '0812-2345-6789',
  educations: const [
    Education(level: 'SMA', institution: 'SMA Negeri 1 Cipanas'),
  ],
);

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
        child: const MaterialApp(home: PersonalDataScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tab Biodata menampilkan identitas; kolom kosong "Belum diisi"', (
    tester,
  ) async {
    when(() => repo.personalData()).thenAnswer((_) async => Ok(_data));

    await pump(tester);

    expect(find.text('IDENTITAS'), findsOneWidget);
    expect(find.text('Siti Rahmawati'), findsOneWidget);
    expect(
      find.text('Cianjur, ${Fmt.date(DateTime(1990, 1, 12))}'),
      findsOneWidget,
    );
    expect(find.text('Belum diisi'), findsWidgets);
  });

  testWidgets('pindah tab Pendidikan dan Keluarga', (tester) async {
    when(() => repo.personalData()).thenAnswer((_) async => Ok(_data));

    await pump(tester);
    await tester.tap(find.text('Pendidikan'));
    await tester.pumpAndSettle();
    expect(find.text('SMA Negeri 1 Cipanas'), findsOneWidget);

    await tester.tap(find.text('Keluarga'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada data.'), findsOneWidget);
  });

  testWidgets('gagal memuat -> pesan Failure tampil', (tester) async {
    when(
      () => repo.personalData(),
    ).thenAnswer((_) async => const Err(NetworkFailure()));

    await pump(tester);

    expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
  });
}
