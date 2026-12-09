import 'package:dartz/dartz.dart';

import '../../../../core/errors/error_handler.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../domain/entities/notification_entity.dart';
import '../../../domain/repositories/notification_repository.dart';
import '../datasources/notification_remote_datasource.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationRemoteDataSource _remoteDataSource;
  final LocalStorageService _localStorage;

  static const String _readNotificationsKey = 'read_notification_ids';

  NotificationRepositoryImpl({
    required NotificationRemoteDataSource remoteDataSource,
    required LocalStorageService localStorage,
  })  : _remoteDataSource = remoteDataSource,
        _localStorage = localStorage;

  Future<Set<String>> _getReadNotificationIds() async {
    final jsonString = await _localStorage.read(_readNotificationsKey);
    if (jsonString == null || jsonString.isEmpty) return <String>{};
    try {
      final ids = jsonString
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toSet();
      return ids;
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> _saveReadNotificationIds(Set<String> ids) async {
    final jsonString = ids.join(',');
    await _localStorage.write(_readNotificationsKey, jsonString);
  }

  @override
  Future<Either<Failure, NotificationResponse>> getNotifications({
    int page = 1,
    int perPage = 20,
    bool unreadOnly = false,
  }) async {
    try {
      final response = await _remoteDataSource.getNotifications(
        page: page,
        perPage: perPage,
        unreadOnly: unreadOnly,
      );

      final readIds = await _getReadNotificationIds();

      final mergedData = response.data.map((notification) {
        if (readIds.contains(notification.id)) {
          return notification.copyWith(isRead: true);
        }
        return notification;
      }).toList();

      final filteredData = unreadOnly
          ? mergedData.where((n) => !n.isRead).toList()
          : mergedData;

      return Right(
        NotificationResponse(
          data: filteredData,
          meta: NotificationMeta(
            currentPage: response.meta.currentPage,
            lastPage: response.meta.lastPage,
            perPage: response.meta.perPage,
            total: filteredData.length,
          ),
        ),
      );
    } on AppException catch (e) {
      return Left(mapExceptionToFailure(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAsRead(String id) async {
    try {
      await _remoteDataSource.markAsRead(id);

      final readIds = await _getReadNotificationIds();
      readIds.add(id);
      await _saveReadNotificationIds(readIds);

      return const Right(null);
    } on AppException catch (e) {
      return Left(mapExceptionToFailure(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markAllAsRead() async {
    try {
      await _remoteDataSource.markAllAsRead();
      return const Right(null);
    } on AppException catch (e) {
      return Left(mapExceptionToFailure(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> getUnreadCount() async {
    try {
      final count = await _remoteDataSource.getUnreadCount();
      return Right(count);
    } on AppException catch (e) {
      return Left(mapExceptionToFailure(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}