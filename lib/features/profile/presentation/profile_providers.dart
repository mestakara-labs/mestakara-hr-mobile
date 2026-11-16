import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/result.dart';
import '../data/profile_repository_impl.dart';
import '../domain/profile_entities.dart';
import '../domain/usecases/change_password.dart';

/// State layar profil. Kegagalan muncul sebagai AsyncValue.error
/// berisi Failure (ditampilkan oleh AsyncView).

final personalDataProvider = FutureProvider<PersonalData>(
  (ref) async =>
      (await ref.watch(profileRepositoryProvider).personalData()).valueOrThrow,
);

/// Aksi profil.
final profileActionsProvider = Provider(ProfileActions.new);

class ProfileActions {
  ProfileActions(this._ref);

  final Ref _ref;

  /// Periksa isian lalu kirim (lihat [ChangePassword]). Tidak ada data
  /// layar yang perlu dimuat ulang setelahnya.
  Future<Result<void>> changePassword(PasswordChange input) =>
      ChangePassword(_ref.read(profileRepositoryProvider))(input);
}
