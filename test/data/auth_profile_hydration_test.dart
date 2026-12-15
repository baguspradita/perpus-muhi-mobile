import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perpus_mobile/core/network/api_client.dart';
import 'package:perpus_mobile/core/services/local_storage_service.dart';
import 'package:perpus_mobile/data/datasources/auth_remote_datasource.dart';
import 'package:perpus_mobile/data/repositories/auth_repository_impl.dart';
import 'package:perpus_mobile/domain/usecases/auth_usecases.dart';
import 'package:perpus_mobile/presentation/providers/auth_provider.dart';

class _StubAdapter implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) handler;

  _StubAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }
}

class _FakeSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.clear();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AuthNotifier buildNotifier(
    ResponseBody Function(RequestOptions options) handler,
    LocalStorageService storage,
  ) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api'));
    dio.httpClientAdapter = _StubAdapter(handler);
    final ds = AuthRemoteDataSource(ApiClient(dio));
    final repo = AuthRepositoryImpl(
      remoteDataSource: ds,
      localStorageService: storage,
    );
    return AuthNotifier(
      loginUseCase: LoginUseCase(repo),
      registerUseCase: RegisterUseCase(repo),
      logoutUseCase: LogoutUseCase(repo),
      getProfileUseCase: GetProfileUseCase(repo),
      localStorageService: storage,
    );
  }

  test('login hydrates user immediately from login payload even if /auth/me fails later', () async {
    final storage = LocalStorageService(secureStorage: _FakeSecureStorage());
    final notifier = buildNotifier((options) {
      if (options.path == '/auth/login') {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Login berhasil',
            'data': {
              'token': 'token-123',
              'user': {
                'id': 7,
                'nama': 'Ahmad Fauzi',
                'email': 'ahmad@muhi.sch.id',
                'role': 'siswa',
                'nisn': '0051234567',
                'kelas': '11',
                'jurusan_id': 2,
              },
            },
          }),
          200,
          headers: {'content-type': ['application/json']},
        );
      }
      return ResponseBody.fromString(
        jsonEncode({'success': false, 'message': 'Server busy'}),
        500,
        headers: {'content-type': ['application/json']},
      );
    }, storage);

    final ok = await notifier.login(email: 'ahmad@muhi.sch.id', password: 'secret');

    expect(ok, isTrue);
    expect(notifier.state.isAuthenticated, isTrue);
    expect(notifier.state.user, isNotNull);
    expect(notifier.state.user!.nama, 'Ahmad Fauzi');
    expect(notifier.state.user!.role, 'siswa');
    expect(notifier.state.user!.nisn, '0051234567');
  });

  test('login rejects staff user immediately and clears access_token', () async {
    final storage = LocalStorageService(secureStorage: _FakeSecureStorage());
    final notifier = buildNotifier((options) {
      return ResponseBody.fromString(
        jsonEncode({
          'success': true,
          'data': {
            'token': 'staff-token',
            'user': {
              'id': 1,
              'nama': 'Petugas Admin',
              'email': 'staff@muhi.sch.id',
              'role': 'petugas',
            },
          },
        }),
        200,
        headers: {'content-type': ['application/json']},
      );
    }, storage);

    final ok = await notifier.login(email: 'staff@muhi.sch.id', password: 'secret');

    expect(ok, isFalse);
    expect(notifier.state.isAuthenticated, isFalse);
    expect(notifier.state.user, isNull);
    expect(await storage.read('access_token'), isNull);
  });

  test('loadUserProfile resets authentication state on 401 unauthorized', () async {
    final storage = LocalStorageService(secureStorage: _FakeSecureStorage());
    await storage.write('access_token', 'expired-token');

    final notifier = buildNotifier((options) {
      return ResponseBody.fromString(
        jsonEncode({'message': 'Unauthenticated.'}),
        401,
        headers: {'content-type': ['application/json']},
      );
    }, storage);

    await notifier.loadUserProfile();

    expect(notifier.state.isAuthenticated, isFalse);
    expect(notifier.state.user, isNull);
    expect(await storage.read('access_token'), isNull);
  });
}
