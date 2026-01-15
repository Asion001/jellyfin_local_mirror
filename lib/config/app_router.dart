import 'package:auto_route/auto_route.dart';
import 'package:jellyfin_local_mirror/config/routes.dart';
import 'package:jellyfin_local_mirror/features/auth/presentation/pages/login_page.dart';
import 'package:jellyfin_local_mirror/features/media/presentation/pages/media_browser_page.dart';
import 'package:jellyfin_local_mirror/features/sync/presentation/pages/sync_page.dart';

part 'app_router.gr.dart';

/// Application routing configuration
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends _$AppRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(
          page: LoginRoute.page,
          path: AppRoutes.login,
          initial: true,
        ),
        AutoRoute(
          page: MediaBrowserRoute.page,
          path: AppRoutes.media,
        ),
        AutoRoute(
          page: SyncRoute.page,
          path: AppRoutes.sync,
        ),
      ];
}
