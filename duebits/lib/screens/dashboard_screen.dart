import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:otp/otp.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import '../data/roadmap_data.dart';
import '../data/backend_roadmap_data.dart';
import '../data/devops_roadmap_data.dart';
import '../models/roadmap_models.dart' as models;
import '../theme/duebits_theme.dart';
import '../widgets/aurora_background.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/dashboard_header.dart';
import '../widgets/footer.dart';
import '../widgets/phase_panel.dart';
import '../widgets/phase_timeline.dart';
import '../widgets/sidebar.dart';
import '../widgets/stats_panel.dart';
import '../widgets/live_clock.dart';
import '../screens/youtube_screen.dart';
import '../screens/tracking_screen.dart';
import '../screens/browser_screen.dart';
import '../services/app_state_service.dart';
import '../services/sync_service.dart';
import '../services/trackpad_receiver_service.dart';
import '../services/desktop_ota_update_service.dart';
import '../widgets/ota_update_dialog.dart';
 
const _storageKey = 'duebits-completed';
const _backendStorageKey = 'duebits-backend-completed';
const _devopsStorageKey = 'duebits-devops-completed';
const _streakKey = 'duebits-streak';
const _dailyLogPref = 'duebits-daily-log';
 
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
 
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}
 
class _DashboardScreenState extends State<DashboardScreen> {
  final ValueNotifier<Set<String>> _completedTasks = ValueNotifier<Set<String>>({});
  final ValueNotifier<int> _activePhase = ValueNotifier<int>(0);
  final ValueNotifier<Set<String>> _completedBackendTasks = ValueNotifier<Set<String>>({});
  final ValueNotifier<int> _activeBackendPhase = ValueNotifier<int>(0);
  final ValueNotifier<Set<String>> _completedDevopsTasks = ValueNotifier<Set<String>>({});
  final ValueNotifier<int> _activeDevopsPhase = ValueNotifier<int>(0);
  final ValueNotifier<String> _sidebarTab = AppStateService().sidebarTab;
  int _streak = 0;
  int _confettiTrigger = 0;
  List<int> _prevPhasePcts = [];
  List<int> _prevBackendPhasePcts = [];
  List<int> _prevDevopsPhasePcts = [];
  String _dashboardMode = 'frontend';
  int _shields = 0;
  bool _streakSavedFlag = false;
  int _savedStreakCount = 0;
  bool _useBentoLayout = true;
  bool _showDashboard = false;
 
  @override
  void initState() {
    super.initState();
    _loadState();
    _sidebarTab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _sidebarTab.removeListener(_onTabChanged);
    _activePhase.dispose();
    _completedTasks.dispose();
    _activeBackendPhase.dispose();
    _completedBackendTasks.dispose();
    _activeDevopsPhase.dispose();
    _completedDevopsTasks.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_sidebarTab.value == 'dashboard') {
      _loadState();
    }
  }
 
  // ─── Persistence ───────────────────────────────────────────────
  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Auto sync on startup/loading state
    await SyncService().syncData();

    _useBentoLayout = prefs.getBool('duebits-layout-bento') ?? true;
 
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final List<dynamic> list = jsonDecode(raw);
        _completedTasks.value = list.cast<String>().toSet();
      } catch (_) {}
    }
 
    final rawBackend = prefs.getString(_backendStorageKey);
    if (rawBackend != null) {
      try {
        final List<dynamic> list = jsonDecode(rawBackend);
        _completedBackendTasks.value = list.cast<String>().toSet();
      } catch (_) {}
    }
 
    final rawDevops = prefs.getString(_devopsStorageKey);
    if (rawDevops != null) {
      try {
        final List<dynamic> list = jsonDecode(rawDevops);
        _completedDevopsTasks.value = list.cast<String>().toSet();
      } catch (_) {}
    }
 
    _shields = prefs.getInt('duebits-streak-freezes') ?? 1;
    _streak = _loadStreak(prefs);
    _prevPhasePcts = _calcPhaseProgress().map((p) => p.pct).toList();
    _prevBackendPhasePcts = _calcBackendPhaseProgress().map((p) => p.pct).toList();
    _prevDevopsPhasePcts = _calcDevopsPhaseProgress().map((p) => p.pct).toList();
    setState(() {});

    if (_streakSavedFlag) {
      _streakSavedFlag = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showStreakSavedDialog(context, _savedStreakCount);
      });
    }

    final justUpdated = await DesktopOtaUpdateService().checkJustUpdated();
    if (justUpdated && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: DuebitsColors.greenPri, size: 20),
                const SizedBox(width: 10),
                const Text('Duebits has been successfully updated to the latest version!'),
              ],
            ),
            backgroundColor: DuebitsColors.bgCard,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: DuebitsColors.greenPri.withOpacity(0.4)),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      });
    }
  }
 
  Future<void> _saveCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_storageKey, jsonEncode(_completedTasks.value.toList()));
  }
 
  Future<void> _saveCompletedBackend() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_backendStorageKey, jsonEncode(_completedBackendTasks.value.toList()));
  }
 
  Future<void> _saveCompletedDevops() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_devopsStorageKey, jsonEncode(_completedDevopsTasks.value.toList()));
  }
 
  int _loadStreak(SharedPreferences prefs) {
    final raw = prefs.getString(_streakKey);
    if (raw == null) {
      if (prefs.getInt('duebits-streak-freezes') == null) {
        prefs.setInt('duebits-streak-freezes', 1);
      }
      return 0;
    }
    try {
      final data = jsonDecode(raw);
      final count = data['count'] as int;
      final lastDate = data['lastDate'] as String;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final yesterday = DateTime.now()
          .subtract(const Duration(days: 1))
          .toIso8601String()
          .substring(0, 10);
      if (lastDate == today || lastDate == yesterday) return count;

      // Check if we have shields to preserve streak
      int shields = prefs.getInt('duebits-streak-freezes') ?? 1;
      if (shields > 0 && count > 0) {
        shields--;
        prefs.setInt('duebits-streak-freezes', shields);
        _shields = shields;

        // Preserve streak: set lastDate to yesterday so it is valid today
        prefs.setString(_streakKey, jsonEncode({'count': count, 'lastDate': yesterday}));

        _streakSavedFlag = true;
        _savedStreakCount = count;
        return count;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }
 
  Future<int> _bumpStreak() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final raw = prefs.getString(_streakKey);
 
    if (raw != null) {
      try {
        final data = jsonDecode(raw);
        final count = data['count'] as int;
        final lastDate = data['lastDate'] as String;
        if (lastDate == today) return count;
        final yesterday = DateTime.now()
            .subtract(const Duration(days: 1))
            .toIso8601String()
            .substring(0, 10);
        final n = lastDate == yesterday ? count + 1 : 1;
        prefs.setString(
            _streakKey, jsonEncode({'count': n, 'lastDate': today}));
        return n;
      } catch (_) {}
    }
    prefs.setString(_streakKey, jsonEncode({'count': 1, 'lastDate': today}));
    return 1;
  }
 
  Future<void> _bumpDailyLog() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    Map<String, dynamic> log = {};
    final raw = prefs.getString(_dailyLogPref);
    if (raw != null) {
      try { log = jsonDecode(raw) as Map<String, dynamic>; } catch (_) {}
    }
    log[today] = ((log[today] as int?) ?? 0) + 1;
    await prefs.setString(_dailyLogPref, jsonEncode(log));
  }
 
  Future<void> _resetAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove(_streakKey);
    await prefs.remove(_backendStorageKey);
    await prefs.remove(_devopsStorageKey);
    _completedTasks.value = {};
    _completedBackendTasks.value = {};
    _completedDevopsTasks.value = {};
    _activePhase.value = 0;
    _activeBackendPhase.value = 0;
    _activeDevopsPhase.value = 0;
    setState(() {
      _streak = 0;
      _prevPhasePcts = _calcPhaseProgress().map((p) => p.pct).toList();
      _prevBackendPhasePcts = _calcBackendPhaseProgress().map((p) => p.pct).toList();
      _prevDevopsPhasePcts = _calcDevopsPhaseProgress().map((p) => p.pct).toList();
    });
  }
 
  // ─── Data helpers ──────────────────────────────────────────────
  List<String> _getAllTaskIds() {
    final ids = <String>[];
    for (final phase in roadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            ids.add(task.id);
          }
        }
      }
    }
    return ids;
  }

  List<String> _getPhaseTaskIds(models.Phase phase) {
    final ids = <String>[];
    for (final week in phase.weeks) {
      for (final section in week.sections) {
        for (final task in section.tasks) {
          ids.add(task.id);
        }
      }
    }
    return ids;
  }

  List<PhaseProgress> _calcPhaseProgress() {
    return roadmapData.map((phase) {
      final ids = _getPhaseTaskIds(phase);
      final done = ids.where((id) => _completedTasks.value.contains(id)).length;
      return PhaseProgress(
        total: ids.length,
        done: done,
        pct: ids.isEmpty ? 0 : (done * 100 ~/ ids.length),
      );
    }).toList();
  }

  String _getCurrentFocus() {
    for (final phase in roadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            if (!_completedTasks.value.contains(task.id)) {
              final parts = week.title.split('—');
              return parts.length > 1 ? parts[1].trim() : phase.headline;
            }
          }
        }
      }
    }
    return 'All Done! 🎉';
  }

  void _handleToggleTask(String taskId) {
    final updated = Set<String>.from(_completedTasks.value);
    if (updated.contains(taskId)) {
      updated.remove(taskId);
    } else {
      updated.add(taskId);
      _bumpStreak().then((s) {
        if (mounted) setState(() => _streak = s);
      });
      _bumpDailyLog();
    }
    _completedTasks.value = updated;
    _saveCompleted();
    
    // Auto push sync
    SyncService().syncData();

    // Check for confetti on phase completion
    final newPcts = _calcPhaseProgress().map((p) => p.pct).toList();
    for (int i = 0; i < newPcts.length; i++) {
      if (newPcts[i] == 100 &&
          (_prevPhasePcts.length <= i || _prevPhasePcts[i] != 100)) {
        setState(() => _confettiTrigger++);
        break;
      }
    }
    _prevPhasePcts = newPcts;
  }

  // ─── Backend Data helpers ──────────────────────────────────────
  List<String> _getBackendAllTaskIds() {
    final ids = <String>[];
    for (final phase in backendRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            ids.add(task.id);
          }
        }
      }
    }
    return ids;
  }

  List<String> _getBackendPhaseTaskIds(models.Phase phase) {
    final ids = <String>[];
    for (final week in phase.weeks) {
      for (final section in week.sections) {
        for (final task in section.tasks) {
          ids.add(task.id);
        }
      }
    }
    return ids;
  }

  List<PhaseProgress> _calcBackendPhaseProgress() {
    return backendRoadmapData.map((phase) {
      final ids = _getBackendPhaseTaskIds(phase);
      final done = ids.where((id) => _completedBackendTasks.value.contains(id)).length;
      return PhaseProgress(
        total: ids.length,
        done: done,
        pct: ids.isEmpty ? 0 : (done * 100 ~/ ids.length),
      );
    }).toList();
  }

  String _getBackendCurrentFocus() {
    for (final phase in backendRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            if (!_completedBackendTasks.value.contains(task.id)) {
              final parts = week.title.split('—');
              return parts.length > 1 ? parts[1].trim() : phase.headline;
            }
          }
        }
      }
    }
    return 'All Done! 🎉';
  }

  void _handleToggleBackendTask(String taskId) {
    final updated = Set<String>.from(_completedBackendTasks.value);
    if (updated.contains(taskId)) {
      updated.remove(taskId);
    } else {
      updated.add(taskId);
      _bumpStreak().then((s) {
        if (mounted) setState(() => _streak = s);
      });
      _bumpDailyLog();
    }
    _completedBackendTasks.value = updated;
    _saveCompletedBackend();
    
    // Auto push sync
    SyncService().syncData();

    // Check for confetti on phase completion
    final newPcts = _calcBackendPhaseProgress().map((p) => p.pct).toList();
    for (int i = 0; i < newPcts.length; i++) {
      if (newPcts[i] == 100 &&
          (_prevBackendPhasePcts.length <= i || _prevBackendPhasePcts[i] != 100)) {
        setState(() => _confettiTrigger++);
        break;
      }
    }
    _prevBackendPhasePcts = newPcts;
  }

  // ─── DevOps Data helpers ───────────────────────────────────────
  List<String> _getDevopsAllTaskIds() {
    final ids = <String>[];
    for (final phase in devopsRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            ids.add(task.id);
          }
        }
      }
    }
    return ids;
  }

  List<String> _getDevopsPhaseTaskIds(models.Phase phase) {
    final ids = <String>[];
    for (final week in phase.weeks) {
      for (final section in week.sections) {
        for (final task in section.tasks) {
          ids.add(task.id);
        }
      }
    }
    return ids;
  }

  List<PhaseProgress> _calcDevopsPhaseProgress() {
    return devopsRoadmapData.map((phase) {
      final ids = _getDevopsPhaseTaskIds(phase);
      final done = ids.where((id) => _completedDevopsTasks.value.contains(id)).length;
      return PhaseProgress(
        total: ids.length,
        done: done,
        pct: ids.isEmpty ? 0 : (done * 100 ~/ ids.length),
      );
    }).toList();
  }

  String _getDevopsCurrentFocus() {
    for (final phase in devopsRoadmapData) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            if (!_completedDevopsTasks.value.contains(task.id)) {
              final parts = week.title.split('—');
              return parts.length > 1 ? parts[1].trim() : phase.headline;
            }
          }
        }
      }
    }
    return 'All Done! 🎉';
  }

  void _handleToggleDevopsTask(String taskId) {
    final updated = Set<String>.from(_completedDevopsTasks.value);
    if (updated.contains(taskId)) {
      updated.remove(taskId);
    } else {
      updated.add(taskId);
      _bumpStreak().then((s) {
        if (mounted) setState(() => _streak = s);
      });
      _bumpDailyLog();
    }
    _completedDevopsTasks.value = updated;
    _saveCompletedDevops();
    
    // Auto push sync
    SyncService().syncData();

    // Check for confetti on phase completion
    final newPcts = _calcDevopsPhaseProgress().map((p) => p.pct).toList();
    for (int i = 0; i < newPcts.length; i++) {
      if (newPcts[i] == 100 &&
          (_prevDevopsPhasePcts.length <= i || _prevDevopsPhasePcts[i] != 100)) {
        setState(() => _confettiTrigger++);
        break;
      }
    }
    _prevDevopsPhasePcts = newPcts;
  }

  void _showStreakSavedDialog(BuildContext context, int count) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: DuebitsColors.bgVoid,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: DuebitsColors.orange.withOpacity(0.3), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: DuebitsColors.orange.withOpacity(0.15),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: DuebitsColors.orangeSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shield_rounded,
                    color: DuebitsColors.orange,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Streak Protected! 🛡️',
                  style: TextStyle(
                    color: DuebitsColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'You missed a day, but your $count-day streak was successfully saved using a Streak Freeze shield!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: DuebitsColors.textSecondary,
                    fontSize: 14.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DuebitsColors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Awesome, thanks!',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Tab content router ────────────────────────────────────────
  Widget _buildMainContent({
    required int pct,
    required int streak,
    required String currentFocus,
    required int remainCount,
    required int doneCount,
    required int totalCount,
    required List<PhaseProgress> phaseProgress,
    required models.Phase activePhaseData,
  }) {
    int index = 0;
    switch (_sidebarTab.value) {
      case 'dashboard':
        index = _showDashboard ? 6 : 0;
        break;
      case 'roadmap':
      case 'backend':
      case 'devops':
        index = 1;
        break;
      case 'progress':
        index = 2;
        break;
      case 'youtube':
        index = 3;
        break;
      case 'tracking':
        index = 4;
        break;
      case 'settings':
        index = 5;
        break;
      default:
        index = 0;
    }

    return IndexedStack(
      index: index,
      children: [
        // 0: browser (default Workspace Hub view)
        BrowserScreen(
          onSwap: () {
            setState(() {
              _showDashboard = true;
            });
          },
        ),
        // 1: roadmap
        _buildRoadmapContent(
          pct: pct,
          streak: streak,
          currentFocus: currentFocus,
          remainCount: remainCount,
          doneCount: doneCount,
          totalCount: totalCount,
          phaseProgress: phaseProgress,
          activePhaseData: activePhaseData,
        ),
        // 2: progress
        _buildProgressContent(
          doneCount: doneCount,
          totalCount: totalCount,
          pct: pct,
          phaseProgress: phaseProgress,
        ),
        // 3: youtube
        const YouTubeScreen(),
        // 4: tracking
        const TrackingScreen(),
        // 5: settings
        _buildSettingsContent(),
        // 6: dashboard (swapped Workspace Hub view)
        _useBentoLayout
            ? _buildBentoDashboardContent(
                pct: pct,
                streak: streak,
                currentFocus: currentFocus,
                remainCount: remainCount,
                doneCount: doneCount,
                totalCount: totalCount,
                phaseProgress: phaseProgress,
              )
            : _buildDashboardContent(
                pct: pct,
                streak: streak,
                currentFocus: currentFocus,
                remainCount: remainCount,
                doneCount: doneCount,
                totalCount: totalCount,
                phaseProgress: phaseProgress,
              ),
      ],
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  ROADMAP TAB
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildRoadmapContent({
    required int pct,
    required int streak,
    required String currentFocus,
    required int remainCount,
    required int doneCount,
    required int totalCount,
    required List<PhaseProgress> phaseProgress,
    required models.Phase activePhaseData,
  }) {
    final String currentTab = _sidebarTab.value;
    final List<models.Phase> currentRoadmap = currentTab == 'backend'
        ? backendRoadmapData
        : (currentTab == 'devops' ? devopsRoadmapData : roadmapData);
    final int activePhaseVal = currentTab == 'backend'
        ? _activeBackendPhase.value
        : (currentTab == 'devops' ? _activeDevopsPhase.value : _activePhase.value);
    final Set<String> completedSet = currentTab == 'backend'
        ? _completedBackendTasks.value
        : (currentTab == 'devops' ? _completedDevopsTasks.value : _completedTasks.value);
    final void Function(String) toggleTaskHandler = currentTab == 'backend'
        ? _handleToggleBackendTask
        : (currentTab == 'devops' ? _handleToggleDevopsTask : _handleToggleTask);

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardHeader(
              pct: pct,
              streak: streak,
              currentFocus: currentFocus,
              remainCount: remainCount,
            ),
            PhaseTimeline(
              phases: currentRoadmap,
              phaseProgress: phaseProgress,
              activePhase: activePhaseVal,
              onPhaseClick: (i) => setState(() {
                if (currentTab == 'backend') {
                  _activeBackendPhase.value = i;
                } else if (currentTab == 'devops') {
                  _activeDevopsPhase.value = i;
                } else {
                  _activePhase.value = i;
                }
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 4, 40, 56),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: PhasePanel(
                      key: ValueKey(activePhaseData.id),
                      phase: activePhaseData,
                      index: activePhaseVal,
                      completedTasks: completedSet,
                      onToggleTask: toggleTaskHandler,
                    ),
                  ),
                  const SizedBox(width: 28),
                  StatsPanel(
                    phases: currentRoadmap,
                    phaseProgress: phaseProgress,
                    activePhase: activePhaseVal,
                    onPhaseClick: (i) => setState(() {
                      if (currentTab == 'backend') {
                        _activeBackendPhase.value = i;
                      } else if (currentTab == 'devops') {
                        _activeDevopsPhase.value = i;
                      } else {
                        _activePhase.value = i;
                      }
                    }),
                    doneCount: doneCount,
                    totalCount: totalCount,
                    remainCount: remainCount,
                    pct: pct,
                    streak: streak,
                    currentFocus: currentFocus,
                  ),
                ],
              ),
            ),
            const AppFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardModeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSelectorTab('frontend', 'Frontend & DSA', Icons.code_rounded),
          const SizedBox(width: 4),
          _buildSelectorTab('backend', 'Java & Spring Backend', Icons.dns_rounded),
          const SizedBox(width: 4),
          _buildSelectorTab('devops', 'DevOps Placement', Icons.terminal_rounded),
        ],
      ),
    );
  }

  Widget _buildSelectorTab(String mode, String label, IconData icon) {
    final isActive = _dashboardMode == mode;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _dashboardMode = mode;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? DuebitsColors.greenPriSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? DuebitsColors.greenPri.withOpacity(0.2) : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isActive ? DuebitsColors.greenPri : DuebitsColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isActive ? DuebitsColors.greenPri : DuebitsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  DASHBOARD TAB
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildDashboardContent({
    required int pct,
    required int streak,
    required String currentFocus,
    required int remainCount,
    required int doneCount,
    required int totalCount,
    required List<PhaseProgress> phaseProgress,
  }) {
    final String mode = _dashboardMode;
    final List<models.Phase> activeRoadmap = mode == 'backend'
        ? backendRoadmapData
        : (mode == 'devops' ? devopsRoadmapData : roadmapData);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isNarrow = MediaQuery.of(context).size.width < 1050;

        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isNarrow ? 24 : 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row
                if (isNarrow) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Core Workspace',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textPrimary,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        mode == 'backend'
                            ? 'Welcome back! Java & Spring Boot overview.'
                            : (mode == 'devops'
                                ? 'Welcome back! DevOps & Cloud overview.'
                                : 'Welcome back! Here\'s your overview.'),
                        style: TextStyle(
                          fontSize: 15,
                          color: DuebitsColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const LiveClockIST(),
                          const Spacer(),
                          _buildQuickAction(
                            icon: Icons.swap_horiz_rounded,
                            label: 'Swap View',
                            color: DuebitsColors.greenPri,
                            onTap: () => setState(() => _showDashboard = false),
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Core Workspace',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: DuebitsColors.textPrimary,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              mode == 'backend'
                                  ? 'Welcome back! Java & Spring Boot overview.'
                                  : (mode == 'devops'
                                      ? 'Welcome back! DevOps & Cloud overview.'
                                      : 'Welcome back! Here\'s your overview.'),
                              style: TextStyle(
                                fontSize: 15,
                                color: DuebitsColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const LiveClockIST(),
                      const SizedBox(width: 24),
                      _buildQuickAction(
                        icon: Icons.swap_horiz_rounded,
                        label: 'Swap View',
                        color: DuebitsColors.greenPri,
                        onTap: () => setState(() => _showDashboard = false),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                // Mode Switcher
                _buildDashboardModeSelector(),
                const SizedBox(height: 24),

                // Stat cards
                if (isNarrow) ...[
                  Column(
                    children: [
                      Row(
                        children: [
                          _buildStatCard(
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Completed',
                            value: '$doneCount',
                            color: DuebitsColors.greenPri,
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            icon: Icons.pending_actions_rounded,
                            label: 'Remaining',
                            value: '$remainCount',
                            color: DuebitsColors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _buildStatCard(
                            icon: Icons.local_fire_department_rounded,
                            label: 'Day Streak',
                            value: '$streak',
                            color: DuebitsColors.orange,
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: DuebitsColors.orangeSoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.shield_rounded, color: DuebitsColors.orange, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$_shields',
                                    style: TextStyle(
                                      color: DuebitsColors.orange,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            icon: Icons.percent_rounded,
                            label: 'Progress',
                            value: '$pct%',
                            color: DuebitsColors.purple,
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      _buildStatCard(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Completed',
                        value: '$doneCount',
                        color: DuebitsColors.greenPri,
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        icon: Icons.pending_actions_rounded,
                        label: 'Remaining',
                        value: '$remainCount',
                        color: DuebitsColors.orange,
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Day Streak',
                        value: '$streak',
                        color: DuebitsColors.orange,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: DuebitsColors.orangeSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_rounded, color: DuebitsColors.orange, size: 12),
                              const SizedBox(width: 4),
                              Text(
                                '$_shields',
                                style: TextStyle(
                                  color: DuebitsColors.orange,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        icon: Icons.percent_rounded,
                        label: 'Progress',
                        value: '$pct%',
                        color: DuebitsColors.purple,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                // Two-column layout: Focus + Streak
                if (isNarrow) ...[
                  _buildGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel(
                            Icons.center_focus_strong_rounded, 'Current Focus'),
                        const SizedBox(height: 16),
                        Text(
                          currentFocus,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            color: DuebitsColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 6,
                            child: Stack(
                              children: [
                                Container(color: const Color(0x0DFFFFFF)),
                                FractionallySizedBox(
                                  widthFactor: pct / 100,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          DuebitsColors.greenPri,
                                          DuebitsColors.purple,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$pct% overall · $remainCount tasks remaining',
                          style: TextStyle(
                            fontSize: 12,
                            color: DuebitsColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel(
                            Icons.local_fire_department_rounded, 'Streak'),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '$streak',
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w800,
                                    color: DuebitsColors.orange,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'days',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: DuebitsColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            // Shield badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: DuebitsColors.orange.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: DuebitsColors.orange.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.shield_rounded,
                                    color: DuebitsColors.orange,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$_shields Freeze${_shields == 1 ? "" : "s"}',
                                    style: TextStyle(
                                      color: DuebitsColors.orange,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          streak > 0
                              ? 'Keep the momentum going! 🔥'
                              : 'Complete a task to start your streak!',
                          style: TextStyle(
                            fontSize: 13,
                            color: DuebitsColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Current focus
                      Expanded(
                        flex: 3,
                        child: _buildGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel(
                                  Icons.center_focus_strong_rounded, 'Current Focus'),
                              const SizedBox(height: 16),
                              Text(
                                currentFocus,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w600,
                                  color: DuebitsColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: SizedBox(
                                  height: 6,
                                  child: Stack(
                                    children: [
                                      Container(color: const Color(0x0DFFFFFF)),
                                      FractionallySizedBox(
                                        widthFactor: pct / 100,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                DuebitsColors.greenPri,
                                                DuebitsColors.purple,
                                              ],
                                            ),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$pct% overall · $remainCount tasks remaining',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: DuebitsColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Streak card
                      Expanded(
                        flex: 2,
                        child: _buildGlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel(
                                  Icons.local_fire_department_rounded, 'Streak'),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '$streak',
                                        style: TextStyle(
                                          fontSize: 48,
                                          fontWeight: FontWeight.w800,
                                          color: DuebitsColors.orange,
                                          height: 1,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'days',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: DuebitsColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Shield badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: DuebitsColors.orange.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: DuebitsColors.orange.withOpacity(0.3)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.shield_rounded,
                                          color: DuebitsColors.orange,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '$_shields Freeze${_shields == 1 ? "" : "s"}',
                                          style: TextStyle(
                                            color: DuebitsColors.orange,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                streak > 0
                                    ? 'Keep the momentum going! 🔥'
                                    : 'Complete a task to start your streak!',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: DuebitsColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                // Phase overview
                _buildSectionLabel(
                    Icons.format_list_bulleted_rounded, 'Phase Overview'),
                const SizedBox(height: 16),
                ...List.generate(activeRoadmap.length, (i) {
                  final phase = activeRoadmap[i];
                  final progress = phaseProgress[i];
                  final accent = DuebitsColors.phaseAccents[i];
                  return _PhaseOverviewRow(
                    index: i,
                    phase: phase,
                    progress: progress,
                    accent: accent,
                    onTap: () => setState(() {
                      if (mode == 'backend') {
                        _activeBackendPhase.value = i;
                        _sidebarTab.value = 'backend';
                      } else if (mode == 'devops') {
                        _activeDevopsPhase.value = i;
                        _sidebarTab.value = 'devops';
                      } else {
                        _activePhase.value = i;
                        _sidebarTab.value = 'roadmap';
                      }
                    }),
                  );
                }),
                const SizedBox(height: 40),
                const AppFooter(),
              ],
            ),
          ),
        );
      },
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  PROGRESS TAB
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildProgressContent({
    required int doneCount,
    required int totalCount,
    required int pct,
    required List<PhaseProgress> phaseProgress,
  }) {
    final String mode = _dashboardMode;
    final List<models.Phase> activeRoadmap = mode == 'backend'
        ? backendRoadmapData
        : (mode == 'devops' ? devopsRoadmapData : roadmapData);

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progress Analytics',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textPrimary,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        mode == 'backend'
                            ? 'Detailed breakdown of your Java & Spring Boot journey.'
                            : (mode == 'devops'
                                ? 'Detailed breakdown of your DevOps & Cloud journey.'
                                : 'Detailed breakdown of your journey.'),
                        style: TextStyle(fontSize: 15, color: DuebitsColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Mode Switcher
            _buildDashboardModeSelector(),
            const SizedBox(height: 24),

            // Overall progress
            _buildGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel(Icons.donut_large_rounded, 'Overall'),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      SizedBox(
                        width: 140,
                        child: Column(
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) =>
                                  LinearGradient(colors: [
                                DuebitsColors.greenPri,
                                DuebitsColors.purple,
                              ]).createShader(bounds),
                              child: Text(
                                 '$pct%',
                                style: const TextStyle(
                                  fontSize: 56,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  height: 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '$doneCount of $totalCount tasks',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: DuebitsColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 40),
                      Expanded(
                        child: Column(
                          children: List.generate(activeRoadmap.length, (i) {
                            final p = phaseProgress[i];
                            final accent = DuebitsColors.phaseAccents[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 100,
                                    child: Text(
                                      activeRoadmap[i].headline,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: DuebitsColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: SizedBox(
                                        height: 10,
                                        child: Stack(
                                          children: [
                                            Container(
                                                color:
                                                    const Color(0x0DFFFFFF)),
                                            FractionallySizedBox(
                                              widthFactor: p.pct / 100,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: accent,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 44,
                                    child: Text(
                                      '${p.pct}%',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: p.pct == 100
                                            ? DuebitsColors.greenPri
                                            : DuebitsColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Phase detail cards
            Row(
              children: List.generate(activeRoadmap.length, (i) {
                final p = phaseProgress[i];
                final accent = DuebitsColors.phaseAccents[i];
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: i == 0 ? 0 : 8,
                      right: i == activeRoadmap.length - 1 ? 0 : 8,
                    ),
                    child: _buildGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeRoadmap[i].number.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1,
                              color: accent,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            activeRoadmap[i].headline,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: DuebitsColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Text(
                                '${p.done}',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                              Text(
                                ' / ${p.total}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: DuebitsColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: SizedBox(
                              height: 5,
                              child: Stack(
                                children: [
                                  Container(color: const Color(0x0DFFFFFF)),
                                  FractionallySizedBox(
                                    widthFactor: p.pct / 100,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: accent,
                                        borderRadius:
                                            BorderRadius.circular(3),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            p.pct == 100
                                ? 'Completed! ✅'
                                : '${p.total - p.done} remaining',
                            style: TextStyle(
                              fontSize: 11,
                              color: DuebitsColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 24),

            // Task distribution by week
            _buildGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel(
                      Icons.pie_chart_rounded, 'Task Distribution by Week'),
                  const SizedBox(height: 16),
                  ..._buildWeekDistribution(mode),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const AppFooter(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildWeekDistribution(String mode) {
    final activeRoadmap = mode == 'backend'
        ? backendRoadmapData
        : (mode == 'devops' ? devopsRoadmapData : roadmapData);
    final activeCompleted = mode == 'backend'
        ? _completedBackendTasks.value
        : (mode == 'devops' ? _completedDevopsTasks.value : _completedTasks.value);
    final weekStats = <Map<String, dynamic>>[];
    for (final phase in activeRoadmap) {
      for (final week in phase.weeks) {
        int total = 0;
        int done = 0;
        for (final section in week.sections) {
          total += section.tasks.length;
          done += section.tasks
              .where((t) => activeCompleted.contains(t.id))
              .length;
        }
        weekStats.add({'title': week.title, 'total': total, 'done': done});
      }
    }

    return weekStats.map((w) {
      final total = w['total'] as int;
      final done = w['done'] as int;
      final wPct = total > 0 ? (done * 100 ~/ total) : 0;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(
                w['title'] as String,
                style: TextStyle(
                  fontSize: 12,
                  color: DuebitsColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: Stack(
                    children: [
                      Container(color: const Color(0x0DFFFFFF)),
                      FractionallySizedBox(
                        widthFactor: wPct / 100,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                DuebitsColors.greenPri,
                                DuebitsColors.purple,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 60,
              child: Text(
                '$done / $total',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: DuebitsColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  SETTINGS TAB
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  Widget _buildSettingsContent() {
    final feAllIds = _getAllTaskIds();
    final feTotalCount = feAllIds.length;
    final feDoneCount = _completedTasks.value.length;

    final beAllIds = _getBackendAllTaskIds();
    final beTotalCount = beAllIds.length;
    final beDoneCount = _completedBackendTasks.value.length;

    final deAllIds = _getDevopsAllTaskIds();
    final deTotalCount = deAllIds.length;
    final deDoneCount = _completedDevopsTasks.value.length;

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: DuebitsColors.textPrimary,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Manage your roadmap preferences.',
              style:
                  TextStyle(fontSize: 15, color: DuebitsColors.textSecondary),
            ),
            const SizedBox(height: 36),

            // Data section
            _buildSectionLabel(Icons.storage_rounded, 'Data'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: Column(
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Completed Tasks (Frontend & DSA)',
                    subtitle: '$feDoneCount of $feTotalCount tasks completed',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Completed Tasks (Java & Spring Backend)',
                    subtitle: '$beDoneCount of $beTotalCount tasks completed',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: 'Completed Tasks (DevOps Placement)',
                    subtitle: '$deDoneCount of $deTotalCount tasks completed',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.local_fire_department_rounded,
                    title: 'Current Streak',
                    subtitle: '$_streak days',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.delete_outline_rounded,
                    title: 'Reset All Progress',
                    subtitle: 'Clear all completed tasks and streak data.',
                    trailing: _buildDangerButton(
                      label: 'Reset',
                      onTap: () => _showResetConfirmation(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // YouTube API Key section
            _buildSectionLabel(Icons.play_circle_fill_rounded, 'YouTube'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: _YouTubeApiKeyField(),
            ),
            const SizedBox(height: 28),

            // 2FA Security section
            _buildSectionLabel(Icons.security_rounded, 'Two-Factor Authentication'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: _TwoFactorSetupField(),
            ),
            const SizedBox(height: 28),

            // Phone Auto-Unlock section
            _buildSectionLabel(Icons.phone_android_rounded, 'Phone Auto-Unlock'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: _PhoneUnlockSetupField(
                onSyncComplete: () => _loadState(),
              ),
            ),
            const SizedBox(height: 28),

            // Workspace Layout section
            _buildSectionLabel(Icons.dashboard_rounded, 'Workspace Layout'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: _SettingsRow(
                icon: Icons.dashboard_customize_rounded,
                title: 'Use Bento Grid Layout',
                subtitle: 'Enable the visual bento grid layout (Option A) with daily focus checklist and Web Search helper.',
                trailing: Switch(
                  value: _useBentoLayout,
                  activeThumbColor: DuebitsColors.greenPri,
                  onChanged: (val) async {
                    setState(() => _useBentoLayout = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('duebits-layout-bento', val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Workspace Theme section
            _buildSectionLabel(Icons.color_lens_rounded, 'Workspace Theme'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: ValueListenableBuilder<bool>(
                valueListenable: AppStateService().isAntigravityTheme,
                builder: (context, isAntigravity, _) {
                  return _SettingsRow(
                    icon: Icons.palette_rounded,
                    title: 'Antigravity IDE Theme',
                    subtitle: isAntigravity
                        ? 'Active: Sleek, neutral dark gray developer environment theme'
                        : 'Active: Legacy, PulseIQ-inspired dark theme with green accents',
                    trailing: Switch(
                      value: isAntigravity,
                      activeColor: DuebitsColors.greenPri,
                      onChanged: (val) {
                        AppStateService().toggleTheme(val);
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 28),

            // Intro Audio section
            _buildSectionLabel(Icons.music_note_rounded, 'Intro Audio'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: const _IntroAudioSetupField(),
            ),
            const SizedBox(height: 28),

            // About section
            _buildSectionLabel(Icons.info_rounded, 'About'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: Column(
                children: [
                  _SettingsRow(
                    icon: Icons.bolt_rounded,
                    title: 'DUEBITS',
                    subtitle: 'Student → Hired Roadmap Tracker',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.code_rounded,
                    title: 'Version',
                    subtitle: '1.0.0',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.calendar_today_rounded,
                    title: 'Roadmap Period',
                    subtitle: '6-Month Dev Roadmap · 2026',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Storage section
            _buildSectionLabel(Icons.save_rounded, 'Storage'),
            const SizedBox(height: 16),
            _buildGlassCard(
              child: Column(
                children: [
                  const _SettingsRow(
                    icon: Icons.devices_rounded,
                    title: 'Data Storage',
                    subtitle:
                      'Progress is saved locally on this device via SharedPreferences.',
                  ),
                  Divider(color: DuebitsColors.border, height: 24),
                  _SettingsRow(
                    icon: Icons.copy_rounded,
                    title: 'Export Progress',
                    subtitle: 'Copy your completed task IDs to clipboard.',
                    trailing: _buildActionButton(
                      label: 'Copy',
                      onTap: () {
                        final data = jsonEncode({
                          'frontend': _completedTasks.value.toList(),
                          'backend': _completedBackendTasks.value.toList(),
                          'devops': _completedDevopsTasks.value.toList(),
                        });
                        Clipboard.setData(ClipboardData(text: data));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Progress exported (${_completedTasks.value.length + _completedBackendTasks.value.length + _completedDevopsTasks.value.length} tasks) to clipboard'),
                            backgroundColor: DuebitsColors.bgSurface,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const AppFooter(),
          ],
        ),
      ),
    );
  }

  void _showResetConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DuebitsColors.bgSurface,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Reset All Progress?',
          style: TextStyle(color: DuebitsColors.textPrimary),
        ),
        content: Text(
          'This will clear all completed tasks and your streak. This action cannot be undone.',
          style: TextStyle(color: DuebitsColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(color: DuebitsColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _resetAllData();
            },
            child: Text(
              'Reset',
              style: TextStyle(color: DuebitsColors.rose),
            ),
          ),
        ],
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  SHARED HELPERS
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    Widget? trailing,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: DuebitsColors.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DuebitsColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 22),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: DuebitsColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: child,
    );
  }

  Widget _buildSectionLabel(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: DuebitsColors.textMuted),
        const SizedBox(width: 8),
        Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: DuebitsColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDangerButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: DuebitsColors.roseSoft,
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: DuebitsColors.rose.withOpacity(0.2)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: DuebitsColors.rose,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: DuebitsColors.greenPriSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: DuebitsColors.greenPri.withOpacity(0.2)),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: DuebitsColors.greenPri,
            ),
          ),
        ),
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  BUILD
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DuebitsColors.bgVoid,
      body: Stack(
        children: [
          const RepaintBoundary(
            child: AuroraBackground(),
          ),
          ConfettiOverlay(trigger: _confettiTrigger),
          Row(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: AppStateService().isBrowserFullscreen,
                builder: (context, isFullscreen, _) {
                  if (isFullscreen) return const SizedBox.shrink();
                  return ValueListenableBuilder<String>(
                    valueListenable: _sidebarTab,
                    builder: (context, sidebarTab, _) {
                      return Sidebar(
                        activeTab: sidebarTab,
                        onTabChange: (tab) => _sidebarTab.value = tab,
                      );
                    },
                  );
                },
              ),
              Expanded(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _sidebarTab,
                    _activePhase,
                    _activeBackendPhase,
                    _activeDevopsPhase,
                    _completedTasks,
                    _completedBackendTasks,
                    _completedDevopsTasks,
                  ]),
                  builder: (context, _) {
                    final String targetMode;
                    if (_sidebarTab.value == 'dashboard' || _sidebarTab.value == 'progress') {
                      targetMode = _dashboardMode;
                    } else if (_sidebarTab.value == 'roadmap') {
                      targetMode = 'frontend';
                    } else if (_sidebarTab.value == 'backend') {
                      targetMode = 'backend';
                    } else if (_sidebarTab.value == 'devops') {
                      targetMode = 'devops';
                    } else {
                      targetMode = 'frontend';
                    }

                    final List<String> allIds;
                    if (targetMode == 'backend') {
                      allIds = _getBackendAllTaskIds();
                    } else if (targetMode == 'devops') {
                      allIds = _getDevopsAllTaskIds();
                    } else {
                      allIds = _getAllTaskIds();
                    }
                    final int totalCount = allIds.length;

                    final Set<String> completedSet;
                    if (targetMode == 'backend') {
                      completedSet = _completedBackendTasks.value;
                    } else if (targetMode == 'devops') {
                      completedSet = _completedDevopsTasks.value;
                    } else {
                      completedSet = _completedTasks.value;
                    }
                    final int doneCount = completedSet.length;
                    final int remainCount = totalCount - doneCount;
                    final int pct = totalCount > 0 ? (doneCount * 100 ~/ totalCount) : 0;

                    final List<PhaseProgress> phaseProgress;
                    if (targetMode == 'backend') {
                      phaseProgress = _calcBackendPhaseProgress();
                    } else if (targetMode == 'devops') {
                      phaseProgress = _calcDevopsPhaseProgress();
                    } else {
                      phaseProgress = _calcPhaseProgress();
                    }

                    final String currentFocus;
                    if (targetMode == 'backend') {
                      currentFocus = _getBackendCurrentFocus();
                    } else if (targetMode == 'devops') {
                      currentFocus = _getDevopsCurrentFocus();
                    } else {
                      currentFocus = _getCurrentFocus();
                    }

                    final int activePhaseIndex;
                    if (targetMode == 'backend') {
                      activePhaseIndex = _activeBackendPhase.value;
                    } else if (targetMode == 'devops') {
                      activePhaseIndex = _activeDevopsPhase.value;
                    } else {
                      activePhaseIndex = _activePhase.value;
                    }

                    final List<models.Phase> activeRoadmap;
                    if (targetMode == 'backend') {
                      activeRoadmap = backendRoadmapData;
                    } else if (targetMode == 'devops') {
                      activeRoadmap = devopsRoadmapData;
                    } else {
                      activeRoadmap = roadmapData;
                    }
                    final models.Phase activePhaseData = activeRoadmap[activePhaseIndex];

                    return _buildMainContent(
                      pct: pct,
                      streak: _streak,
                      currentFocus: currentFocus,
                      remainCount: remainCount,
                      doneCount: doneCount,
                      totalCount: totalCount,
                      phaseProgress: phaseProgress,
                      activePhaseData: activePhaseData,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  //  BENTO GRID DASHBOARD METHODS
  // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

  List<models.RoadmapTask> _getNextThreeTasks() {
    final String mode = _dashboardMode;
    final List<models.Phase> activeRoadmap = mode == 'backend'
        ? backendRoadmapData
        : (mode == 'devops' ? devopsRoadmapData : roadmapData);
    final Set<String> completedSet = mode == 'backend'
        ? _completedBackendTasks.value
        : (mode == 'devops' ? _completedDevopsTasks.value : _completedTasks.value);

    final List<models.RoadmapTask> nextTasks = [];
    for (final phase in activeRoadmap) {
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            if (!completedSet.contains(task.id)) {
              nextTasks.add(task);
              if (nextTasks.length == 3) return nextTasks;
            }
          }
        }
      }
    }
    return nextTasks;
  }

  void _toggleDashboardTask(String taskId) {
    final String mode = _dashboardMode;
    if (mode == 'backend') {
      _handleToggleBackendTask(taskId);
    } else if (mode == 'devops') {
      _handleToggleDevopsTask(taskId);
    } else {
      _handleToggleTask(taskId);
    }
  }

  void _navigateToTaskInRoadmap(String taskId) {
    final String mode = _dashboardMode;
    final List<models.Phase> activeRoadmap = mode == 'backend'
        ? backendRoadmapData
        : (mode == 'devops' ? devopsRoadmapData : roadmapData);

    for (int phaseIdx = 0; phaseIdx < activeRoadmap.length; phaseIdx++) {
      final phase = activeRoadmap[phaseIdx];
      for (final week in phase.weeks) {
        for (final section in week.sections) {
          for (final task in section.tasks) {
            if (task.id == taskId) {
              setState(() {
                if (mode == 'backend') {
                  _activeBackendPhase.value = phaseIdx;
                  _sidebarTab.value = 'backend';
                } else if (mode == 'devops') {
                  _activeDevopsPhase.value = phaseIdx;
                  _sidebarTab.value = 'devops';
                } else {
                  _activePhase.value = phaseIdx;
                  _sidebarTab.value = 'roadmap';
                }
              });
              return;
            }
          }
        }
      }
    }
  }



  Widget _buildBentoHeroProgressCard(int pct, String currentFocus, int remainCount) {
    return _buildGlassCard(
      child: Row(
        children: [
          SizedBox(
            width: 90,
            height: 90,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: pct / 100,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.04),
                  color: DuebitsColors.greenPri,
                ),
                Text(
                  '$pct%',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR PROGRESS PORTAL',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: DuebitsColors.greenPri,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Excellent momentum! You are advancing quickly through your learning phases.',
                  style: TextStyle(
                    fontSize: 13,
                    color: DuebitsColors.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '$remainCount tasks left to finish this roadmap mode.',
                  style: TextStyle(
                    fontSize: 11,
                    color: DuebitsColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoChecklistCard() {
    final nextTasks = _getNextThreeTasks();
    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel(Icons.checklist_rounded, 'Next Up (Daily Focus)'),
          const SizedBox(height: 16),
          if (nextTasks.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'All tasks completed! You\'re fully hired. 🎉',
                  style: TextStyle(color: DuebitsColors.textSecondary, fontSize: 13),
                ),
              ),
            )
          else
            Column(
              children: nextTasks.map((task) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => _navigateToTaskInRoadmap(task.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.02),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: DuebitsColors.border),
                        ),
                        child: Row(
                          children: [
                            _BentoCheckbox(
                              onTap: () => _toggleDashboardTask(task.id),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: DuebitsColors.textPrimary,
                                    ),
                                  ),
                                  if (task.desc.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      task.desc,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: DuebitsColors.textMuted,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 10,
                              color: DuebitsColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildBentoDashboardContent({
    required int pct,
    required int streak,
    required String currentFocus,
    required int remainCount,
    required int doneCount,
    required int totalCount,
    required List<PhaseProgress> phaseProgress,
  }) {
    final String mode = _dashboardMode;
    final List<models.Phase> activeRoadmap = mode == 'backend'
        ? backendRoadmapData
        : (mode == 'devops' ? devopsRoadmapData : roadmapData);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isNarrow = MediaQuery.of(context).size.width < 1050;

        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isNarrow ? 24 : 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row
                if (isNarrow) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Core Workspace',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textPrimary,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        mode == 'backend'
                            ? 'Welcome back! Java & Spring Boot overview.'
                            : (mode == 'devops'
                                ? 'Welcome back! DevOps & Cloud overview.'
                                : 'Welcome back! Here\'s your overview.'),
                        style: TextStyle(
                          fontSize: 15,
                          color: DuebitsColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const LiveClockIST(),
                          const Spacer(),
                          _buildQuickAction(
                            icon: Icons.swap_horiz_rounded,
                            label: 'Swap View',
                            color: DuebitsColors.greenPri,
                            onTap: () => setState(() => _showDashboard = false),
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Core Workspace',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: DuebitsColors.textPrimary,
                                letterSpacing: -0.6,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              mode == 'backend'
                                  ? 'Welcome back! Java & Spring Boot overview.'
                                  : (mode == 'devops'
                                      ? 'Welcome back! DevOps & Cloud overview.'
                                      : 'Welcome back! Here\'s your overview.'),
                              style: TextStyle(
                                fontSize: 15,
                                color: DuebitsColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const LiveClockIST(),
                      const SizedBox(width: 24),
                      _buildQuickAction(
                        icon: Icons.swap_horiz_rounded,
                        label: 'Swap View',
                        color: DuebitsColors.greenPri,
                        onTap: () => setState(() => _showDashboard = false),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),

                // Mode Switcher
                _buildDashboardModeSelector(),
                const SizedBox(height: 24),

                // Stat cards row
                if (isNarrow) ...[
                  Column(
                    children: [
                      Row(
                        children: [
                          _buildStatCard(
                            icon: Icons.check_circle_outline_rounded,
                            label: 'Completed',
                            value: '$doneCount',
                            color: DuebitsColors.greenPri,
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            icon: Icons.pending_actions_rounded,
                            label: 'Remaining',
                            value: '$remainCount',
                            color: DuebitsColors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _buildStatCard(
                            icon: Icons.local_fire_department_rounded,
                            label: 'Day Streak',
                            value: '$streak',
                            color: DuebitsColors.orange,
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: DuebitsColors.orangeSoft,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.shield_rounded, color: DuebitsColors.orange, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$_shields',
                                    style: TextStyle(
                                      color: DuebitsColors.orange,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          _buildStatCard(
                            icon: Icons.percent_rounded,
                            label: 'Progress',
                            value: '$pct%',
                            color: DuebitsColors.purple,
                          ),
                        ],
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      _buildStatCard(
                        icon: Icons.check_circle_outline_rounded,
                        label: 'Completed',
                        value: '$doneCount',
                        color: DuebitsColors.greenPri,
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        icon: Icons.pending_actions_rounded,
                        label: 'Remaining',
                        value: '$remainCount',
                        color: DuebitsColors.orange,
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        icon: Icons.local_fire_department_rounded,
                        label: 'Day Streak',
                        value: '$streak',
                        color: DuebitsColors.orange,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: DuebitsColors.orangeSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.shield_rounded, color: DuebitsColors.orange, size: 12),
                              const SizedBox(width: 4),
                              Text(
                                '$_shields',
                                style: TextStyle(
                                  color: DuebitsColors.orange,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        icon: Icons.percent_rounded,
                        label: 'Progress',
                        value: '$pct%',
                        color: DuebitsColors.purple,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                // Bento Grid Rows
                if (isNarrow) ...[
                  _buildBentoHeroProgressCard(pct, currentFocus, remainCount),
                  const SizedBox(height: 20),
                  _buildGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionLabel(
                            Icons.local_fire_department_rounded, 'Streak Flame'),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '$streak',
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w800,
                                    color: DuebitsColors.orange,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'days',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: DuebitsColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: DuebitsColors.orange.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: DuebitsColors.orange.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.shield_rounded,
                                    color: DuebitsColors.orange,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$_shields Freeze${_shields == 1 ? "" : "s"}',
                                    style: TextStyle(
                                      color: DuebitsColors.orange,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          streak > 0
                              ? 'Keep the momentum going! 🔥'
                              : 'Complete a task to start your streak!',
                          style: TextStyle(
                            fontSize: 13,
                            color: DuebitsColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildBentoChecklistCard(),
                  const SizedBox(height: 20),
                  _buildGlassCard(
                    child: _BentoBrowserSearch(),
                  ),
                ] else ...[
                  // Bento Grid Row 1: Hero Progress + Streak
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildBentoHeroProgressCard(pct, currentFocus, remainCount),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            _buildGlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildSectionLabel(
                                      Icons.local_fire_department_rounded, 'Streak Flame'),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            '$streak',
                                            style: TextStyle(
                                              fontSize: 48,
                                              fontWeight: FontWeight.w800,
                                              color: DuebitsColors.orange,
                                              height: 1,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'days',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: DuebitsColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: DuebitsColors.orange.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: DuebitsColors.orange.withValues(alpha: 0.3)),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.shield_rounded,
                                              color: DuebitsColors.orange,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '$_shields Freeze${_shields == 1 ? "" : "s"}',
                                              style: TextStyle(
                                                color: DuebitsColors.orange,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    streak > 0
                                        ? 'Keep the momentum going! 🔥'
                                        : 'Complete a task to start your streak!',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: DuebitsColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Bento Grid Row 2: Daily Focus Checklist + Gemini Quick Chat
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: _buildBentoChecklistCard(),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 2,
                        child: _buildGlassCard(
                          child: _BentoBrowserSearch(),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 28),

                // Phase overview
                _buildSectionLabel(
                    Icons.format_list_bulleted_rounded, 'Phase Overview'),
                const SizedBox(height: 16),
                ...List.generate(activeRoadmap.length, (i) {
                  final phase = activeRoadmap[i];
                  final progress = phaseProgress[i];
                  final accent = DuebitsColors.phaseAccents[i];
                  return _PhaseOverviewRow(
                    index: i,
                    phase: phase,
                    progress: progress,
                    accent: accent,
                    onTap: () => setState(() {
                      if (mode == 'backend') {
                        _activeBackendPhase.value = i;
                        _sidebarTab.value = 'backend';
                      } else if (mode == 'devops') {
                        _activeDevopsPhase.value = i;
                        _sidebarTab.value = 'devops';
                      } else {
                        _activePhase.value = i;
                        _sidebarTab.value = 'roadmap';
                      }
                    }),
                  );
                }),
                const SizedBox(height: 40),
                const AppFooter(),
              ],
            ),
          ),
        );
      },
    );
  }


}

// ═════════════════════════════════════════════════════════════════
//  Extracted sub-widgets
// ═════════════════════════════════════════════════════════════════

class _PhaseOverviewRow extends StatefulWidget {
  final int index;
  final models.Phase phase;
  final PhaseProgress progress;
  final Color accent;
  final VoidCallback onTap;

  const _PhaseOverviewRow({
    required this.index,
    required this.phase,
    required this.progress,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_PhaseOverviewRow> createState() => _PhaseOverviewRowState();
}

class _PhaseOverviewRowState extends State<_PhaseOverviewRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _hovered
                  ? DuebitsColors.bgCardHover
                  : DuebitsColors.bgCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _hovered
                    ? widget.accent.withOpacity(0.25)
                    : DuebitsColors.border,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: widget.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      '${widget.index + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: widget.accent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.phase.headline,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: DuebitsColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.phase.number,
                        style: TextStyle(
                          fontSize: 12,
                          color: DuebitsColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 140,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 6,
                      child: Stack(
                        children: [
                          Container(color: const Color(0x0DFFFFFF)),
                          FractionallySizedBox(
                            widthFactor: widget.progress.pct / 100,
                            child: Container(
                              decoration: BoxDecoration(
                                color: widget.accent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 44,
                  child: Text(
                    '${widget.progress.pct}%',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: widget.progress.pct == 100
                          ? DuebitsColors.greenPri
                          : DuebitsColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Opacity(
                  opacity: _hovered ? 1.0 : 0.3,
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: widget.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: DuebitsColors.textMuted),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: DuebitsColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: DuebitsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 16),
          trailing!,
        ],
      ],
    );
  }
}



class _YouTubeApiKeyField extends StatefulWidget {
  @override
  State<_YouTubeApiKeyField> createState() => _YouTubeApiKeyFieldState();
}

class _YouTubeApiKeyFieldState extends State<_YouTubeApiKeyField> {
  final _controller = TextEditingController();
  bool _saved = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _loadKey();
  }

  Future<void> _loadKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString('duebits-youtube-api-key') ?? '';
    _controller.text = key;
    if (key.isNotEmpty) setState(() => _saved = true);
  }

  Future<void> _saveKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('duebits-youtube-api-key', _controller.text.trim());
    setState(() => _saved = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('YouTube API key saved!'),
          backgroundColor: DuebitsColors.bgSurface,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SettingsRow(
          icon: Icons.key_rounded,
          title: 'YouTube API Key',
          subtitle:
              'Your YouTube Data API v3 key for in-app video search',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: DuebitsColors.bgInput,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: DuebitsColors.border),
                ),
                child: TextField(
                  controller: _controller,
                  obscureText: _obscure,
                  style: TextStyle(
                    fontSize: 13,
                    color: DuebitsColors.textPrimary,
                    fontFamily: 'monospace',
                  ),
                  decoration: InputDecoration(
                    hintText: 'Paste your YouTube API key here...',
                    hintStyle:
                        TextStyle(color: DuebitsColors.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 18,
                        color: DuebitsColors.textMuted,
                      ),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                  ),
                  onChanged: (_) =>
                      setState(() => _saved = false),
                ),
              ),
            ),
            const SizedBox(width: 12),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _saveKey,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: _saved
                        ? DuebitsColors.greenPriSoft
                        : const Color(0xFFFF0000).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _saved
                          ? DuebitsColors.greenPri.withOpacity(0.2)
                          : const Color(0xFFFF0000).withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _saved
                            ? Icons.check_rounded
                            : Icons.save_rounded,
                        size: 14,
                        color: _saved
                            ? DuebitsColors.greenPri
                            : const Color(0xFFFF0000),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _saved ? 'Saved' : 'Save',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _saved
                              ? DuebitsColors.greenPri
                              : const Color(0xFFFF0000),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  2FA Setup Widget
// ═════════════════════════════════════════════════════════════════

const _twoFaEnabledPref = 'duebits-2fa-enabled';
const _twoFaSecretPref = 'duebits-2fa-secret';

class _TwoFactorSetupField extends StatefulWidget {
  @override
  State<_TwoFactorSetupField> createState() => _TwoFactorSetupFieldState();
}

class _TwoFactorSetupFieldState extends State<_TwoFactorSetupField> {
  bool _enabled = false;
  String _secret = '';
  bool _loading = true;
  bool _showSetup = false;
  String _generatedSecret = '';
  final _confirmController = TextEditingController();
  String? _confirmError;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_twoFaEnabledPref) ?? false;
    _secret = prefs.getString(_twoFaSecretPref) ?? '';
    setState(() => _loading = false);
  }

  String _generateSecret() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    final rand = math.Random.secure();
    return List.generate(32, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  String _buildOtpAuthUri(String secret) {
    return 'otpauth://totp/DUEBITS:user?secret=$secret&issuer=DUEBITS&algorithm=SHA1&digits=6&period=30';
  }

  void _startSetup() {
    _generatedSecret = _generateSecret();
    _confirmController.clear();
    _confirmError = null;
    _confirmed = false;
    setState(() => _showSetup = true);
  }

  void _confirmCode() {
    final code = _confirmController.text.trim();
    if (code.length != 6) {
      setState(() => _confirmError = 'Enter a 6-digit code');
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final expected = OTP.generateTOTPCodeString(
      _generatedSecret,
      now,
      algorithm: Algorithm.SHA1,
      isGoogle: true,
      length: 6,
    );
    final prev = OTP.generateTOTPCodeString(
      _generatedSecret,
      now - 30000,
      algorithm: Algorithm.SHA1,
      isGoogle: true,
      length: 6,
    );

    if (code == expected || code == prev) {
      setState(() {
        _confirmed = true;
        _confirmError = null;
      });
    } else {
      setState(() => _confirmError = 'Code doesn\'t match. Try again.');
    }
  }

  Future<void> _enable2FA() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_twoFaEnabledPref, true);
    await prefs.setString(_twoFaSecretPref, _generatedSecret);
    setState(() {
      _enabled = true;
      _secret = _generatedSecret;
      _showSetup = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Two-Factor Authentication enabled!'),
          backgroundColor: DuebitsColors.bgSurface,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _disable2FA() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DuebitsColors.bgSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Disable 2FA?',
          style: TextStyle(color: DuebitsColors.textPrimary),
        ),
        content: Text(
          'This will remove the lock screen. You can re-enable it later.',
          style: TextStyle(color: DuebitsColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel',
                style: TextStyle(color: DuebitsColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Disable',
                style: TextStyle(color: DuebitsColors.rose)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_twoFaEnabledPref, false);
    await prefs.remove(_twoFaSecretPref);
    setState(() {
      _enabled = false;
      _secret = '';
      _showSetup = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Two-Factor Authentication disabled.'),
          backgroundColor: DuebitsColors.bgSurface,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(
            color: DuebitsColors.greenPri,
            strokeWidth: 2,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status row
        Row(
          children: [
            Icon(
              _enabled ? Icons.verified_user_rounded : Icons.shield_outlined,
              size: 20,
              color: _enabled ? DuebitsColors.greenPri : DuebitsColors.textMuted,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'App Lock with Google Authenticator',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: DuebitsColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _enabled
                        ? 'Enabled — a 6-digit code is required on app launch'
                        : 'Disabled — anyone can open DUEBITS',
                    style: TextStyle(
                      fontSize: 12,
                      color: DuebitsColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            if (_enabled)
              _buildDisableButton()
            else
              _buildEnableButton(),
          ],
        ),

        // Setup flow
        if (_showSetup && !_enabled) ...[
          Divider(color: DuebitsColors.border, height: 32),
          _buildSetupFlow(),
        ],
      ],
    );
  }

  Widget _buildEnableButton() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _startSetup,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: DuebitsColors.greenPriSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: DuebitsColors.greenPri.withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_rounded, size: 14, color: DuebitsColors.greenPri),
              SizedBox(width: 6),
              Text(
                'Enable 2FA',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: DuebitsColors.greenPri,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisableButton() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _disable2FA,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: DuebitsColors.roseSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: DuebitsColors.rose.withOpacity(0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_open_rounded, size: 14, color: DuebitsColors.rose),
              SizedBox(width: 6),
              Text(
                'Disable 2FA',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: DuebitsColors.rose,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetupFlow() {
    final uri = _buildOtpAuthUri(_generatedSecret);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step 1: QR Code
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: DuebitsColors.greenPri.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text('1',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: DuebitsColors.greenPri,
                    )),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Scan this QR code with Google Authenticator',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: DuebitsColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: QrImageView(
              data: uri,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF1a1a2e),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF1a1a2e),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Manual key
        Center(
          child: Column(
            children: [
              Text(
                'Or enter this key manually:',
                style: TextStyle(fontSize: 11, color: DuebitsColors.textMuted),
              ),
              const SizedBox(height: 6),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _generatedSecret));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Secret key copied to clipboard'),
                        backgroundColor: DuebitsColors.bgSurface,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: DuebitsColors.bgInput,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: DuebitsColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _generatedSecret.replaceAllMapped(
                              RegExp(r'.{4}'), (m) => '${m[0]} '),
                          style: TextStyle(
                            fontSize: 13,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                            color: DuebitsColors.greenPri,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.copy_rounded,
                            size: 14, color: DuebitsColors.textMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Step 2: Confirm
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: _confirmed
                    ? DuebitsColors.greenPri.withOpacity(0.1)
                    : DuebitsColors.purple.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: _confirmed
                    ? Icon(Icons.check_rounded,
                        size: 14, color: DuebitsColors.greenPri)
                    : Text('2',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.purple,
                        )),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              _confirmed
                  ? 'Code verified!'
                  : 'Enter the 6-digit code from your authenticator',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _confirmed
                    ? DuebitsColors.greenPri
                    : DuebitsColors.textPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (!_confirmed)
          Row(
            children: [
              SizedBox(
                width: 200,
                child: Container(
                  decoration: BoxDecoration(
                    color: DuebitsColors.bgInput,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _confirmError != null
                          ? DuebitsColors.rose.withOpacity(0.5)
                          : DuebitsColors.border,
                    ),
                  ),
                  child: TextField(
                    controller: _confirmController,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: DuebitsColors.textPrimary,
                      letterSpacing: 8,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '000000',
                      hintStyle: TextStyle(
                        color: DuebitsColors.textDim,
                        letterSpacing: 8,
                      ),
                      border: InputBorder.none,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onSubmitted: (_) => _confirmCode(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: _confirmCode,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: DuebitsColors.purpleSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: DuebitsColors.purple.withOpacity(0.2),
                      ),
                    ),
                    child: Text(
                      'Verify',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: DuebitsColors.purple,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (_confirmError != null) ...[
          const SizedBox(height: 8),
          Text(
            _confirmError!,
            style:
                TextStyle(fontSize: 12, color: DuebitsColors.rose),
          ),
        ],

        // Step 3: Activate
        if (_confirmed) ...[
          const SizedBox(height: 20),
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: DuebitsColors.greenPri.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text('3',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: DuebitsColors.greenPri,
                      )),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Activate two-factor authentication',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: DuebitsColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _enable2FA,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [DuebitsColors.greenPri, Color(0xFF0ECF8E)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: DuebitsColors.greenPri.withOpacity(0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.security_rounded,
                        size: 16, color: DuebitsColors.bgVoid),
                    SizedBox(width: 8),
                    Text(
                      'Activate 2FA',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: DuebitsColors.bgVoid,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Phone Auto-Unlock Setup Widget
// ═════════════════════════════════════════════════════════════════

const _phoneUnlockEnabledPref = 'duebits-phone-unlock-enabled';
const _phoneServerUrlPref = 'duebits-phone-server-url';
const _phoneDeviceIdPref = 'duebits-phone-device-id';
const _phoneSharedSecretPref = 'duebits-phone-shared-secret';
const _defaultServerUrl = '';

class _PhoneUnlockSetupField extends StatefulWidget {
  final VoidCallback? onSyncComplete;
  const _PhoneUnlockSetupField({this.onSyncComplete});

  @override
  State<_PhoneUnlockSetupField> createState() => _PhoneUnlockSetupFieldState();
}

class _PhoneUnlockSetupFieldState extends State<_PhoneUnlockSetupField> {
  final http.Client _client = http.Client();
  bool _enabled = false;
  bool _loading = true;
  bool _showSetup = false;
  String _serverUrl = '';
  String _deviceId = '';
  String _sharedSecret = '';
  String _pairingStatus = '';
  bool _paired = false;

  // Server URL input
  final _serverController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_phoneUnlockEnabledPref) ?? false;
    _serverUrl = prefs.getString(_phoneServerUrlPref) ?? _defaultServerUrl;
    _deviceId = prefs.getString(_phoneDeviceIdPref) ?? '';
    _sharedSecret = prefs.getString(_phoneSharedSecretPref) ?? '';
    _serverController.text = _serverUrl.isEmpty ? _defaultServerUrl : _serverUrl;

    if (_enabled && _deviceId.isNotEmpty) {
      _paired = true;
    } else if (!_enabled) {
      // Clear stale pairing data if unlock is disabled
      _deviceId = '';
      _sharedSecret = '';
    }

    setState(() => _loading = false);
  }

  String _generateSecret() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final rand = math.Random.secure();
    return List.generate(48, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  String _generateDeviceId() {
    return 'desktop_${DateTime.now().millisecondsSinceEpoch}_${math.Random.secure().nextInt(99999)}';
  }

  Future<void> _startSetup() async {
    final url = _serverController.text.trim();
    if (url.isEmpty) {
      _showMsg('Enter the server URL first');
      return;
    }

    // Test server connection
    setState(() => _pairingStatus = 'Connecting to server...');
    try {
      final resp = await _client.get(Uri.parse('$url/health'),
          headers: {'ngrok-skip-browser-warning': '1'})
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) {
        setState(() => _pairingStatus = 'Server not responding');
        return;
      }
    } catch (e) {
      setState(() => _pairingStatus = 'Cannot reach server at $url');
      return;
    }

    // Generate pairing data
    final deviceId = _generateDeviceId();
    final secret = _generateSecret();

    // Register pairing on server
    try {
      final resp = await _client.post(
        Uri.parse('$url/pair/register'),
        headers: {'Content-Type': 'application/json', 'ngrok-skip-browser-warning': '1'},
        body: jsonEncode({
          'device_id': deviceId,
          'shared_secret': secret,
        }),
      );

      if (resp.statusCode == 200) {
        setState(() {
          _serverUrl = url;
          _deviceId = deviceId;
          _sharedSecret = secret;
          _showSetup = true;
          _pairingStatus = 'Show QR code to your phone app';
        });
      } else {
        setState(() => _pairingStatus = 'Server error');
      }
    } catch (e) {
      setState(() => _pairingStatus = 'Registration failed: $e');
    }
  }

  String _buildPairingQRData() {
    final encoded = Uri.encodeComponent(_serverUrl);
    return 'duebits://pair?server=$encoded&device_id=$_deviceId&secret=$_sharedSecret';
  }

  Future<void> _checkPaired() async {
    try {
      final resp = await _client.get(
        Uri.parse('$_serverUrl/pair/status?device_id=$_deviceId'),
        headers: {'ngrok-skip-browser-warning': '1'},
      ).timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data['status'] == 'paired') {
          // Save to prefs (including phone_id for auto re-registration)
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_phoneUnlockEnabledPref, true);
          await prefs.setString(_phoneServerUrlPref, _serverUrl);
          await prefs.setString(_phoneDeviceIdPref, _deviceId);
          await prefs.setString(_phoneSharedSecretPref, _sharedSecret);
          final phoneId = data['phone_id'] as String? ?? '';
          if (phoneId.isNotEmpty) {
            await prefs.setString('duebits-phone-paired-phone-id', phoneId);
          }

          setState(() {
            _enabled = true;
            _paired = true;
            _showSetup = false;
            _pairingStatus = '';
          });

          // Start the trackpad receiver service immediately upon successful pairing
          TrackpadReceiverService().start(serverUrl: _serverUrl, deviceId: _deviceId);

          _showMsg('Phone paired successfully! Auto-unlock is active.');
        } else {
          _showMsg('Phone hasn\'t scanned the QR code yet');
        }
      }
    } catch (e) {
      _showMsg('Cannot check pairing: $e');
    }
  }

  Future<void> _disable() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DuebitsColors.bgSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Disable Phone Unlock?',
          style: TextStyle(color: DuebitsColors.textPrimary),
        ),
        content: Text(
          'This will remove the phone pairing. You\'ll need to re-scan the QR code to enable it again.',
          style: TextStyle(color: DuebitsColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel',
                style: TextStyle(color: DuebitsColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Disable',
                style: TextStyle(color: DuebitsColors.rose)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Notify server
    try {
      await _client.delete(Uri.parse('$_serverUrl/pair?device_id=$_deviceId'),
          headers: {'ngrok-skip-browser-warning': '1'});
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_phoneUnlockEnabledPref, false);
    await prefs.remove(_phoneServerUrlPref);
    await prefs.remove(_phoneDeviceIdPref);
    await prefs.remove(_phoneSharedSecretPref);

    // Stop the trackpad receiver service since phone unlock is disabled
    TrackpadReceiverService().stop();

    setState(() {
      _enabled = false;
      _paired = false;
      _showSetup = false;
      _serverUrl = '';
      _deviceId = '';
      _sharedSecret = '';
      _pairingStatus = '';
      _serverController.clear();
    });

    _showMsg('Phone unlock disabled');
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: DuebitsColors.bgSurface,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  void dispose() {
    _client.close();
    _serverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(
            color: DuebitsColors.greenPri, strokeWidth: 2),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status row
        Row(
          children: [
            Icon(
              _paired ? Icons.phone_android_rounded : Icons.phonelink_off_rounded,
              size: 20,
              color: _paired ? DuebitsColors.purple : DuebitsColors.textMuted,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Automatic Phone Unlock',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: DuebitsColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _paired
                        ? 'Enabled — desktop auto-unlocks via phone approval'
                        : 'Disabled — pair your phone for hands-free unlock',
                    style: TextStyle(
                      fontSize: 12,
                      color: DuebitsColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            if (_paired)
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: _disable,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: DuebitsColors.roseSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: DuebitsColors.rose.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.link_off_rounded, size: 14, color: DuebitsColors.rose),
                        SizedBox(width: 6),
                        Text('Unpair', style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600,
                          color: DuebitsColors.rose)),
                      ],
                    ),
                  ),
                ),
              )
            else if (!_showSetup)
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () => setState(() => _showSetup = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: DuebitsColors.purpleSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: DuebitsColors.purple.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.phone_android_rounded, size: 14,
                            color: DuebitsColors.purple),
                        SizedBox(width: 6),
                        Text('Setup', style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600,
                          color: DuebitsColors.purple)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),

        if (_showSetup && !_paired) ...[
          Divider(color: DuebitsColors.border, height: 32),
          _buildSetupFlow(),
        ],

        if (_paired) ...[
          Divider(color: DuebitsColors.border, height: 32),
          _buildPairedInfo(),
        ],
      ],
    );
  }

  Widget _buildSetupFlow() {
    final hasQR = _deviceId.isNotEmpty && _sharedSecret.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Step 1: Server URL
        _stepHeader(1, 'Enter server URL', !hasQR),
        const SizedBox(height: 12),
        if (!hasQR) ...[
          Text(
            'Start the DUEBITS auth server, then enter its URL below.',
            style: TextStyle(fontSize: 11, color: DuebitsColors.textMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: DuebitsColors.bgInput,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: DuebitsColors.border),
                  ),
                  child: TextField(
                    controller: _serverController,
                    style: TextStyle(
                      fontSize: 13,
                      color: DuebitsColors.textPrimary,
                      fontFamily: 'monospace',
                    ),
                    decoration: InputDecoration(
                      hintText: _defaultServerUrl,
                      hintStyle: TextStyle(color: DuebitsColors.textMuted),
                      border: InputBorder.none,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: _startSetup,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: DuebitsColors.purpleSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: DuebitsColors.purple.withOpacity(0.2)),
                    ),
                    child: Text('Connect', style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600,
                      color: DuebitsColors.purple)),
                  ),
                ),
              ),
            ],
          ),
          if (_pairingStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_pairingStatus,
                style: TextStyle(fontSize: 11, color: DuebitsColors.textMuted)),
          ],
        ],

        // Step 2: QR Code
        if (hasQR) ...[
          const SizedBox(height: 20),
          _stepHeader(2, 'Scan with DUEBITS Phone app', true),
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: _buildPairingQRData(),
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Open DUEBITS Phone app → Scan QR Code to Pair',
              style: TextStyle(fontSize: 11, color: DuebitsColors.textMuted),
            ),
          ),
          const SizedBox(height: 20),

          // Step 3: Verify pairing
          _stepHeader(3, 'Verify pairing', true),
          const SizedBox(height: 12),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _checkPaired,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [DuebitsColors.purple, Color(0xFF7C3AED)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: DuebitsColors.purple.withOpacity(0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Check Pairing', style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPairedInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: DuebitsColors.greenPri,
                boxShadow: [
                  BoxShadow(
                    color: DuebitsColors.greenPri.withOpacity(0.5),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text('Paired & Active', style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: DuebitsColors.greenPri)),
          ],
        ),
        const SizedBox(height: 12),
        _infoRow('Server', _serverUrl),
        _infoRow('Device ID', _deviceId.length > 24
            ? '${_deviceId.substring(0, 24)}...' : _deviceId),
        const SizedBox(height: 12),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () async {
              _showMsg('Syncing with phone...');
              final success = await SyncService().syncData();
              _showMsg(success ? 'Sync successful!' : 'Sync failed. Server unreachable.');
              // Trigger reload
              widget.onSyncComplete?.call(); // Triggers a reload of dashboard state if available
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: DuebitsColors.greenPriSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: DuebitsColors.greenPri.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.sync_rounded, size: 14, color: DuebitsColors.greenPri),
                  SizedBox(width: 8),
                  Text('Sync Now', style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: DuebitsColors.greenPri)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'When the app starts, it sends an unlock request to the server. '
          'Your phone receives and auto-approves it, unlocking the desktop app instantly.',
          style: TextStyle(fontSize: 11, color: DuebitsColors.textMuted),
        ),
      ],
    );
  }

  Widget _stepHeader(int num, String text, bool active) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: active
                ? DuebitsColors.purple.withOpacity(0.1)
                : DuebitsColors.bgElevated,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text('$num', style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w700,
              color: active ? DuebitsColors.purple : DuebitsColors.textMuted)),
          ),
        ),
        const SizedBox(width: 10),
        Text(text, style: TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600,
          color: active ? DuebitsColors.textPrimary : DuebitsColors.textMuted)),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label, style: TextStyle(
              fontSize: 11, color: DuebitsColors.textMuted)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(
              fontSize: 11, color: DuebitsColors.textSecondary,
              fontFamily: 'monospace'),
              overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Intro Audio Setup Widget
// ═════════════════════════════════════════════════════════════════

class _IntroAudioSetupField extends StatefulWidget {
  const _IntroAudioSetupField();

  @override
  State<_IntroAudioSetupField> createState() => _IntroAudioSetupFieldState();
}

class _IntroAudioSetupFieldState extends State<_IntroAudioSetupField> {
  final _pathController = TextEditingController();
  double _volume = 20.0;
  bool _saved = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('duebits-intro-audio-path') ?? '';
    final volume = prefs.getDouble('duebits-intro-audio-volume') ?? 0.2;
    setState(() {
      _pathController.text = path;
      _volume = volume * 100.0;
      _saved = true;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('duebits-intro-audio-path', _pathController.text.trim());
    await prefs.setDouble('duebits-intro-audio-volume', _volume / 100.0);
    setState(() => _saved = true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Intro Audio settings saved!'),
          backgroundColor: DuebitsColors.bgSurface,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'wav', 'webm', 'mp4', 'ogg', 'aac', 'm4a'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _pathController.text = result.files.single.path!;
          _saved = false;
        });
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
    }
  }

  @override
  void dispose() {
    _pathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SettingsRow(
          icon: Icons.music_note_rounded,
          title: 'Intro Audio Path & Volume',
          subtitle: 'Configure the background track played during app startup and lock screen.',
        ),
        const SizedBox(height: 20),
        
        // Path input
        Text(
          'AUDIO FILE PATH',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: DuebitsColors.textMuted,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: DuebitsColors.bgInput,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: DuebitsColors.border),
                ),
                child: TextField(
                  controller: _pathController,
                  style: TextStyle(
                    fontSize: 13,
                    color: DuebitsColors.textPrimary,
                    fontFamily: 'monospace',
                  ),
                  decoration: InputDecoration(
                    hintText: 'Paste or browse the path to your audio/video file...',
                    hintStyle: TextStyle(color: DuebitsColors.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    suffixIcon: IconButton(
                      icon: Icon(Icons.folder_open_rounded, size: 18, color: DuebitsColors.greenPri),
                      onPressed: _pickAudioFile,
                      tooltip: 'Browse files',
                      splashRadius: 20,
                    ),
                  ),
                  onChanged: (_) => setState(() => _saved = false),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        
        // Volume Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'VOLUME LEVEL',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: DuebitsColors.textMuted,
                letterSpacing: 1,
              ),
            ),
            Text(
              '${_volume.round()}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: DuebitsColors.textSecondary,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: DuebitsColors.greenPri,
                  inactiveTrackColor: DuebitsColors.border,
                  thumbColor: Colors.white,
                  overlayColor: DuebitsColors.greenPri.withValues(alpha: 0.12),
                  trackHeight: 3,
                ),
                child: Slider(
                  value: _volume,
                  min: 0,
                  max: 100,
                  onChanged: (val) {
                    setState(() {
                      _volume = val;
                      _saved = false;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _saveSettings,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: _saved ? DuebitsColors.bgInput : DuebitsColors.greenPriSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _saved ? DuebitsColors.border : DuebitsColors.greenPri.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    _saved ? 'Saved' : 'Save Changes',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _saved ? DuebitsColors.textMuted : DuebitsColors.greenPri,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Bento Gemini Quick Chat Widget
// ═════════════════════════════════════════════════════════════════

class _BentoBrowserSearch extends StatefulWidget {
  @override
  State<_BentoBrowserSearch> createState() => _BentoBrowserSearchState();
}

class _BentoBrowserSearchState extends State<_BentoBrowserSearch> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    if (query.trim().isEmpty) return;
    AppStateService().browserInitialUrl.value = query.trim();
    AppStateService().setTab('browser');
    _searchController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.public_rounded, size: 16, color: DuebitsColors.greenPri),
            const SizedBox(width: 8),
            Text(
              'QUICK WEB SEARCH'.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
                color: DuebitsColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Search Google or type a web address to open directly in the workspace browser:',
          style: TextStyle(
            fontSize: 12,
            color: DuebitsColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: DuebitsColors.bgInput,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DuebitsColors.border),
          ),
          child: TextField(
            controller: _searchController,
            style: TextStyle(
              fontSize: 12,
              color: DuebitsColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Search or type URL...',
              hintStyle: TextStyle(color: DuebitsColors.textMuted),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              suffixIcon: IconButton(
                icon: Icon(Icons.search_rounded, size: 16, color: DuebitsColors.greenPri),
                onPressed: () => _performSearch(_searchController.text),
              ),
            ),
            onSubmitted: _performSearch,
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Bento Checklist Checkbox Widget
// ═════════════════════════════════════════════════════════════════

class _BentoCheckbox extends StatefulWidget {
  final VoidCallback onTap;
  const _BentoCheckbox({required this.onTap});

  @override
  State<_BentoCheckbox> createState() => _BentoCheckboxState();
}

class _BentoCheckboxState extends State<_BentoCheckbox> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: _isHovered ? DuebitsColors.greenPri.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            _isHovered ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
            size: 18,
            color: _isHovered ? DuebitsColors.greenPri : DuebitsColors.textMuted,
          ),
        ),
      ),
    );
  }
}
