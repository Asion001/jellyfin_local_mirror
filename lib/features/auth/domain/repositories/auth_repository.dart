import 'package:dartz/dartz.dart';
import 'package:jellyfin_local_mirror/core/error/failures.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/server_connection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/entities/user.dart';

/// Repository interface for authentication operations
abstract class AuthRepository {
  /// Connect to a Jellyfin server
  Future<Either<Failure, ServerConnection>> connectToServer({
    required String url,
    required String username,
    required String password,
  });

  /// Get list of users from the server
  Future<Either<Failure, List<User>>> getUsers(String serverUrl);

  /// Authenticate with username and password
  Future<Either<Failure, ServerConnection>> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  });

  /// Get current server connection
  Future<Either<Failure, ServerConnection?>> getCurrentConnection();

  /// Get all saved server connections
  Future<Either<Failure, List<ServerConnection>>> getConnections();

  /// Set active server connection
  Future<Either<Failure, ServerConnection>> setActiveConnection(
    String connectionId,
  );

  /// Remove a saved server connection
  Future<Either<Failure, void>> removeConnection(String connectionId);

  /// Save server connection
  Future<Either<Failure, void>> saveConnection(ServerConnection connection);

  /// Logout and clear connection
  Future<Either<Failure, void>> logout();

  /// Verify server connection
  Future<Either<Failure, bool>> verifyConnection(String serverUrl);
}
