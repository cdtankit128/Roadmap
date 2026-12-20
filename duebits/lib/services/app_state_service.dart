import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_windows/webview_windows.dart';

class AppStateService {
  static final AppStateService _instance = AppStateService._internal();
  factory AppStateService() => _instance;
  AppStateService._internal();

  bool _webViewEnvInitialized = false;

  Future<void> ensureWebViewEnvironmentInitialized() async {
    if (_webViewEnvInitialized) return;
    try {
      final localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData != null) {
        final dir = Directory('$localAppData\\Duebits\\WebView2');
        if (await dir.exists()) {
          try {
            await dir.delete(recursive: true);
            debugPrint("Cleaned whole WebView2 user data folder on startup.");
          } catch (e) {
            debugPrint("Non-critical: Failed to delete whole WebView2 user data folder: $e");
          }
        }
        await dir.create(recursive: true);
        await WebviewController.initializeEnvironment(userDataPath: dir.path);
        _webViewEnvInitialized = true;
      }
    } catch (e) {
      debugPrint("Failed to initialize WebView2 environment: $e");
    }
  }

  final ValueNotifier<String> sidebarTab = ValueNotifier<String>('dashboard');
  final ValueNotifier<String?> browserInitialUrl = ValueNotifier<String?>(null);
  final ValueNotifier<bool> isBrowserFullscreen = ValueNotifier<bool>(false);
  WebviewController? activeWebviewController;
  final ValueNotifier<Map<String, dynamic>?> playVideoRequest = ValueNotifier<Map<String, dynamic>?>(null);
  
  // Theme setting: true = Antigravity IDE (new theme), false = PulseIQ (old theme)
  final ValueNotifier<bool> isAntigravityTheme = ValueNotifier<bool>(true);

  Future<void> initTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isAntigravityTheme.value = prefs.getBool('is_antigravity_theme') ?? true;
    } catch (_) {}
  }

  Future<void> toggleTheme(bool value) async {
    isAntigravityTheme.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_antigravity_theme', value);
    } catch (_) {}
  }

  void setTab(String tab) {
    sidebarTab.value = tab;
  }

  void nextTab() {
    const tabs = [
      'dashboard',
      'roadmap',
      'backend',
      'devops',
      'progress',
      'tracking',
      'youtube',
      'settings'
    ];
    int current = tabs.indexOf(sidebarTab.value);
    if (current == -1) current = 0;
    int next = (current + 1) % tabs.length;
    sidebarTab.value = tabs[next];
  }

  void prevTab() {
    const tabs = [
      'dashboard',
      'roadmap',
      'backend',
      'devops',
      'progress',
      'tracking',
      'youtube',
      'settings'
    ];
    int current = tabs.indexOf(sidebarTab.value);
    if (current == -1) current = 0;
    int prev = (current - 1 + tabs.length) % tabs.length;
    sidebarTab.value = tabs[prev];
  }
}
