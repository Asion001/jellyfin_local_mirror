import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:jellyfin_local_mirror/config/routes.dart';
import 'package:jellyfin_local_mirror/features/auth/presentation/pages/login_page.dart';
import 'package:jellyfin_local_mirror/features/media/presentation/pages/media_browser_page.dart';
import 'package:jellyfin_local_mirror/features/sync/presentation/pages/sync_page.dart';

/// Application routing configuration
class AppRouter {
  static final router = GoRouter(
    initialLocation: AppRoutes.login,
    routes: [
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.media,
        name: 'media',
        builder: (context, state) => const MediaBrowserPage(),
      ),
      GoRoute(
        path: AppRoutes.sync,
        name: 'sync',
        builder: (context, state) => const SyncPage(),
      ),
    ],
  );
}
