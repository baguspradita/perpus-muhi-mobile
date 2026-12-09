import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/errors/error_handler.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/network/api_client.dart';
import '../../../domain/entities/user_entity.dart';

class ProfileRemoteDataSource {
  final ApiClient _apiClient;

  ProfileRemoteDataSource(this._apiClient);

  Future<UserEntity> show() async {
    try {
      final response = await _apiClient.get<UserEntity>(
        ApiConstants.profile,
        fromJsonT: _parseUser,
      );

      if (response.success && response.data != null) {
        return response.data!;
      }

      throw ServerException(
        response.message.isNotEmpty
            ? response.message
            : 'Failed to load profile',
      );
    } on DioException catch (e) {
      throw mapDioExceptionToAppException(e);
    }
  }

  Future<UserEntity> update({
    String? nama,
    String? noTelp,
    String? alamat,
  }) async {
    final body = <String, dynamic>{};
    if (nama != null) body['nama'] = nama;
    if (noTelp != null) body['no_telp'] = noTelp;
    if (alamat != null) body['alamat'] = alamat;

    try {
      final response = await _apiClient.put<UserEntity>(
        ApiConstants.profile,
        data: body,
        fromJsonT: _parseUser,
      );

      if (response.success && response.data != null) {
        return response.data!;
      }

      throw ServerException(
        response.message.isNotEmpty
            ? response.message
            : 'Failed to update profile',
      );
    } on DioException catch (e) {
      throw mapDioExceptionToAppException(e);
    }
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    try {
      final response = await _apiClient.put<void>(
        ApiConstants.profilePassword,
        data: {
          'current_password': currentPassword,
          'password': newPassword,
          'password_confirmation': newPasswordConfirmation,
        },
      );

      if (!response.success) {
        throw ServerException(
          response.message.isNotEmpty
              ? response.message
              : 'Failed to update password',
        );
      }
    } on DioException catch (e) {
      throw mapDioExceptionToAppException(e);
    }
  }

  UserEntity _parseUser(dynamic data) {
    if (data is Map<String, dynamic>) {
      return UserEntity.fromJson(data);
    }
    if (data is Map) {
      return UserEntity.fromJson(Map<String, dynamic>.from(data));
    }
    throw ServerException('Invalid profile response format');
  }
}
