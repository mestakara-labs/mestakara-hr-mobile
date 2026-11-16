import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/local_db.dart';

/// Pasangan label–nilai untuk ditampilkan di layar Data Diri.
typedef Field = ({String label, String? value});

/// Data diri karyawan (GET /mobile/profile). Hanya baca.
class PersonalData {
  const PersonalData(this.json);

  /// JSON mentah dari server — dibaca lewat getter di bawah.
  final Map<String, dynamic> json;

  String? _s(String key) => json[key]?.toString();

  List<Field> get identity => [
    (label: 'Nama Lengkap', value: _s('full_name')),
    (label: 'NIK Karyawan', value: _s('nik')),
    (label: 'No. Registrasi', value: _s('registration_number')),
    (label: 'No. KTP', value: _s('id_card_number_masked')),
    (label: 'Jenis Kelamin', value: _s('gender')),
    (label: 'Tempat, Tanggal Lahir', value: _birth()),
    (label: 'Agama', value: _s('religion')),
    (label: 'Status Perkawinan', value: _s('marital_status')),
  ];

  List<Field> get contact => [
    (label: 'No. Telepon', value: _s('phone')),
    (label: 'No. WhatsApp', value: _s('whatsapp')),
    (label: 'Email', value: _s('email')),
    (label: 'Alamat', value: _s('address')),
  ];

  /// Satu daftar field per riwayat pendidikan.
  List<List<Field>> get educations => _list('educations', (e) => [
    (label: 'Jenjang', value: e['level']?.toString()),
    (label: 'Sekolah / Kampus', value: e['institution']?.toString()),
    (label: 'Jurusan', value: e['major']?.toString()),
    (label: 'Tahun Lulus', value: e['graduation_year']?.toString()),
  ]);

  List<List<Field>> get family => _list('family', (e) => [
    (label: 'Nama', value: e['name']?.toString()),
    (label: 'Hubungan', value: e['relation']?.toString()),
    (label: 'Tanggal Lahir', value: _date(e['birth_date'])),
  ]);

  List<List<Field>> get bankAccounts => _list('bank_accounts', (e) => [
    (label: 'Bank', value: e['bank_name']?.toString()),
    (label: 'No. Rekening', value: e['account_number_masked']?.toString()),
    (label: 'Atas Nama', value: e['account_holder']?.toString()),
  ]);

  String? _birth() {
    final date = _date(json['birth_date']);
    if (date == null) return _s('birth_place');
    return '${_s('birth_place') ?? '-'}, $date';
  }

  static String? _date(dynamic v) {
    final d = parseDate(v);
    return d == null ? null : Fmt.date(d);
  }

  List<List<Field>> _list(String key, List<Field> Function(Map e) map) =>
      (json[key] as List? ?? []).map((e) => map(e as Map)).toList();
}

class ProfileApi {
  /// GET /mobile/profile — disimpan di HP agar tetap bisa dibuka offline.
  static Future<PersonalData> personalData() async {
    final json = await cachedFetch('profile', () async {
      final res = await Api.dio.get('/mobile/profile');
      return res.data['data'];
    });
    return PersonalData(Map<String, dynamic>.from(json));
  }
}

final personalDataProvider = FutureProvider<PersonalData>((ref) => ProfileApi.personalData());
