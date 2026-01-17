import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_local_mirror/config/routes.dart';

import 'package:jellyfin_local_mirror/config/app_router.gr.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';

/// Application routing configuration
@AutoRouterConfig(
  deferredLoading: true,
  replaceInRouteName: 'Dialog|Page|Screen,Route',
)
@singleton
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: LoginRoute.page, path: AppRoutes.login, initial: true),
    AutoRoute(page: MediaBrowserRoute.page, path: AppRoutes.media),
    AutoRoute(page: SyncRoute.page, path: AppRoutes.sync),
  ];

  static AppRouter get I => getIt<AppRouter>();
}
