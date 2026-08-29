import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/constants/api_constants.dart';
import '../../core/errors/app_exception.dart';

const _storage = FlutterSecureStorage();

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Accept'      : 'application/json',
        'Content-Type': 'application/json',
      },
    ),
  );

  // ── Request interceptor — attach token ───────────────────────
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'auth_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },

      onError: (error, handler) async {
        final response = error.response;

        if (response == null) {
          return handler.reject(
            DioException(
              requestOptions: error.requestOptions,
              error: const NetworkException(),
            ),
          );
        }

        final statusCode = response.statusCode;
        final data       = response.data;
        final message    = data is Map ? data['message'] as String? : null;
        final errors     = data is Map ? data['errors'] as Map<String, dynamic>? : null;

        AppException appException;

        switch (statusCode) {
          case 401:
            // Clear token on unauthorized
            await _storage.delete(key: 'auth_token');
            appException = const UnauthorizedException();
            break;
          case 403:
            appException = ForbiddenException(message: message);
            break;
          case 404:
            appException = NotFoundException(message: message);
            break;
          case 422:
            appException = ValidationException(
              message: message ?? 'Validation failed.',
              errors: errors,
            );
            break;
          default:
            appException = ServerException(message: message);
        }

        return handler.reject(
          DioException(
            requestOptions: error.requestOptions,
            response: response,
            error: appException,
          ),
        );
      },
    ),
  );

  return dio;
});

// Helper to extract AppException from DioException
AppException extractException(Object error) {
  if (error is DioException && error.error is AppException) {
    return error.error as AppException;
  }
  return AppException(message: error.toString());
}