import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import 'package:jellyfin_local_mirror/config/routes.dart';

import 'package:jellyfin_local_mirror/config/app_router.gr.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';
import 'package:jellyfin_local_mirror/features/auth/domain/repositories/auth_repository.dart';

/// Application routing configuration
@AutoRouterConfig(
  deferredLoading: true,
  replaceInRouteName: 'Dialog|Page|Screen,Route',
)
@singleton
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: LoginRoute.page, path: AppRoutes.login),
    AutoRoute(
      page: MediaBrowserRoute.page,
      path: AppRoutes.media,
      initial: true,
    ),
    AutoRoute(page: SyncRoute.page, path: AppRoutes.sync),
    AutoRoute(page: AccountManagementRoute.page, path: AppRoutes.accounts),
  ];

  @override
  List<AutoRouteGuard> get guards => [AuthGuard(), ...super.guards];

  static AppRouter get I => getIt<AppRouter>();
}

class AuthGuard extends AutoRouteGuard {
  @override
  FutureOr<void> onNavigation(NavigationResolver resolver, StackRouter router) {
    return _handleNavigation(resolver, router);
  }

  Future<void> _handleNavigation(
    NavigationResolver resolver,
    StackRouter router,
  ) async {
    if (resolver.route.name == LoginRoute.name) {
      resolver.next(true);
      return;
    }

    final authRepository = getIt<AuthRepository>();
    final result = await authRepository.getCurrentConnection();
    final connection = result.fold((_) => null, (value) => value);
    final isAuthenticated =
        connection != null && (connection.accessToken?.isNotEmpty ?? false);

    if (isAuthenticated) {
      resolver.next(true);
      return;
    }

    await router.replace(LoginRoute());
    resolver.next(false);
  }
}
