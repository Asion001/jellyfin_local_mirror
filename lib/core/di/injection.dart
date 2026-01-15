import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_local_mirror/core/di/injection.config.dart';
import 'package:jellyfin_local_mirror/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/usecases/authenticate.dart';

final getIt = GetIt.instance;

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies() async {
  // Register external dependencies
  getIt.registerLazySingleton(() => Connectivity());

  // Register repositories
  getIt.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl());

  // Register use cases
  getIt.registerFactory(() => AuthenticateUseCase(getIt<AuthRepository>()));

  // Initialize injectable
  getIt.init();
}
