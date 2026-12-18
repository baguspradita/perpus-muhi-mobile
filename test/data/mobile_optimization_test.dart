import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpus_mobile/core/constants/api_constants.dart';
import 'package:perpus_mobile/core/errors/exceptions.dart';
import 'package:perpus_mobile/core/errors/failures.dart';
import 'package:perpus_mobile/core/network/api_client.dart';
import 'package:perpus_mobile/core/services/local_storage_service.dart';
import 'package:perpus_mobile/data/datasources/auth_remote_datasource.dart';
import 'package:perpus_mobile/data/datasources/buku_remote_datasource.dart';
import 'package:perpus_mobile/data/datasources/notification_remote_datasource.dart';
import 'package:perpus_mobile/data/datasources/profile_remote_datasource.dart';
import 'package:perpus_mobile/data/repositories/auth_repository_impl.dart';
import 'package:perpus_mobile/data/repositories/buku_repository_impl.dart';
import 'package:perpus_mobile/data/repositories/notification_repository_impl.dart';
import 'package:perpus_mobile/domain/entities/buku_entity.dart';
import 'package:perpus_mobile/domain/entities/user_entity.dart';
import 'package:perpus_mobile/domain/repositories/buku_repository.dart';
import 'package:perpus_mobile/domain/usecases/buku_usecases.dart';
import 'package:perpus_mobile/presentation/providers/dashboard_buku_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(RequestOptions options);

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this._handler);

  final _AdapterHandler _handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  RequestOptions? get lastRequest => requests.isEmpty ? null : requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _CountingFakeSecureStorage extends FlutterSecureStorage {
  _CountingFakeSecureStorage({Map<String, String>? initialValues})
    : store = <String, String>{...?initialValues};

  final Map<String, String> store;
  bool throwOnWrite = false;
  int readCount = 0;
  int writeCount = 0;
  int deleteCount = 0;
  int deleteAllCount = 0;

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
    readCount += 1;
    return store[key];
  }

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
    writeCount += 1;
    if (throwOnWrite) {
      throw Exception('Simulated secure storage write failure');
    }
    if (value == null) {
      store.remove(key);
    } else {
      store[key] = value;
    }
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
    deleteCount += 1;
    store.remove(key);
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
    deleteAllCount += 1;
    store.clear();
  }
}

class _FakeBukuRepository implements BukuRepository {
  _FakeBukuRepository({
    required this.onGetRekomendasi,
    required this.onGetBukuBaru,
    required this.onGetBukuPopuler,
  });

  final Future<Either<Failure, List<BukuEntity>>> Function() onGetRekomendasi;
  final Future<Either<Failure, List<BukuEntity>>> Function() onGetBukuBaru;
  final Future<Either<Failure, List<BukuEntity>>> Function() onGetBukuPopuler;

  @override
  Future<Either<Failure, List<BukuEntity>>> getRekomendasiBuku() =>
      onGetRekomendasi();

  @override
  Future<Either<Failure, List<BukuEntity>>> getBukuBaru() => onGetBukuBaru();

  @override
  Future<Either<Failure, List<BukuEntity>>> getBukuPopuler() =>
      onGetBukuPopuler();

  @override
  Future<Either<Failure, List<BukuEntity>>> getAllBuku({
    String? search,
    int? kategoriId,
    int? lokasiId,
    int page = 1,
    int perPage = 20,
  }) => throw UnimplementedError();

  @override
  Future<Either<Failure, BukuEntity>> getBukuById(int id) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Map<String, dynamic>>> getFilters() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<BukuEntity>>> getRelatedBooks(int id) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, List<BukuEntity>>> getAssociatedBooks(int id) =>
      throw UnimplementedError();
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

({ApiClient apiClient, _StubHttpClientAdapter adapter}) _createTestClient(
  _AdapterHandler handler,
) {
  final adapter = _StubHttpClientAdapter(handler);
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      headers: <String, dynamic>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )..httpClientAdapter = adapter;
  return (apiClient: ApiClient(dio), adapter: adapter);
}

({ApiClient apiClient, _StubHttpClientAdapter adapter}) _createJsonClient(
  int statusCode,
  Map<String, dynamic> body,
) {
  return _createTestClient((_) async => _jsonResponse(body, statusCode));
}

({ApiClient apiClient, _StubHttpClientAdapter adapter}) _createDioErrorClient(
  DioExceptionType type,
) {
  return _createTestClient(
    (options) async => throw DioException(requestOptions: options, type: type),
  );
}

F _expectLeftFailure<F extends Failure, T>(Either<Failure, T> result) {
  expect(result.isLeft(), isTrue);
  final failure = result.fold<Failure>(
    (left) => left,
    (_) => fail('Expected Left<$F>, got Right'),
  );
  expect(failure, isA<F>());
  expect(failure.message, isNot(contains('DioException')));
  return failure as F;
}

Future<E> _expectAppException<E extends AppException>(
  Future<void> Function() action,
) async {
  try {
    await action();
    fail('Expected $E to be thrown');
  } on Object catch (error) {
    expect(error, isNot(isA<DioException>()));
    expect(error, isA<E>());
    return error as E;
  }
}

Map<String, dynamic> _sampleBookJson({required int id, required String judul}) {
  return <String, dynamic>{
    'id': id,
    'judul': judul,
    'penulis': 'Penulis $id',
    'penerbit': 'Penerbit $id',
    'tahun_terbit': 2024,
    'jumlah': 5,
  };
}

Map<String, dynamic> _sampleUserJson({String nama = 'Aisyah Putri'}) {
  return <String, dynamic>{
    'id': 12,
    'nama': nama,
    'email': 'aisyah@muhi.sch.id',
    'role': 'siswa',
    'no_telp': '081234567890',
    'alamat': 'Jl. Wates Km 5',
    'nisn': '0098765432',
    'jurusan': 'Rekayasa Perangkat Lunak',
    'jurusan_id': 3,
    'kelas': 11,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const timeoutMessage =
      'Connection timed out. Please check your internet connection.';

  group('LocalStorageService access_token in-memory cache', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test(
      'serves subsequent read(access_token) from memory without hitting platform storage',
      () async {
        final secureStorage = _CountingFakeSecureStorage(
          initialValues: <String, String>{
            'access_token': 'cached-token-v1',
            'refresh_token': 'refresh-1',
          },
        );
        final storage = LocalStorageService(secureStorage: secureStorage);

        expect(await storage.read('access_token'), 'cached-token-v1');
        expect(secureStorage.readCount, 1);

        // Mutate underlying storage to verify reads are served from memory.
        secureStorage.store['access_token'] = 'mutated-on-disk';

        expect(await storage.read('access_token'), 'cached-token-v1');
        expect(await storage.read('access_token'), 'cached-token-v1');
        expect(secureStorage.readCount, 1);

        // Non-access_token sensitive keys bypass the access_token cache.
        expect(await storage.read('refresh_token'), 'refresh-1');
        expect(await storage.read('refresh_token'), 'refresh-1');
        expect(secureStorage.readCount, 3);
      },
    );

    test(
      'caches null when access_token is absent and avoids repeat platform reads',
      () async {
        final secureStorage = _CountingFakeSecureStorage();
        final storage = LocalStorageService(secureStorage: secureStorage);

        expect(await storage.read('access_token'), isNull);
        expect(secureStorage.readCount, 1);

        expect(await storage.read('access_token'), isNull);
        expect(secureStorage.readCount, 1);
      },
    );

    test(
      'updates cached value on write and invalidates cache if write fails',
      () async {
        final secureStorage = _CountingFakeSecureStorage(
          initialValues: <String, String>{'access_token': 'token-v1'},
        );
        final storage = LocalStorageService(secureStorage: secureStorage);

        expect(await storage.read('access_token'), 'token-v1');
        expect(secureStorage.readCount, 1);

        await storage.write('access_token', 'token-v2');
        expect(secureStorage.writeCount, 1);
        expect(secureStorage.store['access_token'], 'token-v2');

        // Updated value is served from cache without an extra platform read.
        expect(await storage.read('access_token'), 'token-v2');
        expect(secureStorage.readCount, 1);

        // Cache is cleared before writing, so a failed write forces a fresh read.
        secureStorage.throwOnWrite = true;
        await expectLater(
          () => storage.write('access_token', 'token-v3'),
          throwsException,
        );
        expect(await storage.read('access_token'), 'token-v2');
        expect(secureStorage.readCount, 2);
      },
    );

    test('invalidates cached access_token on delete', () async {
      final secureStorage = _CountingFakeSecureStorage(
        initialValues: <String, String>{'access_token': 'token-v1'},
      );
      final storage = LocalStorageService(secureStorage: secureStorage);

      expect(await storage.read('access_token'), 'token-v1');
      expect(secureStorage.readCount, 1);

      await storage.delete('access_token');
      expect(secureStorage.deleteCount, 1);
      expect(secureStorage.store.containsKey('access_token'), isFalse);

      // Next read must hit platform storage instead of returning stale cache.
      expect(await storage.read('access_token'), isNull);
      expect(secureStorage.readCount, 2);
    });

    test('invalidates cached access_token on clear', () async {
      final secureStorage = _CountingFakeSecureStorage(
        initialValues: <String, String>{'access_token': 'token-v1'},
      );
      final storage = LocalStorageService(secureStorage: secureStorage);

      expect(await storage.read('access_token'), 'token-v1');
      expect(secureStorage.readCount, 1);

      await storage.clear();
      expect(secureStorage.deleteAllCount, 1);
      expect(secureStorage.store, isEmpty);

      // Next read must hit platform storage instead of returning stale cache.
      expect(await storage.read('access_token'), isNull);
      expect(secureStorage.readCount, 2);
    });
  });

  group('DashboardBukuNotifier parallel load and failure handling', () {
    test(
      'starts all three dashboard requests in parallel via Future.wait',
      () async {
        final startedCalls = <String>[];
        final rekomendasiCompleter =
            Completer<Either<Failure, List<BukuEntity>>>();
        final bukuBaruCompleter =
            Completer<Either<Failure, List<BukuEntity>>>();
        final bukuPopulerCompleter =
            Completer<Either<Failure, List<BukuEntity>>>();

        final repo = _FakeBukuRepository(
          onGetRekomendasi: () {
            startedCalls.add('rekomendasi');
            return rekomendasiCompleter.future;
          },
          onGetBukuBaru: () {
            startedCalls.add('bukuBaru');
            return bukuBaruCompleter.future;
          },
          onGetBukuPopuler: () {
            startedCalls.add('bukuPopuler');
            return bukuPopulerCompleter.future;
          },
        );

        final notifier = DashboardBukuNotifier(
          getRekomendasiBukuUseCase: GetRekomendasiBukuUseCase(repo),
          getBukuBaruUseCase: GetBukuBaruUseCase(repo),
          getBukuPopulerUseCase: GetBukuPopulerUseCase(repo),
        );
        addTearDown(notifier.dispose);

        final loadFuture = notifier.loadDashboardData();

        // All three calls must already be in-flight before any completes.
        expect(notifier.state.isLoading, isTrue);
        expect(startedCalls, const <String>[
          'rekomendasi',
          'bukuBaru',
          'bukuPopuler',
        ]);

        const recBook = BukuEntity(
          id: 1,
          judul: 'Rekomendasi',
          penulis: 'A',
          penerbit: 'P',
          tahunTerbit: 2024,
          jumlah: 2,
        );
        const newBook = BukuEntity(
          id: 2,
          judul: 'Baru',
          penulis: 'B',
          penerbit: 'P',
          tahunTerbit: 2025,
          jumlah: 3,
        );
        const popBook = BukuEntity(
          id: 3,
          judul: 'Populer',
          penulis: 'C',
          penerbit: 'P',
          tahunTerbit: 2023,
          jumlah: 4,
        );

        bukuPopulerCompleter.complete(const Right(<BukuEntity>[popBook]));
        bukuBaruCompleter.complete(const Right(<BukuEntity>[newBook]));
        rekomendasiCompleter.complete(const Right(<BukuEntity>[recBook]));

        await loadFuture;

        expect(notifier.state.isLoading, isFalse);
        expect(notifier.state.errorMessage, isEmpty);
        expect(notifier.state.rekomendasiBuku, const <BukuEntity>[recBook]);
        expect(notifier.state.bukuBaru, const <BukuEntity>[newBook]);
        expect(notifier.state.bukuPopuler, const <BukuEntity>[popBook]);
      },
    );

    test(
      'sets isLoading to false when /dashboard/buku-populer fails while other endpoints succeed',
      () async {
        final client = _createTestClient((options) async {
          if (options.path == ApiConstants.dashboardRekomendasi) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'data': <Map<String, dynamic>>[
                _sampleBookJson(id: 1, judul: 'Buku Rekomendasi'),
              ],
            }, 200);
          }
          if (options.path == ApiConstants.dashboardBukuBaru) {
            return _jsonResponse(<String, dynamic>{
              'success': true,
              'data': <Map<String, dynamic>>[
                _sampleBookJson(id: 2, judul: 'Buku Baru'),
              ],
            }, 200);
          }
          if (options.path == ApiConstants.dashboardBukuPopuler) {
            return _jsonResponse(<String, dynamic>{
              'success': false,
              'message': 'Gagal memuat buku populer',
            }, 500);
          }
          return _jsonResponse(<String, dynamic>{'message': 'Not found'}, 404);
        });

        final repo = BukuRepositoryImpl(
          remoteDataSource: BukuRemoteDataSource(client.apiClient),
        );
        final notifier = DashboardBukuNotifier(
          getRekomendasiBukuUseCase: GetRekomendasiBukuUseCase(repo),
          getBukuBaruUseCase: GetBukuBaruUseCase(repo),
          getBukuPopulerUseCase: GetBukuPopulerUseCase(repo),
        );
        addTearDown(notifier.dispose);

        await notifier.loadDashboardData();

        expect(notifier.state.isLoading, isFalse);
        expect(notifier.state.errorMessage, 'Gagal memuat buku populer');
        expect(notifier.state.rekomendasiBuku, hasLength(1));
        expect(notifier.state.bukuBaru, hasLength(1));
        expect(notifier.state.bukuPopuler, isEmpty);
        expect(
          client.adapter.requests.map((r) => r.path),
          containsAll(<String>[
            ApiConstants.dashboardRekomendasi,
            ApiConstants.dashboardBukuBaru,
            ApiConstants.dashboardBukuPopuler,
          ]),
        );
      },
    );

    test(
      'sets isLoading to false when all endpoints fail or throw unexpectedly',
      () async {
        final errorClient = _createDioErrorClient(
          DioExceptionType.connectionTimeout,
        );
        final errorRepo = BukuRepositoryImpl(
          remoteDataSource: BukuRemoteDataSource(errorClient.apiClient),
        );
        final errorNotifier = DashboardBukuNotifier(
          getRekomendasiBukuUseCase: GetRekomendasiBukuUseCase(errorRepo),
          getBukuBaruUseCase: GetBukuBaruUseCase(errorRepo),
          getBukuPopulerUseCase: GetBukuPopulerUseCase(errorRepo),
        );
        addTearDown(errorNotifier.dispose);

        await errorNotifier.loadDashboardData();

        expect(errorNotifier.state.isLoading, isFalse);
        expect(errorNotifier.state.errorMessage, timeoutMessage);

        final throwingRepo = _FakeBukuRepository(
          onGetRekomendasi: () async => const Right(<BukuEntity>[]),
          onGetBukuBaru: () async => throw StateError('Unexpected boom'),
          onGetBukuPopuler: () async => const Right(<BukuEntity>[]),
        );
        final throwingNotifier = DashboardBukuNotifier(
          getRekomendasiBukuUseCase: GetRekomendasiBukuUseCase(throwingRepo),
          getBukuBaruUseCase: GetBukuBaruUseCase(throwingRepo),
          getBukuPopulerUseCase: GetBukuPopulerUseCase(throwingRepo),
        );
        addTearDown(throwingNotifier.dispose);

        await throwingNotifier.loadDashboardData();

        expect(throwingNotifier.state.isLoading, isFalse);
        expect(
          throwingNotifier.state.errorMessage,
          contains('Unexpected boom'),
        );
      },
    );
  });

  group('ProfileRemoteDataSource fromJsonT and DioException mapping', () {
    test('show parses UserEntity via fromJsonT on HTTP 200', () async {
      final client = _createJsonClient(200, <String, dynamic>{
        'success': true,
        'message': 'OK',
        'data': _sampleUserJson(),
      });
      final dataSource = ProfileRemoteDataSource(client.apiClient);

      final user = await dataSource.show();

      expect(user, isA<UserEntity>());
      expect(user.id, 12);
      expect(user.nama, 'Aisyah Putri');
      expect(user.email, 'aisyah@muhi.sch.id');
      expect(user.role, 'siswa');
      expect(user.noTelp, '081234567890');
      expect(user.jurusanId, 3);
      expect(user.kelas, 11);
      expect(client.adapter.lastRequest?.method, 'GET');
      expect(client.adapter.lastRequest?.path, ApiConstants.profile);
    });

    test(
      'show throws ServerException when payload format is invalid or success is false',
      () async {
        final invalidClient = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'data': 'not-a-user-map',
        });
        final invalidException = await _expectAppException<ServerException>(
          ProfileRemoteDataSource(invalidClient.apiClient).show,
        );
        expect(invalidException.message, 'Invalid profile response format');

        final failedClient = _createJsonClient(200, <String, dynamic>{
          'success': false,
          'message': 'Profil tidak tersedia',
        });
        final failedException = await _expectAppException<ServerException>(
          ProfileRemoteDataSource(failedClient.apiClient).show,
        );
        expect(failedException.message, 'Profil tidak tersedia');
      },
    );

    test(
      'update sends only provided fields via PUT and parses UserEntity via fromJsonT',
      () async {
        final client = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'message': 'Updated',
          'data': <String, dynamic>{
            'user': _sampleUserJson(nama: 'Aisyah Updated'),
          },
        });
        final dataSource = ProfileRemoteDataSource(client.apiClient);

        final updated = await dataSource.update(
          nama: 'Aisyah Updated',
          noTelp: '0899999999',
        );

        expect(updated.nama, 'Aisyah Updated');
        expect(client.adapter.lastRequest?.method, 'PUT');
        expect(client.adapter.lastRequest?.path, ApiConstants.profile);
        expect(client.adapter.lastRequest?.data, <String, dynamic>{
          'nama': 'Aisyah Updated',
          'no_telp': '0899999999',
        });
      },
    );

    test(
      'show maps DioException responses and timeouts to AppException',
      () async {
        final unauthClient = _createJsonClient(401, <String, dynamic>{
          'message': 'Unauthenticated.',
        });
        final unauthEx = await _expectAppException<UnauthorizedException>(
          ProfileRemoteDataSource(unauthClient.apiClient).show,
        );
        expect(unauthEx.statusCode, 401);
        expect(unauthEx.message, 'Unauthenticated.');

        final notFoundClient = _createJsonClient(404, <String, dynamic>{
          'message': 'Profil tidak ditemukan',
        });
        final notFoundEx = await _expectAppException<NotFoundException>(
          ProfileRemoteDataSource(notFoundClient.apiClient).show,
        );
        expect(notFoundEx.statusCode, 404);

        final serverClient = _createJsonClient(500, <String, dynamic>{
          'message': 'Server error',
        });
        final serverEx = await _expectAppException<ServerException>(
          ProfileRemoteDataSource(serverClient.apiClient).show,
        );
        expect(serverEx.statusCode, 500);

        final timeoutClient = _createDioErrorClient(
          DioExceptionType.connectionTimeout,
        );
        final timeoutEx = await _expectAppException<NetworkException>(
          ProfileRemoteDataSource(timeoutClient.apiClient).show,
        );
        expect(timeoutEx.message, timeoutMessage);
      },
    );

    test('update maps HTTP 422 and receiveTimeout to AppException', () async {
      final validationClient = _createJsonClient(422, <String, dynamic>{
        'message': 'The given data was invalid.',
        'errors': <String, dynamic>{
          'nama': <String>['Nama wajib diisi.'],
        },
      });
      final validationEx = await _expectAppException<ValidationException>(
        () => ProfileRemoteDataSource(
          validationClient.apiClient,
        ).update(nama: ''),
      );
      expect(validationEx.statusCode, 422);
      expect(validationEx.errors['nama'], <String>['Nama wajib diisi.']);

      final timeoutClient = _createDioErrorClient(
        DioExceptionType.receiveTimeout,
      );
      final timeoutEx = await _expectAppException<NetworkException>(
        () => ProfileRemoteDataSource(
          timeoutClient.apiClient,
        ).update(nama: 'Aisyah'),
      );
      expect(timeoutEx.message, timeoutMessage);
    });
  });

  group('AuthRepositoryImpl logout error mapping', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test(
      'maps NetworkException on timeout to NetworkFailure and clears access_token',
      () async {
        final secureStorage = _CountingFakeSecureStorage();
        final localStorage = LocalStorageService(secureStorage: secureStorage);
        await localStorage.write('access_token', 'active-jwt-token');

        final client = _createDioErrorClient(
          DioExceptionType.connectionTimeout,
        );
        final repo = AuthRepositoryImpl(
          remoteDataSource: AuthRemoteDataSource(client.apiClient),
          localStorageService: localStorage,
        );

        final result = await repo.logout();

        final failure = _expectLeftFailure<NetworkFailure, void>(result);
        expect(failure.message, timeoutMessage);
        expect(client.adapter.lastRequest?.method, 'POST');
        expect(client.adapter.lastRequest?.path, ApiConstants.logout);
        expect(secureStorage.deleteCount, 1);
        expect(await localStorage.read('access_token'), isNull);
      },
    );

    test(
      'maps NetworkException on connectionError to NetworkFailure and clears access_token',
      () async {
        final secureStorage = _CountingFakeSecureStorage();
        final localStorage = LocalStorageService(secureStorage: secureStorage);
        await localStorage.write('access_token', 'active-jwt-token');

        final client = _createDioErrorClient(DioExceptionType.connectionError);
        final repo = AuthRepositoryImpl(
          remoteDataSource: AuthRemoteDataSource(client.apiClient),
          localStorageService: localStorage,
        );

        final result = await repo.logout();

        final failure = _expectLeftFailure<NetworkFailure, void>(result);
        expect(
          failure.message,
          'Cannot connect to server. Please check your internet connection.',
        );
        expect(await localStorage.read('access_token'), isNull);
      },
    );

    test(
      'treats HTTP 401 UnauthorizedException as Right(null) and clears access_token',
      () async {
        final secureStorage = _CountingFakeSecureStorage();
        final localStorage = LocalStorageService(secureStorage: secureStorage);
        await localStorage.write('access_token', 'expired-jwt-token');

        final client = _createJsonClient(401, <String, dynamic>{
          'message': 'Unauthenticated.',
        });
        final repo = AuthRepositoryImpl(
          remoteDataSource: AuthRemoteDataSource(client.apiClient),
          localStorageService: localStorage,
        );

        final result = await repo.logout();

        expect(result.isRight(), isTrue);
        expect(await localStorage.read('access_token'), isNull);
      },
    );
  });

  group('NotificationRepositoryImpl markAllAsRead request count', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test(
      'makes exactly 1 POST request and no extra GET /notifications request',
      () async {
        final secureStorage = _CountingFakeSecureStorage();
        final localStorage = LocalStorageService(secureStorage: secureStorage);
        final client = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'message': 'All notifications marked as read',
        });
        final repo = NotificationRepositoryImpl(
          remoteDataSource: NotificationRemoteDataSource(client.apiClient),
          localStorage: localStorage,
        );

        final result = await repo.markAllAsRead();

        expect(result.isRight(), isTrue);
        expect(client.adapter.requests, hasLength(1));
        expect(client.adapter.requests.single.method, 'POST');
        expect(
          client.adapter.requests.single.path,
          '${ApiConstants.notifications}/mark-all-read',
        );
        expect(
          client.adapter.requests.where((r) => r.method == 'GET'),
          isEmpty,
        );
        expect(secureStorage.readCount, 0);
        expect(secureStorage.writeCount, 0);
      },
    );

    test('ignores HTTP 404 with a single POST request', () async {
      final localStorage = LocalStorageService(
        secureStorage: _CountingFakeSecureStorage(),
      );
      final client = _createJsonClient(404, <String, dynamic>{
        'message': 'Not found',
      });
      final repo = NotificationRepositoryImpl(
        remoteDataSource: NotificationRemoteDataSource(client.apiClient),
        localStorage: localStorage,
      );

      final result = await repo.markAllAsRead();

      expect(result.isRight(), isTrue);
      expect(client.adapter.requests, hasLength(1));
      expect(client.adapter.requests.single.method, 'POST');
    });

    test(
      'maps HTTP 500 and timeout to Failure while making only 1 POST request',
      () async {
        final localStorage = LocalStorageService(
          secureStorage: _CountingFakeSecureStorage(),
        );
        final serverClient = _createJsonClient(500, <String, dynamic>{
          'message': 'Server error',
        });
        final serverRepo = NotificationRepositoryImpl(
          remoteDataSource: NotificationRemoteDataSource(
            serverClient.apiClient,
          ),
          localStorage: localStorage,
        );

        final serverResult = await serverRepo.markAllAsRead();
        final serverFailure = _expectLeftFailure<ServerFailure, void>(
          serverResult,
        );
        expect(serverFailure.statusCode, 500);
        expect(serverClient.adapter.requests, hasLength(1));
        expect(serverClient.adapter.requests.single.method, 'POST');

        final timeoutClient = _createDioErrorClient(
          DioExceptionType.connectionTimeout,
        );
        final timeoutRepo = NotificationRepositoryImpl(
          remoteDataSource: NotificationRemoteDataSource(
            timeoutClient.apiClient,
          ),
          localStorage: localStorage,
        );

        final timeoutResult = await timeoutRepo.markAllAsRead();
        final networkFailure = _expectLeftFailure<NetworkFailure, void>(
          timeoutResult,
        );
        expect(networkFailure.message, timeoutMessage);
        expect(timeoutClient.adapter.requests, hasLength(1));
        expect(timeoutClient.adapter.requests.single.method, 'POST');
      },
    );
  });
}
