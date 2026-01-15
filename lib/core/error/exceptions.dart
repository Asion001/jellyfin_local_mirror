/// Base class for all exceptions in the application
class AppException implements Exception {
  final String message;
  final int? statusCode;

  AppException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Server exception - thrown when server returns an error
class ServerException extends AppException {
  ServerException(super.message, {super.statusCode});
}

/// Cache exception - thrown when cache operations fail
class CacheException extends AppException {
  CacheException(super.message);
}

/// Network exception - thrown when network is unavailable
class NetworkException extends AppException {
  NetworkException(super.message);
}

/// Authentication exception - thrown when authentication fails
class AuthenticationException extends AppException {
  AuthenticationException(super.message, {super.statusCode});
}

/// Storage exception - thrown when file storage operations fail
class StorageException extends AppException {
  StorageException(super.message);
}

/// Permission exception - thrown when required permissions are missing
class PermissionException extends AppException {
  PermissionException(super.message);
}
