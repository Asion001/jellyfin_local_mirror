import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:jellyfin_local_mirror/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/usecases/authenticate.dart';
import 'package:jellyfin_local_mirror/features/media/data/repositories/media_repository_impl.dart';
import 'package:jellyfin_local_mirror/features/media/domain/repositories/media_repository.dart';
import 'package:jellyfin_local_mirror/features/media/domain/usecases/get_media_items.dart';
import 'package:jellyfin_local_mirror/features/sync/data/repositories/sync_repository_impl.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/repositories/sync_repository.dart';
import 'package:jellyfin_local_mirror/features/sync/domain/usecases/create_sync_task.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  // Register external dependencies
  getIt.registerLazySingleton(() => Connectivity());

  // Register data sources
  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => InMemoryAuthLocalDataSource(),
  );
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => StubAuthRemoteDataSource(),
  );

  // Register repositories
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      localDataSource: getIt<AuthLocalDataSource>(),
      remoteDataSource: getIt<AuthRemoteDataSource>(),
    ),
  );
  getIt.registerLazySingleton<MediaRepository>(() => MediaRepositoryImpl());
  getIt.registerLazySingleton<SyncRepository>(() => SyncRepositoryImpl());

  // Register use cases
  getIt.registerFactory(() => AuthenticateUseCase(getIt<AuthRepository>()));
  getIt.registerFactory(() => GetMediaItemsUseCase(getIt<MediaRepository>()));
  getIt.registerFactory(() => CreateSyncTaskUseCase(getIt<SyncRepository>()));

  // Additional dependencies will be registered here as features are added.
}
