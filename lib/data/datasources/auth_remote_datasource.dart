import 'package:dio/dio.dart';

import '../../core/errors/error_handler.dart';
import '../../core/errors/exceptions.dart';
import '../../core/network/api_client.dart';
import '../../domain/entities/auth_token_entity.dart';
import '../../domain/entities/user_entity.dart';

class AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSource(this._apiClient);

  Future<AuthTokenEntity> _handleAuthResponse(String path, Map<String, dynamic> data) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(validateStatus: (s) => s != null && s < 500),
      );

      final body = response.data;
      if (body == null) throw ServerException('Empty response from server');

      final success = body['success'] as bool? ?? false;
      if (!success) {
        final errors = body['errors'] as Map<String, dynamic>?;
        if (errors != null && errors.isNotEmpty) {
          throw ValidationException(
            body['message'] as String? ?? 'Validation Error',
            errors: errors,
            statusCode: response.statusCode,
          );
        }
        throw ServerException(body['message'] as String? ?? 'Failed');
      }

      final responseData = body['data'] as Map<String, dynamic>?;
      if (responseData == null) throw ServerException('Data not found');

      final rawUser = responseData['user'];
      final parsedUser = rawUser is Map<String, dynamic>
          ? UserEntity.fromJson({'user': rawUser})
          : null;

      return AuthTokenEntity(
        accessToken: responseData['token'] as String? ?? '',
        tokenType: 'bearer',
        expiresIn: 3600,
        user: parsedUser,
      );
    } on ServerException {
      rethrow;
    } on ValidationException {
      rethrow;
    } catch (e) {
      if (e is DioException) {
        final serverMessage = e.response?.data is Map ? e.response?.data['message'] as String? : null;
        throw ServerException(serverMessage ?? 'Connection to server failed (${e.message ?? e.type.name})');
      }
      throw ServerException(e.toString());
    }
  }

  Future<AuthTokenEntity> register({
    required String nama,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String noTelp,
    required String alamat,
    required String role,
    String? nisn,
    String? jurusanId,
    String? kelas,
    String? nip,
    String? mapel,
  }) async {
    final formData = <String, dynamic>{
      'nama': nama,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'no_telp': noTelp,
      'alamat': alamat,
      'role': role,
    };

    if (role == 'siswa') {
      formData['nisn'] = nisn;
      formData['jurusan_id'] = jurusanId;
      formData['kelas'] = kelas;
    } else {
      formData['nip'] = nip;
      formData['mapel'] = mapel;
    }

    return _handleAuthResponse('/auth/register', formData);
  }

  Future<AuthTokenEntity> login({
    required String email,
    required String password,
  }) async {
    return _handleAuthResponse('/auth/login', {
      'email': email,
      'password': password,
    });
  }

  Future<void> logout() async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/logout',
      );

      final body = response.data;
      if (body == null) throw ServerException('Empty response from server');

      final success = body['success'] as bool? ?? false;
      if (!success) throw ServerException(body['message'] as String? ?? 'Failed');
    } on ServerException {
      rethrow;
    } on DioException catch (e) {
      throw mapDioExceptionToAppException(e);
    }
  }

  Future<UserEntity?> getCurrentUser() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>('/auth/me');
      final body = response.data;

      if (body == null) {
        return null;
      }

      // Check success - handle both bool and string
      final success = body['success'];
      final isSuccess = success == true || success == 'true';
      if (!isSuccess) {
        return null;
      }

      // Extract user data from various possible formats
      final Map<String, dynamic>? userData = _extractUserData(body);

      if (userData == null) {
        // Fallback: try to parse body directly if it has user-like fields
        if (body.containsKey('id') || body.containsKey('nama') || body.containsKey('email') || body.containsKey('name') || body.containsKey('role')) {
          return UserEntity.fromJson({'user': body});
        }
        return null;
      }

      return UserEntity.fromJson({'user': userData});
    } on DioException catch (e) {
      throw mapDioExceptionToAppException(e);
    }
  }

  Map<String, dynamic>? _extractUserData(Map<String, dynamic> body) {
    // Try multiple nested paths in order of likelihood
    
    // 1. data.user
    final data = body['data'];
    if (data is Map<String, dynamic>) {
      final user = data['user'];
      if (user is Map<String, dynamic>) {
        return user;
      }

      // Format 2: data has user fields directly
      if (data.containsKey('id') || data.containsKey('nama') || data.containsKey('email') || data.containsKey('name') || data.containsKey('role')) {
        return data;
      }

      // 2. data.data (double nested)
      final nestedData = data['data'];
      if (nestedData is Map<String, dynamic>) {
        if (nestedData.containsKey('id') || nestedData.containsKey('nama') || nestedData.containsKey('email') || nestedData.containsKey('name') || nestedData.containsKey('role')) {
          return nestedData;
        }
      }
    }

    // 3. user at root
    final rootUser = body['user'];
    if (rootUser is Map<String, dynamic>) {
      return rootUser;
    }

    // 4. Check if body itself has user fields
    if (body.containsKey('id') || body.containsKey('nama') || body.containsKey('email') || body.containsKey('name') || body.containsKey('role')) {
      return body;
    }

    // 5. Check data.user.data (triple nested)
    if (data is Map<String, dynamic>) {
      final userData = data['user'];
      if (userData is Map<String, dynamic>) {
        final deepData = userData['data'];
        if (deepData is Map<String, dynamic>) {
          if (deepData.containsKey('id') || deepData.containsKey('nama') || deepData.containsKey('email') || deepData.containsKey('name')) {
            return deepData;
          }
        }
      }
    }

    // 6. Try data.data.user
    if (data is Map<String, dynamic>) {
      final dataData = data['data'];
      if (dataData is Map<String, dynamic>) {
        final user = dataData['user'];
        if (user is Map<String, dynamic>) {
          return user;
        }
      }
    }

    return null;
  }
}
