import '../../../core/formatters.dart';
import '../domain/profile_entities.dart';

/// Pasangan label–nilai untuk ditampilkan di layar Data Diri.
typedef Field = ({String label, String? value});

/// Susunan baris layar Data Diri per tab.
extension PersonalDataLabels on PersonalData {
  List<Field> get identityFields => [
    (label: 'Nama Lengkap', value: fullName),
    (label: 'NIK Karyawan', value: nik),
    (label: 'No. Registrasi', value: registrationNumber),
    (label: 'No. KTP', value: idCardNumberMasked),
    (label: 'Jenis Kelamin', value: gender),
    (label: 'Tempat, Tanggal Lahir', value: _birth),
    (label: 'Agama', value: religion),
    (label: 'Status Perkawinan', value: maritalStatus),
  ];

  List<Field> get contactFields => [
    (label: 'No. Telepon', value: phone),
    (label: 'No. WhatsApp', value: whatsapp),
    (label: 'Email', value: email),
    (label: 'Alamat', value: address),
  ];

  /// Satu daftar field per riwayat pendidikan.
  List<List<Field>> get educationFields => [
    for (final e in educations)
      [
        (label: 'Jenjang', value: e.level),
        (label: 'Sekolah / Kampus', value: e.institution),
        (label: 'Jurusan', value: e.major),
        (label: 'Tahun Lulus', value: e.graduationYear),
      ],
  ];

  List<List<Field>> get familyFields => [
    for (final e in family)
      [
        (label: 'Nama', value: e.name),
        (label: 'Hubungan', value: e.relation),
        (label: 'Tanggal Lahir', value: _date(e.birthDate)),
      ],
  ];

  List<List<Field>> get bankAccountFields => [
    for (final e in bankAccounts)
      [
        (label: 'Bank', value: e.bankName),
        (label: 'No. Rekening', value: e.accountNumberMasked),
        (label: 'Atas Nama', value: e.accountHolder),
      ],
  ];

  /// "Cianjur, 12 Jan 1990"; tanpa tanggal hanya tempat lahir.
  String? get _birth {
    final date = _date(birthDate);
    if (date == null) return birthPlace;
    return '${birthPlace ?? '-'}, $date';
  }
}

String? _date(DateTime? d) => d == null ? null : Fmt.date(d);
