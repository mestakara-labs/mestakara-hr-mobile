/// Entity profil karyawan. Dart murni: tanpa JSON, tanpa UI.
///
/// Semua kolom boleh kosong: data dikelola Superadmin dan bisa belum
/// lengkap; layar menampilkan "Belum diisi".
library;

/// Data diri karyawan (GET /mobile/profile). Hanya baca.
class PersonalData {
  const PersonalData({
    this.fullName,
    this.nik,
    this.registrationNumber,
    this.idCardNumberMasked,
    this.gender,
    this.birthPlace,
    this.birthDate,
    this.religion,
    this.maritalStatus,
    this.phone,
    this.whatsapp,
    this.email,
    this.address,
    this.educations = const [],
    this.family = const [],
    this.bankAccounts = const [],
  });

  final String? fullName;
  final String? nik;
  final String? registrationNumber;
  final String? idCardNumberMasked; // sudah disamarkan oleh server
  final String? gender;
  final String? birthPlace;
  final DateTime? birthDate;
  final String? religion;
  final String? maritalStatus;

  final String? phone;
  final String? whatsapp;
  final String? email;
  final String? address;

  final List<Education> educations;
  final List<FamilyMember> family;
  final List<BankAccount> bankAccounts;
}

/// Satu riwayat pendidikan.
class Education {
  const Education({this.level, this.institution, this.major, this.graduationYear});

  final String? level;
  final String? institution;
  final String? major;
  final String? graduationYear;
}

/// Satu anggota keluarga.
class FamilyMember {
  const FamilyMember({this.name, this.relation, this.birthDate});

  final String? name;
  final String? relation;
  final DateTime? birthDate;
}

/// Satu rekening bank penerima upah.
class BankAccount {
  const BankAccount({this.bankName, this.accountNumberMasked, this.accountHolder});

  final String? bankName;
  final String? accountNumberMasked; // sudah disamarkan oleh server
  final String? accountHolder;
}

/// Isian form Ganti Kata Sandi (AUTH-12).
class PasswordChange {
  const PasswordChange({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmation,
  });

  final String currentPassword;
  final String newPassword;

  /// "Ulangi kata sandi baru" — harus sama dengan [newPassword].
  final String confirmation;
}
