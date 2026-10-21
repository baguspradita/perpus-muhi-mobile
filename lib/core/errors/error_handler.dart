import 'package:dio/dio.dart';

import 'exceptions.dart';
import 'failures.dart';

Failure mapExceptionToFailure(AppException exception) {
  if (exception is ServerException) {
    return ServerFailure(exception.message, statusCode: exception.statusCode);
  } else if (exception is NetworkException) {
    return NetworkFailure(exception.message);
  } else if (exception is UnauthorizedException) {
    return UnauthorizedFailure(exception.message, statusCode: exception.statusCode);
  } else if (exception is ValidationException) {
    final combinedMessage = exception.errors.entries
        .map((e) {
          final value = e.value;
          if (value is List) {
            return '${e.key}: ${value.join(', ')}';
          }
          return '${e.key}: $value';
        })
        .join('\n');
    return ValidationFailure(combinedMessage, errors: exception.errors, statusCode: exception.statusCode);
  } else if (exception is NotFoundException) {
    return NotFoundFailure(exception.message, statusCode: exception.statusCode);
  } else {
    return ServerFailure('An unexpected error occurred');
  }
}

AppException mapDioExceptionToAppException(DioException dioException) {
  switch (dioException.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return NetworkException('Connection timed out. Please check your internet connection.');
    case DioExceptionType.connectionError:
      return NetworkException('Cannot connect to server. Please check your internet connection.');
    case DioExceptionType.badResponse:
      final statusCode = dioException.response?.statusCode;
      final responseData = dioException.response?.data;
      final message = responseData is Map<String, dynamic>
          ? (responseData['message'] as String? ?? 'A server error occurred')
          : 'A server error occurred';

      if (statusCode == 422 && responseData is Map<String, dynamic>) {
        return ValidationException(
          message,
          errors: responseData['errors'] as Map<String, dynamic>? ?? {},
          statusCode: statusCode,
        );
      }
      if (statusCode == 401) {
        return UnauthorizedException(message, statusCode: statusCode);
      }
      if (statusCode == 404) {
        return NotFoundException(message, statusCode: statusCode);
      }
      if (statusCode != null && statusCode >= 500) {
        return ServerException(message, statusCode: statusCode);
      }
      return ServerException(message, statusCode: statusCode);
    case DioExceptionType.cancel:
      return ServerException('Request cancelled');
    case DioExceptionType.badCertificate:
      return ServerException('Invalid security certificate');
    case DioExceptionType.unknown:
      return NetworkException('A network error occurred. Please check your internet connection.');
    default:
      return ServerException('An unexpected error occurred');
  }
}