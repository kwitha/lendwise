class AppException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  const AppException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  @override
  String toString() => message;
}

class UnauthorizedException extends AppException {
  const UnauthorizedException()
      : super(message: 'Unauthorized. Please login again.', statusCode: 401);
}

class ForbiddenException extends AppException {
  const ForbiddenException({String? message})
      : super(
          message: message ?? 'You do not have permission to perform this action.',
          statusCode: 403,
        );
}

class NotFoundException extends AppException {
  const NotFoundException({String? message})
      : super(message: message ?? 'Resource not found.', statusCode: 404);
}

class ValidationException extends AppException {
  const ValidationException({
    required String message,
    Map<String, dynamic>? errors,
  }) : super(message: message, statusCode: 422, errors: errors);
}

class NetworkException extends AppException {
  const NetworkException()
      : super(message: 'No internet connection. Please check your network.');
}

class ServerException extends AppException {
  const ServerException({String? message})
      : super(message: message ?? 'Server error. Please try again later.', statusCode: 500);
}