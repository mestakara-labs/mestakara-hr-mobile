import '../../../core/formatters.dart';
import '../domain/profile_entities.dart';

/// JSON API → entity profil. Satu-satunya tempat nama kolom API dikenal.
///
/// Nilai apa pun (angka, teks) dibaca sebagai teks; null tetap null agar
/// layar bisa menampilkan "Belum diisi".

PersonalData personalDataFromJson(Map<String, dynamic> j) => PersonalData(
  fullName: _s(j['full_name']),
  nik: _s(j['nik']),
  registrationNumber: _s(j['registration_number']),
  idCardNumberMasked: _s(j['id_card_number_masked']),
  gender: _s(j['gender']),
  birthPlace: _s(j['birth_place']),
  birthDate: parseDate(j['birth_date']),
  religion: _s(j['religion']),
  maritalStatus: _s(j['marital_status']),
  phone: _s(j['phone']),
  whatsapp: _s(j['whatsapp']),
  email: _s(j['email']),
  address: _s(j['address']),
  educations: _list(j['educations'], educationFromJson),
  family: _list(j['family'], familyMemberFromJson),
  bankAccounts: _list(j['bank_accounts'], bankAccountFromJson),
);

Education educationFromJson(Map<String, dynamic> j) => Education(
  level: _s(j['level']),
  institution: _s(j['institution']),
  major: _s(j['major']),
  graduationYear: _s(j['graduation_year']),
);

FamilyMember familyMemberFromJson(Map<String, dynamic> j) => FamilyMember(
  name: _s(j['name']),
  relation: _s(j['relation']),
  birthDate: parseDate(j['birth_date']),
);

BankAccount bankAccountFromJson(Map<String, dynamic> j) => BankAccount(
  bankName: _s(j['bank_name']),
  accountNumberMasked: _s(j['account_number_masked']),
  accountHolder: _s(j['account_holder']),
);

/// Isian form → body JSON POST /mobile/change-password.
Map<String, dynamic> passwordChangeToFields({
  required String currentPassword,
  required String newPassword,
}) => {
  'current_password': currentPassword,
  'new_password': newPassword,
  'new_password_confirmation': newPassword,
};

String? _s(dynamic v) => v?.toString();

List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) map) =>
    (v as List? ?? [])
        .map((e) => map(Map<String, dynamic>.from(e as Map)))
        .toList();
