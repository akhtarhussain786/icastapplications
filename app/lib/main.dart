import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'views/auth/login_screen.dart';
import 'views/shell/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Desktop Windows window initialization
  try {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1366, 850),
      minimumSize: Size(1200, 750),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      title: 'FoundryERP - Enterprise Casting Operating System',
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  } catch (_) {
    // Non-windows or headless environment fallback
  }

  runApp(
    const ProviderScope(
      child: FoundryErpApp(),
    ),
  );
}

class FoundryErpApp extends ConsumerWidget {
  const FoundryErpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return MaterialApp(
      title: 'FoundryERP',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: authState.isAuthenticated ? const MainShell() : const LoginScreen(),
    );
  }
}
