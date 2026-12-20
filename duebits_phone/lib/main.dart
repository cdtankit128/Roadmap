import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Models and Data
import 'models/roadmap_models.dart' as models;
import 'data/roadmap_data.dart';
import 'data/backend_roadmap_data.dart';
import 'data/devops_roadmap_data.dart';
import 'services/sync_service.dart';
import 'services/music_service.dart';
import 'screens/music_tab.dart';
import 'screens/trackpad_screen.dart';
import 'screens/intro_screen.dart';
import 'services/phone_ota_update_service.dart';
import 'widgets/phone_ota_update_dialog.dart';

const _prefServerUrl = 'duebits-server-url';
const _prefDeviceId = 'duebits-device-id';
const _prefPhoneId = 'duebits-phone-id';
const _prefSharedSecret = 'duebits-shared-secret';
const _prefPaired = 'duebits-paired';

const _h = {'ngrok-skip-browser-warning': '1'};

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  await MusicService().init();
  await PhoneOtaUpdateService().init();
  runApp(const DuebitsPhoneApp());
}

// Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ Colors Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
class C {
  C._();
  // ── Antigravity Dark-Grey Background System ──
  static const bgDeep = Color(0xFF141414);
  static const bgVoid = Color(0xFF141414);
  static const bgSurface = Color(0xFF1E1E1E);
  static const bgCard = Color(0xFF252526);
  // ── Accent Colors (Psychology-Optimized - Antigravity IDE Theme) ──
  static const teal = Color(0xFF38BDF8);      // Sky blue focus
  static const greenPri = Color(0xFF38BDF8);   // Growth & success
  static const purple = Color(0xFF8B5CF6);     // Creativity & wisdom
  static const cyan = Color(0xFF38BDF8);       // Same as teal (alias)
  static const rose = Color(0xFFF43F5E);       // Soft alert
  static const orange = Color(0xFFF97316);     // Warm coral attention
  static const amber = Color(0xFFFBBF24);      // Warm gold motivation
  static const blue = Color(0xFF38BDF8);       // Soft knowledge blue
  // ── Text Colors ──
  static const textPri = Color(0xFFFFFFFF);    // Pure white
  static const textSec = Color(0xFFCCCCCC);    // Secondary grey
  static const textMuted = Color(0xFF888888);  // Muted grey
  // ── Glass / Surface ──
  static const border = Color(0xFF2D2D2D);
  static const glassFill = Color(0xFF1C1C1C);
  static const glassBorder = Color(0xFF2D2D2D);
  // ── Glow & Decorative ──
  static const glowBlue = Color(0x1538BDF8);
  static const glowPurple = Color(0x158B5CF6);
  static const pauseStart = Color(0x1A38BDF8);
  static const pauseEnd = Color(0x0D38BDF8);
  static const unpairStart = Color(0x26F97316);
  static const unpairEnd = Color(0x1AF97316);
  static const headerStart = Color(0xFF141414);
  static const headerMid = Color(0xFF1E1E1E);
  static const headerEnd = Color(0xFF141414);
  static const lockOrange = Color(0xFFF97316);
  static const minimizePurple = Color(0xFF8B5CF6);
}

class DuebitsPhoneApp extends StatelessWidget {
  const DuebitsPhoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DUEBITS Phone',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: C.bgVoid,
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        colorSchemeSeed: C.teal,
      ),
      home: const InitialAppLoader(),
    );
  }
}

class InitialAppLoader extends StatefulWidget {
  const InitialAppLoader({super.key});

  @override
  State<InitialAppLoader> createState() => _InitialAppLoaderState();
}

class _InitialAppLoaderState extends State<InitialAppLoader> {
  bool _introCompleted = false;

  @override
  Widget build(BuildContext context) {
    if (!_introCompleted) {
      return IntroScreen(
        onComplete: () {
          setState(() {
            _introCompleted = true;
          });
        },
      );
    }
    return const MainShell();
  }
}

// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
//  MAIN SHELL (with bottom navigation and sync trigger)
// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  bool _syncing = false;
  bool _paired = false;
  
  // Shared state that screens need to access
  Set<String> _completedTasks = {};
  Set<String> _completedBackendTasks = {};
  Set<String> _completedDevopsTasks = {};
  int _streak = 0;
  String _streakLastDate = '';
  Map<String, int> _dailyLog = {};

  final GlobalKey<HomeScreenState> _homeScreenKey = GlobalKey<HomeScreenState>();
  StreamSubscription<String>? _errorSubscription;

  @override
  void initState() {
    super.initState();
    _loadLocalState();
    _errorSubscription = MusicService().errorStream.listen((errorMsg) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  errorMsg,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: C.rose.withOpacity(0.9),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
        ));
      }
    });
  }

  @override
  void dispose() {
    _errorSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _paired = prefs.getBool(_prefPaired) ?? false;
      
      // Load completed lists
      _completedTasks = _getStoredSet(prefs, SyncService.keyCompleted);
      _completedBackendTasks = _getStoredSet(prefs, SyncService.keyBackendCompleted);
      _completedDevopsTasks = _getStoredSet(prefs, SyncService.keyDevopsCompleted);
      
      // Load streak
      final streakRaw = prefs.getString(SyncService.keyStreak);
      if (streakRaw != null) {
        try {
          final data = jsonDecode(streakRaw);
          _streak = data['count'] as int? ?? 0;
          _streakLastDate = data['lastDate'] as String? ?? '';
        } catch (_) {}
      }

      // Load daily log
      final dailyRaw = prefs.getString(SyncService.keyDailyLog);
      if (dailyRaw != null) {
        try {
          final map = jsonDecode(dailyRaw) as Map<String, dynamic>;
          _dailyLog = map.map((k, v) => MapEntry(k, v as int));
        } catch (_) {}
      }

    });
  }

  Set<String> _getStoredSet(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null) return {};
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> _triggerSync() async {
    if (_syncing) return;
    setState(() => _syncing = true);

    final success = await SyncService().syncData();
    await _loadLocalState(); // Reload the merged data

    if (mounted) {
      setState(() => _syncing = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(success ? 'Synchronization complete!' : 'Sync failed. Server unreachable.'),
        backgroundColor: success ? Colors.green.withOpacity(0.8) : C.rose.withOpacity(0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ));
      
      // If companion screen is active, trigger its reload
      if (_currentIndex == 0 && _homeScreenKey.currentState != null) {
        _homeScreenKey.currentState!._loadPrefs();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(
        key: _homeScreenKey,
        onPairChanged: (paired) => setState(() => _paired = paired),
        onSyncTrigger: _triggerSync,
        syncing: _syncing,
        paired: _paired,
      ),
      const MusicTab(),
      ProgressTab(
        streak: _streak,
        streakLastDate: _streakLastDate,
        dailyLog: _dailyLog,
        completedCoreCount: _completedTasks.length,
        completedBackendCount: _completedBackendTasks.length,
        completedDevopsCount: _completedDevopsTasks.length,
        onSyncTrigger: _triggerSync,
        syncing: _syncing,
      ),
    ];

    return Scaffold(
      backgroundColor: C.bgDeep,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(child: screens[_currentIndex]),
            const PersistentMiniPlayer(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: C.bgCard,
          border: Border(
            top: BorderSide(color: C.border, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
            // Load state when shifting tabs
            _loadLocalState();
          },
          backgroundColor: C.bgCard,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: C.teal,
          unselectedItemColor: C.textMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.phonelink_setup_rounded),
              activeIcon: Icon(Icons.phonelink_setup_rounded, color: C.teal),
              label: 'Companion',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.music_note_outlined),
              activeIcon: Icon(Icons.music_note_rounded, color: C.teal),
              label: 'Music',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(Icons.emoji_events_rounded, color: C.teal),
              label: 'Progress',
            ),
          ],
        ),
      ),
    );
  }
}

// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
//  HOME TAB - COMPANION
// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
class HomeScreen extends StatefulWidget {
  final ValueChanged<bool>? onPairChanged;
  final VoidCallback? onSyncTrigger;
  final bool syncing;
  final bool paired;
  const HomeScreen({super.key, this.onPairChanged, this.onSyncTrigger, this.syncing = false, this.paired = false});
  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  bool _paired = false;
  String _serverUrl = '';
  String _deviceId = '';
  String _phoneId = '';
  String _sharedSecret = '';
  bool _loading = true;
  bool _polling = false;
  Timer? _pollTimer;
  final List<Map<String, dynamic>> _recentActivity = [];
  String _status = 'Idle';
  bool _updateAvailable = false;
  String _latestVersion = '';
  bool _downloading = false;
  double _downloadProgress = 0;

  final List<_PendingRequest> _pendingRequests = [];
  final http.Client _client = http.Client();

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _paired = prefs.getBool(_prefPaired) ?? false;
    _serverUrl = prefs.getString(_prefServerUrl) ?? '';
    _deviceId = prefs.getString(_prefDeviceId) ?? '';
    _phoneId = prefs.getString(_prefPhoneId) ?? '';
    _sharedSecret = prefs.getString(_prefSharedSecret) ?? '';

    if (widget.onPairChanged != null) {
      widget.onPairChanged!(_paired);
    }

    if (mounted) setState(() => _loading = false);

    if (_paired) {
      _startPolling();
      _checkForUpdate();
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _GlassDialog(
        title: 'Logout',
        icon: Icons.logout_rounded,
        iconColor: C.rose,
        message: 'This will disconnect and log you out of DUEBITS.\nYou can pair again by scanning the QR code.',
        confirmLabel: 'Logout',
        confirmColor: C.rose,
        onConfirm: () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );

    if (confirmed != true) return;

    _stopPolling();

    try {
      await _client.delete(
        Uri.parse('$_serverUrl/pair?device_id=$_deviceId'),
        headers: _h,
      );
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefServerUrl);
    await prefs.remove(_prefDeviceId);
    await prefs.remove(_prefPhoneId);
    await prefs.remove(_prefSharedSecret);
    await prefs.setBool(_prefPaired, false);

    setState(() {
      _paired = false;
      _serverUrl = '';
      _deviceId = '';
      _phoneId = '';
      _sharedSecret = '';
      _status = 'Logged out';
      _recentActivity.clear();
      _pendingRequests.clear();
    });

    if (widget.onPairChanged != null) {
      widget.onPairChanged!(false);
    }
  }

  Future<void> _checkForUpdate() async {
    await PhoneOtaUpdateService().checkForUpdates(silent: true);
  }

  Future<void> _downloadAndInstall() async {
    PhoneOtaUpdateDialog.show(context);
  }

  String _hmacSign(String data, String secret) {
    final key = utf8.encode(secret);
    final bytes = utf8.encode(data);
    return Hmac(sha256, key).convert(bytes).toString();
  }

  void _startPolling() {
    _polling = true;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkPending());
    setState(() => _status = 'Listening for unlock requests...');
  }

  void _stopPolling() {
    _polling = false;
    _pollTimer?.cancel();
    setState(() => _status = 'Stopped');
  }

  Future<void> _checkPending() async {
    if (!_paired || _serverUrl.isEmpty) return;

    try {
      final uri = Uri.parse('$_serverUrl/unlock-request/pending?device_id=$_deviceId');
      final resp = await _client.get(uri, headers: _h).timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final requests = (data['requests'] as List?) ?? [];

        for (final req in requests) {
          final requestId = req['request_id'] as String;
          if (!_pendingRequests.any((p) => p.requestId == requestId)) {
            setState(() {
              _pendingRequests.add(_PendingRequest(
                requestId: requestId,
                receivedAt: DateTime.now(),
              ));
            });
            HapticFeedback.heavyImpact();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _approveRequest(String requestId) async {
    try {
      final signature = _hmacSign('$requestId:$_phoneId:approve', _sharedSecret);
      final uri = Uri.parse('$_serverUrl/unlock-request/approve');
      final resp = await _client.post(
        uri,
        headers: {..._h, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'request_id': requestId,
          'phone_id': _phoneId,
          'signature': signature,
        }),
      );

      if (resp.statusCode == 200) {
        final now = DateTime.now();
        setState(() {
          _status = 'Approved unlock at ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
          _pendingRequests.removeWhere((p) => p.requestId == requestId);
          _recentActivity.insert(0, {
            'type': 'approved',
            'time': now.toIso8601String(),
            'request_id': requestId,
          });
          if (_recentActivity.length > 20) _recentActivity.removeLast();
        });
        HapticFeedback.mediumImpact();
      }
    } catch (e) {
      setState(() => _status = 'Approval failed: $e');
    }
  }

  Future<void> _denyRequest(String requestId) async {
    try {
      final uri = Uri.parse('$_serverUrl/unlock-request/deny');
      await _client.post(
        uri,
        headers: {..._h, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'request_id': requestId,
          'phone_id': _phoneId,
        }),
      );
      final now = DateTime.now();
      setState(() {
        _status = 'Denied unlock at ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
        final idx = _pendingRequests.indexWhere((p) => p.requestId == requestId);
        if (idx != -1) {
          _pendingRequests[idx] = _pendingRequests[idx].copyWith(denied: true);
        }
        _recentActivity.insert(0, {
          'type': 'denied',
          'time': now.toIso8601String(),
          'request_id': requestId,
        });
        if (_recentActivity.length > 20) _recentActivity.removeLast();
      });
    } catch (e) {
      setState(() => _status = 'Deny failed: $e');
    }
  }

  Future<void> _sendRemoteCommand(String command) async {
    if (!_paired || _serverUrl.isEmpty) return;

    try {
      final uri = Uri.parse('$_serverUrl/remote/command');
      final resp = await _client.post(
        uri,
        headers: {..._h, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'device_id': _deviceId,
          'phone_id': _phoneId,
          'command': command,
        }),
      ).timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final now = DateTime.now();
        setState(() {
          _status = '${command == 'lock' ? 'Lock' : 'Minimize'} command sent';
          _recentActivity.insert(0, {
            'type': 'command_$command',
            'time': now.toIso8601String(),
          });
          if (_recentActivity.length > 20) _recentActivity.removeLast();
        });
        HapticFeedback.mediumImpact();
      } else {
        final err = jsonDecode(resp.body)['error'] ?? 'Unknown error';
        _showError('Command failed: $err');
      }
    } catch (_) {
      _showError('Cannot reach server');
    }
  }

  Future<void> _scanAndPair() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QRScanScreen()),
    );

    if (result == null || !mounted) return;

    try {
      final uri = Uri.parse(result);
      if (uri.scheme != 'duebits' || uri.host != 'pair') {
        _showError('Invalid QR code');
        return;
      }

      final serverUrl = uri.queryParameters['server'] ?? '';
      final deviceId = uri.queryParameters['device_id'] ?? '';
      final secret = uri.queryParameters['secret'] ?? '';

      if (serverUrl.isEmpty || deviceId.isEmpty || secret.isEmpty) {
        _showError('QR code missing data');
        return;
      }

      setState(() => _status = 'Pairing...');

      final phoneId = 'phone_${DateTime.now().millisecondsSinceEpoch}_${Random.secure().nextInt(99999)}';

      final resp = await _client.post(
        Uri.parse('$serverUrl/pair/complete'),
        headers: {..._h, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'device_id': deviceId,
          'phone_id': phoneId,
          'shared_secret': secret,
          'device_name': Platform.localHostname,
          'os': Platform.operatingSystem,
          'os_version': Platform.operatingSystemVersion,
        }),
      );

      if (resp.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefServerUrl, serverUrl);
        await prefs.setString(_prefDeviceId, deviceId);
        await prefs.setString(_prefPhoneId, phoneId);
        await prefs.setString(_prefSharedSecret, secret);
        await prefs.setBool(_prefPaired, true);

        setState(() {
          _paired = true;
          _serverUrl = serverUrl;
          _deviceId = deviceId;
          _phoneId = phoneId;
          _sharedSecret = secret;
          _status = 'Paired successfully!';
        });

        _startPolling();
        HapticFeedback.heavyImpact();

        if (widget.onPairChanged != null) {
          widget.onPairChanged!(true);
        }
      } else {
        final err = jsonDecode(resp.body)['error'] ?? 'Unknown error';
        _showError('Pairing failed: $err');
      }
    } catch (e) {
      _showError('Pairing error: $e');
    }
  }

  Future<void> _unpair() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => _GlassDialog(
        title: 'Unpair Device',
        icon: Icons.link_off_rounded,
        iconColor: C.rose,
        message: 'This will disconnect this phone from your DUEBITS desktop app.',
        confirmLabel: 'Unpair',
        confirmColor: C.rose,
        onConfirm: () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );

    if (confirmed != true) return;

    _stopPolling();

    try {
      await _client.delete(
        Uri.parse('$_serverUrl/pair?device_id=$_deviceId'),
        headers: _h,
      );
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefServerUrl);
    await prefs.remove(_prefDeviceId);
    await prefs.remove(_prefPhoneId);
    await prefs.remove(_prefSharedSecret);
    await prefs.setBool(_prefPaired, false);

    setState(() {
      _paired = false;
      _serverUrl = '';
      _deviceId = '';
      _phoneId = '';
      _sharedSecret = '';
      _status = 'Unpaired';
      _recentActivity.clear();
      _pendingRequests.clear();
    });

    if (widget.onPairChanged != null) {
      widget.onPairChanged!(false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: C.rose,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: C.greenPri)),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            _buildHeader(),
            const SizedBox(height: 28),

            if (_updateAvailable) ...[
              _buildUpdateBanner(),
              const SizedBox(height: 16),
            ],

            _buildStatusCard(),
            const SizedBox(height: 20),

            if (_pendingRequests.isNotEmpty) ...[
              _buildSectionLabel('UNLOCK REQUESTS'),
              const SizedBox(height: 12),
              ..._pendingRequests.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _UnlockSliderCard(
                  key: ValueKey(p.requestId),
                  request: p,
                  onApprove: () => _approveRequest(p.requestId),
                  onDeny: () => _denyRequest(p.requestId),
                ),
              )),
              const SizedBox(height: 8),
            ],

            if (!_paired)
              _buildPillButton(
                icon: Icons.qr_code_scanner_rounded,
                label: 'Scan QR Code to Pair',
                gradientColors: [C.greenPri, C.cyan],
                onTap: _scanAndPair,
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _buildPillButton(
                      icon: _polling ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      label: _polling ? 'Pause' : 'Start Polling',
                      gradientColors: _polling
                          ? [C.pauseStart, C.pauseEnd]
                          : [C.greenPri, C.cyan],
                      onTap: () {
                        if (_polling) {
                          _stopPolling();
                        } else {
                          _startPolling();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPillButton(
                      icon: Icons.link_off_rounded,
                      label: 'Unpair Device',
                      gradientColors: [C.unpairStart, C.unpairEnd],
                      onTap: _unpair,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Ã¢â€â‚¬Ã¢â€â‚¬ Sync Data Button Ã¢â€â‚¬Ã¢â€â‚¬
              _buildSyncDataButton(),
              const SizedBox(height: 28),

              _buildSectionLabel('REMOTE CONTROL'),
              const SizedBox(height: 14),
              _buildRemoteControlPanel(),
              const SizedBox(height: 28),

              if (_recentActivity.isNotEmpty) ...[
                _buildSectionLabel('RECENT ACTIVITY'),
                const SizedBox(height: 12),
                ..._recentActivity.take(10).map((a) {
                  final type = a['type'] as String;
                  final time = DateTime.tryParse(a['time'] ?? '') ?? DateTime.now();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _buildGlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      glowColor: (type == 'approved'
                              ? C.greenPri
                              : type.startsWith('command_')
                                  ? C.purple
                                  : C.rose),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (type == 'approved'
                                      ? C.greenPri
                                      : type.startsWith('command_')
                                          ? C.purple
                                          : C.rose)
                                  .withOpacity(0.12),
                            ),
                            child: Icon(
                              type == 'approved'
                                  ? Icons.check_circle_rounded
                                  : type.startsWith('command_')
                                      ? Icons.gamepad_rounded
                                      : Icons.cancel_rounded,
                              color: type == 'approved'
                                  ? C.greenPri
                                  : type.startsWith('command_')
                                      ? C.purple
                                      : C.rose,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              type == 'approved'
                                  ? 'Unlock approved'
                                  : type == 'command_lock'
                                      ? 'Lock command sent'
                                      : type == 'command_minimize'
                                          ? 'Minimize sent'
                                          : 'Unlock denied',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: C.textPri,
                              ),
                            ),
                          ),
                          Text(
                            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 11, color: C.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [C.headerStart, C.headerMid, C.headerEnd],
        ),
        border: Border.all(color: C.glassBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  C.greenPri.withOpacity(0.25),
                  C.cyan.withOpacity(0.15),
                ],
              ),
              border: Border.all(color: C.greenPri.withOpacity(0.35)),
            ),
            child: const Icon(Icons.shield_rounded, color: C.greenPri, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'D U E B I T S',
                  style: GoogleFonts.cormorant(
                    fontSize: 22,
                    fontWeight: FontWeight.w300,
                    color: C.textPri,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Phone Companion',
                  style: TextStyle(fontSize: 12, color: C.textMuted, letterSpacing: 0.5),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              PhoneOtaUpdateDialog.show(context);
              PhoneOtaUpdateService().checkForUpdates(silent: false);
            },
            child: ValueListenableBuilder<PhoneOtaState>(
              valueListenable: PhoneOtaUpdateService().state,
              builder: (context, otaState, _) {
                final hasUpdate = otaState.status == PhoneOtaStatus.available ||
                                  otaState.status == PhoneOtaStatus.readyToInstall ||
                                  otaState.status == PhoneOtaStatus.downloading;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: hasUpdate 
                            ? const Color(0xFF8B5CF6).withOpacity(0.18) 
                            : C.teal.withOpacity(0.10),
                        border: Border.all(
                          color: hasUpdate 
                              ? const Color(0xFF8B5CF6).withOpacity(0.4) 
                              : C.teal.withOpacity(0.25),
                        ),
                      ),
                      child: Icon(
                        hasUpdate ? Icons.system_update_rounded : Icons.update_rounded,
                        color: hasUpdate ? const Color(0xFF8B5CF6) : C.teal,
                        size: 20,
                      ),
                    ),
                    if (hasUpdate)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF97316),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF97316).withOpacity(0.7),
                                blurRadius: 6,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (_paired) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _logout,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: C.rose.withOpacity(0.12),
                  border: Border.all(color: C.rose.withOpacity(0.25)),
                ),
                child: const Icon(Icons.logout_rounded, color: C.rose, size: 20),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUpdateBanner() {
    return ValueListenableBuilder<PhoneOtaState>(
      valueListenable: PhoneOtaUpdateService().state,
      builder: (context, otaState, _) {
        final hasUpdate = otaState.status == PhoneOtaStatus.available ||
                          otaState.status == PhoneOtaStatus.readyToInstall ||
                          otaState.status == PhoneOtaStatus.downloading;

        if (!hasUpdate && !_updateAvailable) return const SizedBox.shrink();

        final versionLabel = otaState.updateInfo?.version ?? _latestVersion;
        final isDownloading = otaState.status == PhoneOtaStatus.downloading;

        return GestureDetector(
          onTap: () => PhoneOtaUpdateDialog.show(context),
          child: _buildGlassCard(
            borderColor: C.purple.withValues(alpha: 0.35),
            glowColor: C.purple,
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: C.purple.withOpacity(0.15),
                        border: Border.all(color: C.purple.withOpacity(0.3)),
                      ),
                      child: const Icon(Icons.system_update_rounded, color: C.purple, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Update Available: v$versionLabel',
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isDownloading 
                                ? 'Downloading: ${(otaState.progress * 100).toInt()}% (${otaState.downloadSpeedMb.toStringAsFixed(1)} MB/s)'
                                : 'Tap to review changelog & install',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.grey[400],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: C.purple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: C.purple.withOpacity(0.4)),
                      ),
                      child: const Text(
                        'Update',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: C.purple,
                        ),
                      ),
                    ),
                  ],
                ),
                if (isDownloading) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: otaState.progress > 0 ? otaState.progress : null,
                      backgroundColor: C.purple.withOpacity(0.15),
                      color: C.purple,
                      minHeight: 4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusCard() {
    final statusColor = _paired ? (_polling ? C.greenPri : C.orange) : C.rose;

    return _buildGlassCard(
      padding: const EdgeInsets.all(22),
      glowColor: statusColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _GlowingDot(color: statusColor),
              const SizedBox(width: 12),
              Text(
                _paired ? (_polling ? 'Connected' : 'Paused') : 'Not Paired',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
              const Spacer(),
              if (_paired)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: C.greenPri.withOpacity(0.10),
                    border: Border.all(color: C.greenPri.withOpacity(0.2)),
                  ),
                  child: const Text(
                    'PAIRED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: C.greenPri,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _status,
            style: const TextStyle(fontSize: 12, color: C.textMuted),
          ),
          if (_paired) ...[
            const SizedBox(height: 16),
            Container(
              height: 1,
              color: C.glassBorder,
            ),
            const SizedBox(height: 16),
            _infoRow('Server', _serverUrl),
            const SizedBox(height: 4),
            _infoRow('Device', _deviceId.length > 16
                ? '${_deviceId.substring(0, 16)}...'
                : _deviceId),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
              fontSize: 10,
              color: C.textMuted,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.0,
            )),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
              fontSize: 13,
              color: C.textSec,
              fontFamily: 'monospace',
              height: 1.3,
            ),
            overflow: TextOverflow.ellipsis),
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: C.textMuted,
      ),
    );
  }

  Widget _buildGlassCard({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(20),
    Color? borderColor,
    Color? glowColor,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: C.bgCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor ?? C.border,
          width: 1,
        ),
      ),
      child: child,
    );
  }

  Widget _buildPillButton({
    required IconData icon,
    required String label,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    final primaryColor = gradientColors.first;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: primaryColor.withValues(alpha: 0.15),
          border: Border.all(
            color: primaryColor.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: primaryColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: C.textPri,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildSyncDataButton() {
    final isSyncing = widget.syncing;
    return GestureDetector(
      onTap: isSyncing ? null : widget.onSyncTrigger,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              C.blue.withOpacity(0.15),
              C.purple.withOpacity(0.10),
            ],
          ),
          border: Border.all(color: C.blue.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isSyncing)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xD9F0E6D3)),
              )
            else
              const Icon(Icons.sync_rounded, size: 20, color: Color(0xD9F0E6D3)),
            const SizedBox(width: 12),
            Text(
              isSyncing ? 'Syncing with Desktop...' : 'Sync Data with Desktop',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: C.textPri,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRemoteControlPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.glassFill,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: C.glassBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildRemoteButton(
              icon: Icons.lock_rounded,
              label: 'Lock Desktop',
              color: C.lockOrange,
              onTap: () => _sendRemoteCommand('lock'),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 1,
            height: 60,
            color: C.glassBorder,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildRemoteButton(
              icon: Icons.minimize_rounded,
              label: 'Minimize',
              color: C.minimizePurple,
              onTap: () => _sendRemoteCommand('minimize'),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 1,
            height: 60,
            color: C.glassBorder,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildRemoteButton(
              icon: Icons.mouse_rounded,
              label: 'Trackpad',
              color: C.teal,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TrackpadScreen()),
                ).then((_) {
                  // Restore system UI overlay states on return
                  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.12),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProgressTab extends StatefulWidget {
  final int streak;
  final String streakLastDate;
  final Map<String, int> dailyLog;
  final int completedCoreCount;
  final int completedBackendCount;
  final int completedDevopsCount;
  final VoidCallback onSyncTrigger;
  final bool syncing;

  const ProgressTab({
    super.key,
    required this.streak,
    required this.streakLastDate,
    required this.dailyLog,
    required this.completedCoreCount,
    required this.completedBackendCount,
    required this.completedDevopsCount,
    required this.onSyncTrigger,
    required this.syncing,
  });

  @override
  State<ProgressTab> createState() => _ProgressTabState();
}

class _ProgressTabState extends State<ProgressTab> {
  int _totalXP = 0;

  @override
  void initState() {
    super.initState();
  }

  int _calculateXP() {
    int xp = 0;
    final totalCompleted = widget.completedCoreCount + widget.completedBackendCount + widget.completedDevopsCount;
    xp += totalCompleted * 50;
    xp += widget.streak * 20;
    xp += widget.dailyLog.values.fold(0, (a, b) => a + b) * 5;
    return xp;
  }

  String _getLevelTitle(int xp) {
    if (xp >= 2000) return 'Roadmap Champion 🏆';
    if (xp >= 1200) return 'Engineering Pro 🚀';
    if (xp >= 600) return 'Practitioner 💻';
    if (xp >= 200) return 'Learner 📚';
    return 'Beginner 🌱';
  }

  int _getLevelNumber(int xp) {
    if (xp >= 2000) return 5;
    if (xp >= 1200) return 4;
    if (xp >= 600) return 3;
    if (xp >= 200) return 2;
    return 1;
  }

  int _getLevelMaxXP(int xp) {
    if (xp >= 2000) return 3000;
    if (xp >= 1200) return 2000;
    if (xp >= 600) return 1200;
    if (xp >= 200) return 600;
    return 200;
  }

  int _getLevelBaseXP(int xp) {
    if (xp >= 2000) return 2000;
    if (xp >= 1200) return 1200;
    if (xp >= 600) return 600;
    if (xp >= 200) return 200;
    return 0;
  }

  int _getTotalRoadmapTasks() {
    int total = 0;
    for (final phase in roadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          total += section.tasks.length;
        }
      }
    }
    for (final phase in backendRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          total += section.tasks.length;
        }
      }
    }
    for (final phase in devopsRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          total += section.tasks.length;
        }
      }
    }
    return total;
  }

  double _getReadinessScore() {
    final total = _getTotalRoadmapTasks();
    if (total == 0) return 0.0;
    final totalCompleted = widget.completedCoreCount + widget.completedBackendCount + widget.completedDevopsCount;
    final completedPct = totalCompleted / total;
    final streakFactor = min(1.0, widget.streak / 30.0);
    return (completedPct * 0.80 + streakFactor * 0.20) * 100;
  }

  String _getMotivationText(double score) {
    if (score >= 90) return 'Roadmap master! Go crush it! 🏆';
    if (score >= 70) return 'Almost there! Keep pushing! 💪';
    if (score >= 50) return 'Great momentum! Don\'t stop! 🔥';
    if (score >= 25) return 'Building strong foundations! 📚';
    return 'Every expert was once a beginner! 🌱';
  }

  Map<String, List<int>> _getCategoryData() {
    int totalCore = 0;
    for (final phase in roadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          totalCore += section.tasks.length;
        }
      }
    }

    int totalBackend = 0;
    for (final phase in backendRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          totalBackend += section.tasks.length;
        }
      }
    }

    int totalDevops = 0;
    for (final phase in devopsRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          totalDevops += section.tasks.length;
        }
      }
    }

    return {
      'Core & Frontend': [widget.completedCoreCount, totalCore],
      'Backend Engineering': [widget.completedBackendCount, totalBackend],
      'DevOps & Deploy': [widget.completedDevopsCount, totalDevops],
    };
  }

  List<Map<String, dynamic>> _getAchievements() {
    final totalCompleted = widget.completedCoreCount + widget.completedBackendCount + widget.completedDevopsCount;
    return [
      {
        'icon': Icons.looks_one_rounded,
        'title': 'First Step',
        'desc': 'Complete 1 task',
        'unlocked': totalCompleted >= 1,
        'color': Colors.green,
      },
      {
        'icon': Icons.star_rounded,
        'title': 'Ten Club',
        'desc': 'Complete 10 tasks',
        'unlocked': totalCompleted >= 10,
        'color': C.amber,
      },
      {
        'icon': Icons.local_fire_department_rounded,
        'title': '7-Day Streak',
        'desc': '7 consecutive days',
        'unlocked': widget.streak >= 7,
        'color': C.orange,
      },
      {
        'icon': Icons.military_tech_rounded,
        'title': 'Consistency',
        'desc': '30-Day Streak',
        'unlocked': widget.streak >= 30,
        'color': C.purple,
      },
      {
        'icon': Icons.emoji_events_rounded,
        'title': 'Roadmap Master',
        'desc': 'Complete 50 tasks',
        'unlocked': totalCompleted >= 50,
        'color': C.blue,
      },
      {
        'icon': Icons.diamond_rounded,
        'title': 'Grandmaster',
        'desc': 'Complete 100 tasks',
        'unlocked': totalCompleted >= 100,
        'color': Colors.white,
      },
    ];
  }

  @override
  Widget build(BuildContext context) {
    _totalXP = _calculateXP();
    final readiness = _getReadinessScore();
    final level = _getLevelNumber(_totalXP);
    final levelTitle = _getLevelTitle(_totalXP);
    final levelBase = _getLevelBaseXP(_totalXP);
    final levelMax = _getLevelMaxXP(_totalXP);
    final levelProgress = (levelMax - levelBase) > 0
        ? (_totalXP - levelBase) / (levelMax - levelBase)
        : 1.0;
    final categoryData = _getCategoryData();
    final achievements = _getAchievements();
    final unlockedCount = achievements.where((a) => a['unlocked'] as bool).length;
    final totalCompleted = widget.completedCoreCount + widget.completedBackendCount + widget.completedDevopsCount;

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'P R O G R E S S',
                        style: GoogleFonts.cormorant(
                          fontSize: 22,
                          fontWeight: FontWeight.w300,
                          color: C.textPri,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Your roadmap progress overview',
                        style: TextStyle(fontSize: 12, color: C.textMuted),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: widget.syncing ? null : widget.onSyncTrigger,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Color(0xFFF0E6D3).withOpacity(0.04),
                      shape: BoxShape.circle,
                      border: Border.all(color: C.glassBorder),
                    ),
                    child: widget.syncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xA6F0E6D3)),
                          )
                        : const Icon(Icons.sync_rounded, size: 18, color: Color(0xD9F0E6D3)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Interview Readiness Score ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: C.bgCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: C.border),
              ),
              child: Column(
                children: [
                  const Text(
                    'ROADMAP PROGRESS',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2, color: Color(0x80F0E6D3)),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 140,
                          height: 140,
                          child: CircularProgressIndicator(
                            value: readiness / 100,
                            strokeWidth: 10,
                            backgroundColor: Color(0xFFF0E6D3).withOpacity(0.05),
                            color: readiness >= 70 ? Colors.green : (readiness >= 40 ? C.amber : C.orange),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${readiness.round()}%',
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                color: readiness >= 70 ? Colors.green : (readiness >= 40 ? C.amber : C.orange),
                              ),
                            ),
                            const Text('done', style: TextStyle(fontSize: 11, color: Color(0x80F0E6D3))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _getMotivationText(readiness),
                    style: const TextStyle(fontSize: 13, color: Color(0xA6F0E6D3), fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Three Stat Cards ──
            Row(
              children: [
                Expanded(child: _miniStat('🔥', '${widget.streak}', 'Day\nStreak', C.orange)),
                const SizedBox(width: 10),
                Expanded(child: _miniStat('📝', '$totalCompleted', 'Completed\nTasks', Colors.green)),
                const SizedBox(width: 10),
                Expanded(child: _miniStat('📅', '${widget.dailyLog.length}', 'Active\nDays', C.blue)),
              ],
            ),
            const SizedBox(height: 20),

            // ── XP Level Bar ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: C.glassFill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.glassBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: C.amber.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'LVL $level',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: C.amber, letterSpacing: 1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          levelTitle,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: C.textPri),
                        ),
                      ),
                      Text(
                        '$_totalXP XP',
                        style: const TextStyle(fontSize: 12, color: C.textSec, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: levelProgress.clamp(0.0, 1.0),
                      backgroundColor: Color(0xFFF0E6D3).withOpacity(0.05),
                      color: C.amber,
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$levelBase XP', style: const TextStyle(fontSize: 9, color: C.textMuted)),
                      Text(
                        '${levelMax - _totalXP > 0 ? levelMax - _totalXP : 0} XP to next level',
                        style: const TextStyle(fontSize: 9, color: C.textSec, fontWeight: FontWeight.w600),
                      ),
                      Text('$levelMax XP', style: const TextStyle(fontSize: 9, color: C.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Category Mastery ──
            _sectionLabel('CATEGORY MASTERY'),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: C.glassFill,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: C.glassBorder),
              ),
              child: Column(
                children: [
                  ...categoryData.entries.map((entry) {
                    final cat = entry.key;
                    final mastered = entry.value[0];
                    final total = entry.value[1];
                    final pct = total > 0 ? mastered / total : 0.0;
                    final color = _getCatColor(cat);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(cat, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
                              Text(
                                '$mastered / $total  (${(pct * 100).round()}%)',
                                style: const TextStyle(fontSize: 10, color: C.textSec),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: Color(0xFFF0E6D3).withOpacity(0.05),
                              color: color,
                              minHeight: 5,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Achievements ──
            _sectionLabel('ACHIEVEMENTS  ($unlockedCount / ${achievements.length})'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: achievements.map((a) {
                final unlocked = a['unlocked'] as bool;
                final color = a['color'] as Color;
                return Container(
                  width: (MediaQuery.of(context).size.width - 50) / 2,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: unlocked ? color.withOpacity(0.06) : C.glassFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: unlocked ? color.withOpacity(0.25) : C.glassBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: unlocked ? color.withOpacity(0.12) : Color(0xFFF0E6D3).withOpacity(0.03),
                        ),
                        child: Icon(
                          a['icon'] as IconData,
                          size: 18,
                          color: unlocked ? color : Color(0x30F0E6D3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a['title'] as String,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: unlocked ? color : C.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              a['desc'] as String,
                              style: TextStyle(fontSize: 9, color: unlocked ? C.textSec : Color(0x30F0E6D3)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
        color: Color(0x80F0E6D3),
      ),
    );
  }

  Widget _miniStat(String emoji, String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: C.glassFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.glassBorder),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 9.5, color: C.textSec), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Color _getCatColor(String cat) {
    switch (cat) {
      case 'Java': return Colors.green;
      case 'System Design': return C.amber;
      case 'Computer Networking': return C.blue;
      case 'Spring Boot': return C.purple;
      default: return C.textSec;
    }
  }
}

// ═════════════════════════════════════════════════════════════════
//  PENDING UNLOCK MODELS AND WIDGETS
// ═════════════════════════════════════════════════════════════════
class _PendingRequest {
  final String requestId;
  final DateTime receivedAt;
  final bool denied;

  const _PendingRequest({
    required this.requestId,
    required this.receivedAt,
    this.denied = false,
  });

  _PendingRequest copyWith({bool? denied}) {
    return _PendingRequest(
      requestId: requestId,
      receivedAt: receivedAt,
      denied: denied ?? this.denied,
    );
  }
}

class _UnlockSliderCard extends StatefulWidget {
  final _PendingRequest request;
  final VoidCallback onApprove;
  final VoidCallback onDeny;

  const _UnlockSliderCard({
    super.key,
    required this.request,
    required this.onApprove,
    required this.onDeny,
  });

  @override
  State<_UnlockSliderCard> createState() => _UnlockSliderCardState();
}

class _UnlockSliderCardState extends State<_UnlockSliderCard> {
  double _dragPosition = 0;
  bool _approved = false;

  static const double _thumbSize = 56;
  static const double _approveThreshold = 0.8;

  void _onDragUpdate(DragUpdateDetails details, double trackWidth) {
    if (_approved) return;
    setState(() {
      _dragPosition = (_dragPosition + details.delta.dx / (trackWidth - _thumbSize))
          .clamp(0.0, 1.0);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_approved) return;
    if (_dragPosition >= _approveThreshold) {
      setState(() {
        _approved = true;
        _dragPosition = 1.0;
      });
      HapticFeedback.heavyImpact();
      widget.onApprove();
    } else {
      setState(() => _dragPosition = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            C.greenPri.withOpacity(0.06),
            C.glassFill,
            C.cyan.withOpacity(0.04),
          ],
        ),
        border: Border.all(
          color: widget.request.denied
              ? C.orange.withOpacity(0.3)
              : C.greenPri.withOpacity(0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: C.greenPri.withOpacity(0.1),
                ),
                child: const Icon(Icons.lock_open_rounded, color: C.greenPri, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Unlock Request',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: C.textPri,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.request.denied
                          ? 'Denied Ã¢â‚¬â€ slide to approve anytime'
                          : 'Desktop wants to unlock',
                      style: TextStyle(
                        fontSize: 11,
                        color: widget.request.denied ? C.orange : C.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!_approved && !widget.request.denied)
                GestureDetector(
                  onTap: widget.onDeny,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: C.rose.withOpacity(0.1),
                      border: Border.all(color: C.rose.withOpacity(0.2)),
                    ),
                    child: const Text(
                      'Deny',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: C.rose,
                      ),
                    ),
                  ),
                ),
              if (widget.request.denied)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: C.orange.withOpacity(0.1),
                    border: Border.all(color: C.orange.withOpacity(0.2)),
                  ),
                  child: const Text(
                    'DENIED',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: C.orange,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (!_approved)
            LayoutBuilder(
              builder: (context, constraints) {
                final actualTrackWidth = constraints.maxWidth;
                return Container(
                  height: _thumbSize,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_thumbSize / 2),
                    color: Color(0xFFF0E6D3).withOpacity(0.04),
                    border: Border.all(color: C.glassBorder),
                  ),
                  child: Stack(
                    children: [
                      Container(
                        width: _thumbSize + _dragPosition * (actualTrackWidth - _thumbSize),
                        height: _thumbSize,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(_thumbSize / 2),
                          gradient: LinearGradient(
                            colors: [
                              C.greenPri.withOpacity(0.12),
                              C.greenPri.withOpacity(0.04 + _dragPosition * 0.15),
                            ],
                          ),
                        ),
                      ),
                      if (_dragPosition < 0.3)
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(width: 50),
                              Text(
                                'Slide to Approve',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: C.textMuted.withOpacity(0.7),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: C.textMuted.withOpacity(0.5),
                              ),
                            ],
                          ),
                        ),
                      Positioned(
                        left: _dragPosition * (actualTrackWidth - _thumbSize),
                        child: GestureDetector(
                          onHorizontalDragUpdate: (d) => _onDragUpdate(d, actualTrackWidth),
                          onHorizontalDragEnd: _onDragEnd,
                          child: Container(
                            width: _thumbSize,
                            height: _thumbSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  C.greenPri.withOpacity(0.9),
                                  C.greenPri.withOpacity(0.7),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: C.greenPri.withOpacity(0.3),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.chevron_right_rounded,
                              color: Color(0xFF040810),
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          if (_approved)
            Container(
              height: _thumbSize,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_thumbSize / 2),
                color: C.greenPri.withOpacity(0.12),
                border: Border.all(color: C.greenPri.withOpacity(0.3)),
              ),
              child: const Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, color: C.greenPri, size: 22),
                    SizedBox(width: 10),
                    Text(
                      'Approved',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: C.greenPri,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GlowingDot extends StatelessWidget {
  final Color color;
  const _GlowingDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

class _GlassDialog extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final String message;
  final String confirmLabel;
  final Color confirmColor;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _GlassDialog({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.message,
    required this.confirmLabel,
    required this.confirmColor,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: C.bgCard,
          border: Border.all(color: C.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconColor.withOpacity(0.1),
                border: Border.all(color: iconColor.withOpacity(0.2)),
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: C.textPri,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: C.textSec,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: onCancel,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Color(0xFFF0E6D3).withOpacity(0.04),
                        border: Border.all(color: C.glassBorder),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: C.textSec,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: onConfirm,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: confirmColor.withOpacity(0.12),
                        border: Border.all(color: confirmColor.withOpacity(0.3)),
                      ),
                      child: Center(
                        child: Text(
                          confirmLabel,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: confirmColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
//  QR SCANNER SCREEN
// Ã¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢ÂÃ¢â€¢Â
class QRScanScreen extends StatefulWidget {
  const QRScanScreen({super.key});
  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0A1020),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Scan Pairing QR',
          style: TextStyle(color: C.textPri, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: C.textPri),
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_scanned) return;
              final barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final value = barcode.rawValue;
                if (value != null && value.startsWith('duebits://pair')) {
                  _scanned = true;
                  Navigator.pop(context, value);
                  return;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: C.greenPri.withOpacity(0.6), width: 2),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: CustomPaint(painter: _CornerPainter()),
            ),
          ),
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: C.glassFill,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: C.glassBorder),
                ),
                child: const Text(
                  'Point at the QR code on your desktop',
                  style: TextStyle(fontSize: 13, color: C.textSec),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = C.greenPri
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const len = 30.0;
    const r = 24.0;

    canvas.drawLine(const Offset(0, len), const Offset(0, r), paint);
    canvas.drawLine(const Offset(len, 0), const Offset(r, 0), paint);

    canvas.drawLine(Offset(size.width, len), Offset(size.width, r), paint);
    canvas.drawLine(Offset(size.width - len, 0), Offset(size.width - r, 0), paint);

    canvas.drawLine(Offset(0, size.height - len), Offset(0, size.height - r), paint);
    canvas.drawLine(Offset(len, size.height), Offset(r, size.height), paint);

    canvas.drawLine(Offset(size.width, size.height - len), Offset(size.width, size.height - r), paint);
    canvas.drawLine(Offset(size.width - len, size.height), Offset(size.width - r, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
