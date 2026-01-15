import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jellyfin_local_mirror/core/di/injection.dart';
import 'package:jellyfin_local_mirror/config/app_router.dart';
import 'package:jellyfin_local_mirror/config/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize dependency injection
  await configureDependencies();
  
  runApp(const JellyfinLocalMirrorApp());
}

class JellyfinLocalMirrorApp extends StatelessWidget {
  const JellyfinLocalMirrorApp({super.key});

  static final _appRouter = AppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Jellyfin Local Mirror',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: _appRouter.config(),
      debugShowCheckedModeBanner: false,
    );
  }
}
