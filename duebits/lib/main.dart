import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'theme/duebits_theme.dart';
import 'screens/dashboard_screen.dart';
import 'screens/lock_screen.dart';
import 'screens/cinematic_intro_screen.dart';

import 'services/app_state_service.dart';
import 'services/desktop_ota_update_service.dart';

class _AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStateService().initTheme();
  DesktopOtaUpdateService().init();
  
  // Start the app immediately so the intro can begin rendering
  runApp(const DuebitsApp());

  await windowManager.ensureInitialized();

  WindowOptions windowOptions = const WindowOptions(
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden,
    fullScreen: true,
  );
  
  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
    await windowManager.setFullScreen(true);
  });
}

class DuebitsApp extends StatefulWidget {
  const DuebitsApp({super.key});

  @override
  State<DuebitsApp> createState() => _DuebitsAppState();
}

class _DuebitsAppState extends State<DuebitsApp> {
  bool _showIntro = true;

  @override
  void initState() {
    super.initState();
    // Use a global hardware keyboard listener
    HardwareKeyboard.instance.addHandler(_handleGlobalKey);
    

    

  }


  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalKey);
    super.dispose();
  }

  bool _handleGlobalKey(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        if (AppStateService().isBrowserFullscreen.value) {
          AppStateService().isBrowserFullscreen.value = false;
          return true; // Consume the event
        }
        _exitFullScreen();
        return true; // Consume the event
      } else if (event.logicalKey == LogicalKeyboardKey.f11) {
        _toggleFullScreen();
        return true;
      }
    }
    return false;
  }

  Future<void> _exitFullScreen() async {
    if (await windowManager.isFullScreen()) {
      await windowManager.setFullScreen(false);
      await windowManager.unmaximize();
    }
  }

  Future<void> _toggleFullScreen() async {
    bool isFull = await windowManager.isFullScreen();
    await windowManager.setFullScreen(!isFull);
    if (isFull) {
      await windowManager.unmaximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppStateService().isAntigravityTheme,
      builder: (context, isAntigravity, _) {
        return MaterialApp(
          key: ValueKey(isAntigravity),
          title: 'DUEBITS',
          debugShowCheckedModeBanner: false,
          theme: DuebitsTheme.dark,
          scrollBehavior: _AppScrollBehavior(),
          home: _showIntro
              ? CinematicIntroScreen(onComplete: () => setState(() => _showIntro = false))
              : const LockScreen(child: DashboardScreen()),
        );
      },
    );
  }
}
