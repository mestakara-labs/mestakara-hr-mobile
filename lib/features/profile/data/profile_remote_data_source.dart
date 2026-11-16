import 'package:dio/dio.dart';

import '../../../core/local_db.dart';
import '../domain/profile_entities.dart';
import 'profile_mapper.dart';

/// Panggilan API profil karyawan.
///
/// Boleh melempar exception (DioException, error parsing); semuanya
/// diterjemahkan menjadi Failure oleh [ProfileRepositoryImpl].
class ProfileRemoteDataSource {
  const ProfileRemoteDataSource(this._dio);

  final Dio _dio;

  /// GET /mobile/profile — disimpan di HP agar tetap bisa dibuka offline.
  /// Yang disimpan JSON mentah, jadi cache lama tetap terbaca oleh mapper.
  Future<PersonalData> personalData() async {
    final json = await cachedFetch('profile', () async {
      final res = await _dio.get('/mobile/profile');
      return res.data['data'];
    });
    return personalDataFromJson(Map<String, dynamic>.from(json));
  }

  /// POST /mobile/change-password (AUTH-12).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _dio.post(
      '/mobile/change-password',
      data: passwordChangeToFields(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }
}
