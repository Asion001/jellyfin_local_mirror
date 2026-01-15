import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:jellyfin_local_mirror/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/usecases/authenticate.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  // Register external dependencies
  getIt.registerLazySingleton(() => Connectivity());

  // Register repositories
  getIt.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl());

  // Register use cases
  getIt.registerFactory(() => AuthenticateUseCase(getIt<AuthRepository>()));

  // Additional dependencies will be registered here as features are added.
}
