import 'dart:convert';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpus_mobile/core/constants/api_constants.dart';
import 'package:perpus_mobile/core/errors/exceptions.dart';
import 'package:perpus_mobile/core/errors/failures.dart';
import 'package:perpus_mobile/core/network/api_client.dart';
import 'package:perpus_mobile/data/datasources/auth_remote_datasource.dart';
import 'package:perpus_mobile/data/datasources/buku_remote_datasource.dart';
import 'package:perpus_mobile/data/datasources/peminjaman_remote_datasource.dart';
import 'package:perpus_mobile/data/repositories/buku_repository_impl.dart';
import 'package:perpus_mobile/data/repositories/peminjaman_repository_impl.dart';
import 'package:perpus_mobile/domain/entities/buku_entity.dart';
import 'package:perpus_mobile/domain/entities/peminjaman_entity.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(RequestOptions options);

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this._handler);

  final _AdapterHandler _handler;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    lastRequest = options;
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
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

PeminjamanRepositoryImpl _peminjamanRepo(ApiClient apiClient) {
  return PeminjamanRepositoryImpl(
    remoteDataSource: PeminjamanRemoteDataSource(apiClient),
  );
}

BukuRepositoryImpl _bukuRepo(ApiClient apiClient) {
  return BukuRepositoryImpl(remoteDataSource: BukuRemoteDataSource(apiClient));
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

void main() {
  const timeoutMessage =
      'Connection timed out. Please check your internet connection.';

  group('PeminjamanRepositoryImpl error mapping', () {
    test(
      'createPeminjaman maps HTTP 400 max active loans message to ServerFailure',
      () async {
        const backendMessage =
            'Peminjaman gagal! Siswa sudah mencapai batas maksimum 3 peminjaman aktif.';
        final client = _createJsonClient(400, <String, dynamic>{
          'success': false,
          'message': backendMessage,
        });
        final repo = _peminjamanRepo(client.apiClient);

        final result = await repo.createPeminjaman(
          userId: 1,
          bukuIds: const <int>[10],
          tglPinjam: '2026-12-07',
          tglJatuhTempo: '2026-12-14',
        );

        final failure = _expectLeftFailure<ServerFailure, void>(result);
        expect(failure.statusCode, 400);
        expect(failure.message, backendMessage);
        expect(client.adapter.lastRequest?.method, 'POST');
        expect(client.adapter.lastRequest?.path, ApiConstants.peminjaman);
      },
    );

    test(
      'createPeminjaman maps HTTP 400 inactive student message to ServerFailure',
      () async {
        const backendMessage = 'Siswa tidak aktif';
        final client = _createJsonClient(400, <String, dynamic>{
          'success': false,
          'message': backendMessage,
        });
        final repo = _peminjamanRepo(client.apiClient);

        final result = await repo.createPeminjaman(
          userId: 2,
          bukuIds: const <int>[11],
          tglPinjam: '2026-12-07',
          tglJatuhTempo: '2026-12-14',
        );

        final failure = _expectLeftFailure<ServerFailure, void>(result);
        expect(failure.statusCode, 400);
        expect(failure.message, backendMessage);
      },
    );

    test(
      'createPeminjaman maps HTTP 422 validation errors to ValidationFailure',
      () async {
        final client = _createJsonClient(422, <String, dynamic>{
          'message': 'The given data was invalid.',
          'errors': <String, dynamic>{
            'buku_id': <String>['Stok buku tidak mencukupi.'],
            'tgl_jatuh_tempo': <String>[
              'Tanggal jatuh tempo harus setelah tanggal pinjam.',
            ],
          },
        });
        final repo = _peminjamanRepo(client.apiClient);

        final result = await repo.createPeminjaman(
          userId: 1,
          bukuIds: const <int>[10],
          tglPinjam: '2026-12-07',
          tglJatuhTempo: '2026-12-06',
        );

        final failure = _expectLeftFailure<ValidationFailure, void>(result);
        expect(failure.statusCode, 422);
        expect(failure.errors['buku_id'], <String>[
          'Stok buku tidak mencukupi.',
        ]);
        expect(
          failure.message,
          contains('buku_id: Stok buku tidak mencukupi.'),
        );
        expect(
          failure.message,
          contains(
            'tgl_jatuh_tempo: Tanggal jatuh tempo harus setelah tanggal pinjam.',
          ),
        );
      },
    );

    test('getPeminjamanById maps HTTP 404 to NotFoundFailure', () async {
      const backendMessage = 'Data peminjaman tidak ditemukan';
      final client = _createJsonClient(404, <String, dynamic>{
        'message': backendMessage,
      });
      final repo = _peminjamanRepo(client.apiClient);

      final result = await repo.getPeminjamanById(999);

      final failure = _expectLeftFailure<NotFoundFailure, PeminjamanEntity>(
        result,
      );
      expect(failure.statusCode, 404);
      expect(failure.message, backendMessage);
      expect(client.adapter.lastRequest?.method, 'GET');
      expect(
        client.adapter.lastRequest?.path,
        '${ApiConstants.peminjaman}/999',
      );
    });

    test(
      'kembaliPeminjaman maps connectionTimeout to NetworkFailure',
      () async {
        final client = _createDioErrorClient(
          DioExceptionType.connectionTimeout,
        );
        final repo = _peminjamanRepo(client.apiClient);

        final result = await repo.kembaliPeminjaman(42);

        final failure = _expectLeftFailure<NetworkFailure, void>(result);
        expect(failure.message, timeoutMessage);
        expect(client.adapter.lastRequest?.method, 'POST');
        expect(
          client.adapter.lastRequest?.path,
          '${ApiConstants.peminjaman}/42/kembali',
        );
      },
    );

    test(
      'createPeminjaman and getPeminjamanById succeed on valid HTTP responses',
      () async {
        final createClient = _createJsonClient(201, <String, dynamic>{
          'success': true,
          'message': 'Peminjaman berhasil dibuat',
        });
        final createResult = await _peminjamanRepo(createClient.apiClient)
            .createPeminjaman(
              userId: 1,
              bukuIds: const <int>[10],
              tglPinjam: '2026-12-07',
              tglJatuhTempo: '2026-12-14',
            );
        expect(createResult.isRight(), isTrue);

        final detailClient = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'data': <String, dynamic>{
            'id': 7,
            'user_id': 1,
            'tgl_pinjam': '2026-12-07',
            'tgl_jatuh_tempo': '2026-12-14',
            'status': 'dipinjam',
          },
        });
        final detailResult = await _peminjamanRepo(
          detailClient.apiClient,
        ).getPeminjamanById(7);
        expect(detailResult.isRight(), isTrue);
        final entity = detailResult.getOrElse(
          () => fail('Expected Right<PeminjamanEntity>'),
        );
        expect(entity.id, 7);
        expect(entity.status, 'dipinjam');
      },
    );
  });

  group('BukuRepositoryImpl error mapping', () {
    test('getAllBuku maps HTTP 404 to NotFoundFailure', () async {
      final client = _createJsonClient(404, <String, dynamic>{
        'message': 'Katalog buku tidak ditemukan',
      });

      final result = await _bukuRepo(
        client.apiClient,
      ).getAllBuku(search: 'fiqih');

      final failure = _expectLeftFailure<NotFoundFailure, List<BukuEntity>>(
        result,
      );
      expect(failure.statusCode, 404);
      expect(failure.message, 'Katalog buku tidak ditemukan');
      expect(client.adapter.lastRequest?.path, ApiConstants.buku);
    });

    test('getAllBuku maps HTTP 500 to ServerFailure', () async {
      final client = _createJsonClient(500, <String, dynamic>{
        'message': 'Internal server error',
      });

      final result = await _bukuRepo(client.apiClient).getAllBuku();

      final failure = _expectLeftFailure<ServerFailure, List<BukuEntity>>(
        result,
      );
      expect(failure.statusCode, 500);
      expect(failure.message, 'Internal server error');
    });

    test('getAllBuku maps connectionTimeout to NetworkFailure', () async {
      final client = _createDioErrorClient(DioExceptionType.connectionTimeout);

      final result = await _bukuRepo(client.apiClient).getAllBuku();

      final failure = _expectLeftFailure<NetworkFailure, List<BukuEntity>>(
        result,
      );
      expect(failure.message, timeoutMessage);
    });

    test('getBukuById maps HTTP 404 to NotFoundFailure', () async {
      final client = _createJsonClient(404, <String, dynamic>{
        'message': 'Buku tidak ditemukan',
      });

      final result = await _bukuRepo(client.apiClient).getBukuById(15);

      final failure = _expectLeftFailure<NotFoundFailure, BukuEntity>(result);
      expect(failure.statusCode, 404);
      expect(failure.message, 'Buku tidak ditemukan');
      expect(client.adapter.lastRequest?.path, '${ApiConstants.buku}/15');
    });

    test('getBukuById maps HTTP 500 to ServerFailure', () async {
      final client = _createJsonClient(500, <String, dynamic>{
        'message': 'Gagal memuat detail buku',
      });

      final result = await _bukuRepo(client.apiClient).getBukuById(15);

      final failure = _expectLeftFailure<ServerFailure, BukuEntity>(result);
      expect(failure.statusCode, 500);
      expect(failure.message, 'Gagal memuat detail buku');
    });

    test('getBukuById maps receiveTimeout to NetworkFailure', () async {
      final client = _createDioErrorClient(DioExceptionType.receiveTimeout);

      final result = await _bukuRepo(client.apiClient).getBukuById(15);

      final failure = _expectLeftFailure<NetworkFailure, BukuEntity>(result);
      expect(failure.message, timeoutMessage);
    });

    test(
      'getRelatedBooks via getBukuRelated maps HTTP 404 to NotFoundFailure',
      () async {
        final client = _createJsonClient(404, <String, dynamic>{
          'message': 'Buku terkait tidak ditemukan',
        });

        final result = await _bukuRepo(client.apiClient).getRelatedBooks(15);

        final failure = _expectLeftFailure<NotFoundFailure, List<BukuEntity>>(
          result,
        );
        expect(failure.statusCode, 404);
        expect(failure.message, 'Buku terkait tidak ditemukan');
        expect(client.adapter.lastRequest?.path, '/buku/15/related');
      },
    );

    test(
      'getRelatedBooks via getBukuRelated maps HTTP 500 to ServerFailure',
      () async {
        final client = _createJsonClient(500, <String, dynamic>{
          'message': 'Server gagal memproses buku terkait',
        });

        final result = await _bukuRepo(client.apiClient).getRelatedBooks(15);

        final failure = _expectLeftFailure<ServerFailure, List<BukuEntity>>(
          result,
        );
        expect(failure.statusCode, 500);
        expect(failure.message, 'Server gagal memproses buku terkait');
      },
    );

    test(
      'getRelatedBooks via getBukuRelated maps sendTimeout to NetworkFailure',
      () async {
        final client = _createDioErrorClient(DioExceptionType.sendTimeout);

        final result = await _bukuRepo(client.apiClient).getRelatedBooks(15);

        final failure = _expectLeftFailure<NetworkFailure, List<BukuEntity>>(
          result,
        );
        expect(failure.message, timeoutMessage);
      },
    );

    test(
      'getAllBuku, getBukuById, and getRelatedBooks return Right on HTTP 200',
      () async {
        final bookJson = <String, dynamic>{
          'id': 15,
          'judul': 'Laskar Pelangi',
          'penulis': 'Andrea Hirata',
          'penerbit': 'Bentang Pustaka',
          'tahun_terbit': 2005,
          'jumlah': 3,
        };

        final listClient = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'data': <Map<String, dynamic>>[bookJson],
        });
        final listResult = await _bukuRepo(listClient.apiClient).getAllBuku();
        expect(listResult.isRight(), isTrue);
        expect(
          listResult.getOrElse(() => fail('Expected list')).single.judul,
          'Laskar Pelangi',
        );

        final detailClient = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'data': bookJson,
        });
        final detailResult = await _bukuRepo(
          detailClient.apiClient,
        ).getBukuById(15);
        expect(detailResult.isRight(), isTrue);
        expect(detailResult.getOrElse(() => fail('Expected book')).id, 15);

        final relatedClient = _createJsonClient(200, <String, dynamic>{
          'success': true,
          'data': <Map<String, dynamic>>[bookJson],
        });
        final relatedResult = await _bukuRepo(
          relatedClient.apiClient,
        ).getRelatedBooks(15);
        expect(relatedResult.isRight(), isTrue);
        expect(
          relatedResult.getOrElse(() => fail('Expected related')).length,
          1,
        );
      },
    );
  });

  group('AuthRemoteDataSource error mapping', () {
    test(
      'logout throws UnauthorizedException instead of DioException on HTTP 401',
      () async {
        final client = _createJsonClient(401, <String, dynamic>{
          'message': 'Unauthenticated.',
        });
        final dataSource = AuthRemoteDataSource(client.apiClient);

        final exception = await _expectAppException<UnauthorizedException>(
          dataSource.logout,
        );
        expect(exception.statusCode, 401);
        expect(exception.message, 'Unauthenticated.');
        expect(client.adapter.lastRequest?.method, 'POST');
        expect(client.adapter.lastRequest?.path, ApiConstants.logout);
      },
    );

    test(
      'logout throws NetworkException instead of DioException on connectionTimeout',
      () async {
        final client = _createDioErrorClient(
          DioExceptionType.connectionTimeout,
        );
        final dataSource = AuthRemoteDataSource(client.apiClient);

        final exception = await _expectAppException<NetworkException>(
          dataSource.logout,
        );
        expect(exception.message, timeoutMessage);
      },
    );

    test(
      'getCurrentUser throws UnauthorizedException instead of DioException on HTTP 401',
      () async {
        final client = _createJsonClient(401, <String, dynamic>{
          'message': 'Token sudah kedaluwarsa',
        });
        final dataSource = AuthRemoteDataSource(client.apiClient);

        final exception = await _expectAppException<UnauthorizedException>(
          dataSource.getCurrentUser,
        );
        expect(exception.statusCode, 401);
        expect(exception.message, 'Token sudah kedaluwarsa');
        expect(client.adapter.lastRequest?.method, 'GET');
        expect(client.adapter.lastRequest?.path, ApiConstants.me);
      },
    );

    test(
      'getCurrentUser throws NetworkException instead of DioException on timeout',
      () async {
        final client = _createDioErrorClient(DioExceptionType.receiveTimeout);
        final dataSource = AuthRemoteDataSource(client.apiClient);

        final exception = await _expectAppException<NetworkException>(
          dataSource.getCurrentUser,
        );
        expect(exception.message, timeoutMessage);
      },
    );

    test('logout and getCurrentUser succeed on HTTP 200', () async {
      final logoutClient = _createJsonClient(200, <String, dynamic>{
        'success': true,
        'message': 'Logged out',
      });
      await AuthRemoteDataSource(logoutClient.apiClient).logout();

      final meClient = _createJsonClient(200, <String, dynamic>{
        'success': true,
        'data': <String, dynamic>{
          'user': <String, dynamic>{
            'id': 1,
            'nama': 'Siti Aminah',
            'email': 'siti@muhi.sch.id',
            'role': 'siswa',
          },
        },
      });
      final user = await AuthRemoteDataSource(
        meClient.apiClient,
      ).getCurrentUser();
      expect(user, isNotNull);
      expect(user!.nama, 'Siti Aminah');
      expect(user.role, 'siswa');
    });
  });
}
