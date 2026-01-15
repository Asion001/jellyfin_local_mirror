import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/core/utils/usecase.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';

@injectable
class AuthenticateUseCase implements UseCase<ServerConnection, AuthenticateParams> {
  final AuthRepository repository;

  AuthenticateUseCase(this.repository);

  @override
  Future<Either<Failure, ServerConnection>> call(AuthenticateParams params) async {
    return await repository.authenticate(
      serverUrl: params.serverUrl,
      username: params.username,
      password: params.password,
    );
  }
}

class AuthenticateParams extends Equatable {
  final String serverUrl;
  final String username;
  final String password;

  const AuthenticateParams({
    required this.serverUrl,
    required this.username,
    required this.password,
  });

  @override
  List<Object?> get props => [serverUrl, username, password];
}
