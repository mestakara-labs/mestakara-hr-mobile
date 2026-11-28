import 'mock_server.dart';

/// Endpoint mockup: data diri / profil lengkap.
final profileRoutes = <MockRoute>[
  MockRoute('GET', '/mobile/profile', _profile),
];

/// GET /mobile/profile — data diri karyawan (hanya baca, dikelola Superadmin).
MockResponse _profile(MockRequest r) {
  final user = r.user;
  final female = ['Siti Rahmawati', 'Dewi Lestari'].contains(user.name);
  return MockResponse.ok({
    'full_name': user.name,
    'nik': user.nik,
    'registration_number': user.registrationNumber,
    'id_card_number_masked': '3203 •••• •••• 0007',
    'gender': female ? 'Perempuan' : 'Laki-laki',
    'birth_place': 'Cianjur',
    'birth_date': '1990-01-12',
    'religion': 'Islam',
    'marital_status': 'Kawin',
    'phone': '0812-2345-6789',
    'whatsapp': null, // contoh data kosong → tampil "Belum diisi"
    'email': user.email,
    'address': 'Jl. Raya Cipanas No. 12, Kec. Cipanas, Kab. Cianjur, Jawa Barat',
    'educations': [
      {'level': 'SMA', 'institution': 'SMA Negeri 1 Cipanas', 'major': 'IPS', 'graduation_year': 2008},
      {'level': 'SMP', 'institution': 'SMP Negeri 2 Cipanas', 'major': null, 'graduation_year': 2005},
    ],
    'family': [
      {'name': 'Ujang Hermawan', 'relation': female ? 'Suami' : 'Istri', 'birth_date': '1988-03-21'},
      {'name': 'Rizky Hermawan', 'relation': 'Anak', 'birth_date': '2015-07-02'},
    ],
    'bank_accounts': [
      {'bank_name': 'Bank Mandiri', 'account_number_masked': '•••• •••• 4821', 'account_holder': user.name},
    ],
  });
}
