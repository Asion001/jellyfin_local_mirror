// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:auto_route/auto_route.dart' as _i4;
import 'package:flutter/material.dart' as _i5;
import 'package:jellyfin_local_mirror/features/auth/domain/usecases/authenticate.dart'
    as _i6;
import 'package:jellyfin_local_mirror/features/auth/presentation/pages/account_management_page.dart'
    deferred as _i7;
import 'package:jellyfin_local_mirror/features/auth/presentation/pages/login_page.dart'
    deferred as _i1;
import 'package:jellyfin_local_mirror/features/media/presentation/pages/media_browser_page.dart'
    deferred as _i2;
import 'package:jellyfin_local_mirror/features/sync/presentation/pages/sync_page.dart'
    deferred as _i3;

/// generated route for
/// [_i1.LoginPage]
class LoginRoute extends _i4.PageRouteInfo<LoginRouteArgs> {
  LoginRoute({
    _i5.Key? key,
    _i6.AuthenticateUseCase? authenticateUseCase,
    List<_i4.PageRouteInfo>? children,
  }) : super(
         LoginRoute.name,
         args: LoginRouteArgs(
           key: key,
           authenticateUseCase: authenticateUseCase,
         ),
         initialChildren: children,
       );

  static const String name = 'LoginRoute';

  static _i4.PageInfo page = _i4.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<LoginRouteArgs>(
        orElse: () => const LoginRouteArgs(),
      );
      return _i4.DeferredWidget(
        _i1.loadLibrary,
        () => _i1.LoginPage(
          key: args.key,
          authenticateUseCase: args.authenticateUseCase,
        ),
      );
    },
  );
}

class LoginRouteArgs {
  const LoginRouteArgs({this.key, this.authenticateUseCase});

  final _i5.Key? key;

  final _i6.AuthenticateUseCase? authenticateUseCase;

  @override
  String toString() {
    return 'LoginRouteArgs{key: $key, authenticateUseCase: $authenticateUseCase}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LoginRouteArgs) return false;
    return key == other.key && authenticateUseCase == other.authenticateUseCase;
  }

  @override
  int get hashCode => key.hashCode ^ authenticateUseCase.hashCode;
}

/// generated route for
/// [_i7.AccountManagementPage]
class AccountManagementRoute extends _i4.PageRouteInfo<void> {
  const AccountManagementRoute({List<_i4.PageRouteInfo>? children})
    : super(AccountManagementRoute.name, initialChildren: children);

  static const String name = 'AccountManagementRoute';

  static _i4.PageInfo page = _i4.PageInfo(
    name,
    builder: (data) {
      return _i4.DeferredWidget(
        _i7.loadLibrary,
        () => _i7.AccountManagementPage(),
      );
    },
  );
}

/// generated route for
/// [_i2.MediaBrowserPage]
class MediaBrowserRoute extends _i4.PageRouteInfo<void> {
  const MediaBrowserRoute({List<_i4.PageRouteInfo>? children})
    : super(MediaBrowserRoute.name, initialChildren: children);

  static const String name = 'MediaBrowserRoute';

  static _i4.PageInfo page = _i4.PageInfo(
    name,
    builder: (data) {
      return _i4.DeferredWidget(_i2.loadLibrary, () => _i2.MediaBrowserPage());
    },
  );
}

/// generated route for
/// [_i3.SyncPage]
class SyncRoute extends _i4.PageRouteInfo<void> {
  const SyncRoute({List<_i4.PageRouteInfo>? children})
    : super(SyncRoute.name, initialChildren: children);

  static const String name = 'SyncRoute';

  static _i4.PageInfo page = _i4.PageInfo(
    name,
    builder: (data) {
      return _i4.DeferredWidget(_i3.loadLibrary, () => _i3.SyncPage());
    },
  );
}
