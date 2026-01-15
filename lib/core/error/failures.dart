import 'package:equatable/equatable.dart';

/// Base class for all failures in the application
abstract class Failure extends Equatable {
  final String message;
  final int? statusCode;

  const Failure(this.message, {this.statusCode});

  @override
  List<Object?> get props => [message, statusCode];
}

/// Server failure - occurs when there's an issue with the server
class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.statusCode});
}

/// Cache failure - occurs when there's an issue with local storage
class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

/// Network failure - occurs when there's no internet connection
class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

/// Authentication failure - occurs during authentication process
class AuthenticationFailure extends Failure {
  const AuthenticationFailure(super.message, {super.statusCode});
}

/// Validation failure - occurs when input validation fails
class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

/// Storage failure - occurs when there's an issue with file storage
class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

/// Permission failure - occurs when required permissions are not granted
class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}
