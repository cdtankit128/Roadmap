import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/duebits_theme.dart';
import '../services/sync_service.dart';
import '../services/app_state_service.dart';

const _storageKey = 'duebits-completed';
const _streakKey = 'duebits-streak';
const _watchHistoryPref = 'duebits-youtube-watch-history';
const _dailyLogPref = 'duebits-daily-log'; // {"2026-03-04": 3, ...}

// ═════════════════════════════════════════════════════════════════
//  Tracking & Consistency Screen
// ═════════════════════════════════════════════════════════════════
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  int _streak = 0;
  int _totalCompleted = 0;
  Map<String, int> _dailyLog = {}; // date→tasks count
  List<_WatchEntry> _watchHistory = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Auto sync on opening the tracking screen
    await SyncService().syncData();

    final prefs = await SharedPreferences.getInstance();

    // Streak
    final streakRaw = prefs.getString(_streakKey);
    if (streakRaw != null) {
      try {
        final data = jsonDecode(streakRaw);
        final count = data['count'] as int;
        final lastDate = data['lastDate'] as String;
        final today = DateTime.now().toIso8601String().substring(0, 10);
        final yesterday = DateTime.now()
            .subtract(const Duration(days: 1))
            .toIso8601String()
            .substring(0, 10);
        _streak = (lastDate == today || lastDate == yesterday) ? count : 0;
      } catch (_) {}
    }

    // Completed tasks
    int totalCompleted = 0;
    final completedRaw = prefs.getString(_storageKey);
    if (completedRaw != null) {
      try {
        final list = jsonDecode(completedRaw) as List;
        totalCompleted += list.length;
      } catch (_) {}
    }
    final backendCompletedRaw = prefs.getString('duebits-backend-completed');
    if (backendCompletedRaw != null) {
      try {
        final list = jsonDecode(backendCompletedRaw) as List;
        totalCompleted += list.length;
      } catch (_) {}
    }
    final devopsCompletedRaw = prefs.getString('duebits-devops-completed');
    if (devopsCompletedRaw != null) {
      try {
        final list = jsonDecode(devopsCompletedRaw) as List;
        totalCompleted += list.length;
      } catch (_) {}
    }
    _totalCompleted = totalCompleted;

    // Total tasks count
    // We'll use _totalCompleted from the completed data

    // Daily log
    final dailyRaw = prefs.getString(_dailyLogPref);
    if (dailyRaw != null) {
      try {
        final map = jsonDecode(dailyRaw) as Map<String, dynamic>;
        _dailyLog = map.map((k, v) => MapEntry(k, v as int));
      } catch (_) {}
    }

    // YouTube watch history
    final watchRaw = prefs.getString(_watchHistoryPref);
    if (watchRaw != null) {
      try {
        final list = jsonDecode(watchRaw) as List;
        _watchHistory =
            list.map((e) => _WatchEntry.fromJson(e as Map<String, dynamic>)).toList();
      } catch (_) {}
    }

    setState(() => _loading = false);
  }


  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(
            color: DuebitsColors.greenPri, strokeWidth: 2),
      );
    }

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            _buildHeader(),
            const SizedBox(height: 28),

            // ── Stat Cards Row ──
            _buildStatCards(),
            const SizedBox(height: 28),

            // ── Two columns: Consistency Heatmap + YT Tracking ──
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth > 900) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: _buildConsistencySection()),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: _buildYTTrackingSection()),
                    ],
                  );
                }
                return Column(
                  children: [
                    _buildConsistencySection(),
                    const SizedBox(height: 24),
                    _buildYTTrackingSection(),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // ── Daily Activity Chart (bar chart) ──
            _buildDailyActivityChart(),
            const SizedBox(height: 28),

            // ── Progress Overview ──
            _buildProgressOverview(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ─── Header ────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [DuebitsColors.greenPri, DuebitsColors.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Icon(Icons.insights_rounded,
                color: DuebitsColors.bgVoid, size: 24),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tracking & Consistency',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: DuebitsColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Monitor your roadmap tasks, YouTube learning, and streak',
              style: TextStyle(
                fontSize: 13,
                color: DuebitsColors.textMuted,
              ),
            ),
          ],
        ),

      ],
    );
  }

  // ─── Stat Cards ────────────────────────────────────────────────
  Widget _buildStatCards() {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final todayCount = _dailyLog[today] ?? 0;
    final totalDays = _dailyLog.length;
    final totalWorkUnits = _dailyLog.values.fold(0, (a, b) => a + b);
    final totalYTMinutes =
        _watchHistory.fold(0, (a, e) => a + (e.totalWatchedTime > 0 ? e.totalWatchedTime : e.watchedSeconds)) ~/ 60;

    final stats = <_StatData>[
      _StatData(
        icon: Icons.local_fire_department_rounded,
        label: 'Current Streak',
        value: '$_streak day${_streak != 1 ? 's' : ''}',
        color: DuebitsColors.orange,
        bgColor: DuebitsColors.orangeSoft,
      ),
      _StatData(
        icon: Icons.today_rounded,
        label: 'Today\'s Tasks',
        value: '$todayCount task${todayCount != 1 ? 's' : ''}',
        color: DuebitsColors.greenPri,
        bgColor: DuebitsColors.greenPriSoft,
      ),
      _StatData(
        icon: Icons.calendar_month_rounded,
        label: 'Active Days',
        value: '$totalDays day${totalDays != 1 ? 's' : ''}',
        color: DuebitsColors.purple,
        bgColor: DuebitsColors.purpleSoft,
      ),
      _StatData(
        icon: Icons.task_alt_rounded,
        label: 'Total Tasks Done',
        value: '$totalWorkUnits task${totalWorkUnits != 1 ? 's' : ''}',
        color: DuebitsColors.blue,
        bgColor: DuebitsColors.blueSoft,
      ),
      _StatData(
        icon: Icons.play_circle_rounded,
        label: 'YT Watch Time',
        value: '$totalYTMinutes min',
        color: Color(0xFFFF0000),
        bgColor: Color(0x14FF0000),
      ),
      _StatData(
        icon: Icons.check_circle_rounded,
        label: 'Tasks Completed',
        value: '$_totalCompleted',
        color: DuebitsColors.emerald,
        bgColor: DuebitsColors.emeraldSoft,
      ),
    ];

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: stats
          .map((s) => SizedBox(
                width: 180,
                child: _StatCard(stat: s),
              ))
          .toList(),
    );
  }

  // ─── Consistency Heatmap (GitHub style) ────────────────────────
  Widget _buildConsistencySection() {
    return _CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.grid_on_rounded,
                  color: DuebitsColors.greenPri, size: 18),
              SizedBox(width: 10),
              Text(
                'Consistency Chart',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: DuebitsColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Your work activity over the last 20 weeks',
            style: TextStyle(fontSize: 12, color: DuebitsColors.textMuted),
          ),
          const SizedBox(height: 18),
          _ConsistencyHeatmap(dailyLog: _dailyLog),
          const SizedBox(height: 14),
          // Legend
          Row(
            children: [
              Text('Less',
                  style:
                      TextStyle(fontSize: 10, color: DuebitsColors.textMuted)),
              const SizedBox(width: 6),
              for (final level in [0, 1, 2, 3, 4])
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: _heatColor(level),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              const SizedBox(width: 3),
              Text('More',
                  style:
                      TextStyle(fontSize: 10, color: DuebitsColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  // ─── YouTube Tracking Section ──────────────────────────────────
  Widget _buildYTTrackingSection() {
    final totalMinutes =
        _watchHistory.fold(0, (a, e) => a + (e.totalWatchedTime > 0 ? e.totalWatchedTime : e.watchedSeconds)) ~/ 60;
    final totalVideos = _watchHistory.length;
    final avgMinutes =
        totalVideos > 0 ? (totalMinutes / totalVideos).round() : 0;

    final ongoing = _watchHistory.where((e) {
      final isCompleted = e.completionCount > 0 ||
          (e.durationSeconds > 0 && e.watchedSeconds >= 0.9 * e.durationSeconds);
      return !isCompleted;
    }).toList();

    final completed = _watchHistory.where((e) {
      final isCompleted = e.completionCount > 0 ||
          (e.durationSeconds > 0 && e.watchedSeconds >= 0.9 * e.durationSeconds);
      return isCompleted;
    }).toList();

    return _CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.play_circle_fill_rounded,
                  color: Color(0xFFFF0000), size: 18),
              SizedBox(width: 10),
              Text(
                'YT Tracking',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: DuebitsColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Stats
          _ytStatRow(Icons.timer_rounded, 'Total Watch Time',
              _formatMinutes(totalMinutes)),
          const SizedBox(height: 12),
          _ytStatRow(Icons.video_library_rounded, 'Videos Tracked',
              '$totalVideos'),
          const SizedBox(height: 12),
          _ytStatRow(
              Icons.speed_rounded, 'Avg per Video', '$avgMinutes min'),
          const SizedBox(height: 24),

          Divider(color: DuebitsColors.border, height: 1),
          const SizedBox(height: 24),

          // Donut Pie Chart & Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  children: [
                    CustomPaint(
                      size: const Size(100, 100),
                      painter: _PieChartPainter(
                        completed: completed.length.toDouble(),
                        ongoing: ongoing.length.toDouble(),
                        completedColor: DuebitsColors.greenPri,
                        ongoingColor: const Color(0xFFFF0000),
                        emptyColor: DuebitsColors.bgElevated,
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            totalVideos > 0
                                ? '${((completed.length / totalVideos) * 100).round()}%'
                                : '0%',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: DuebitsColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Completed',
                            style: TextStyle(
                              fontSize: 8,
                              color: DuebitsColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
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
                    _legendItem(DuebitsColors.greenPri, 'Completed', completed.length, totalVideos),
                    const SizedBox(height: 10),
                    _legendItem(const Color(0xFFFF0000), 'Ongoing', ongoing.length, totalVideos),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Divider(color: DuebitsColors.border, height: 1),
          const SizedBox(height: 24),

          // Ongoing videos
          _buildSubVideoSection('Ongoing Videos', ongoing, false),
          const SizedBox(height: 24),

          // Completed videos
          _buildSubVideoSection('Completed Videos', completed, true),
        ],
      ),
    );
  }

  Widget _buildSubVideoSection(String title, List<_WatchEntry> list, bool isCompletedSection) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: DuebitsColors.textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isCompletedSection ? DuebitsColors.greenPriSoft : DuebitsColors.bgElevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${list.length}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isCompletedSection ? DuebitsColors.greenPri : DuebitsColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isNotEmpty)
          ...list.map((entry) {
            final progress = entry.durationSeconds > 0
                ? (entry.watchedSeconds / entry.durationSeconds).clamp(0.0, 1.0)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: () {
                    AppStateService().playVideoRequest.value = {
                      'videoId': entry.videoId,
                      'title': entry.title,
                      'channel': entry.channel,
                      'durationSeconds': entry.durationSeconds,
                    };
                    AppStateService().setTab('youtube');
                  },
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Stack(
                          children: [
                            Image.network(
                              'https://img.youtube.com/vi/${entry.videoId}/default.jpg',
                              width: 56,
                              height: 32,
                              fit: BoxFit.cover,
                              cacheWidth: 80,
                              errorBuilder: (_, e, s) => Container(
                                width: 56,
                                height: 32,
                                color: DuebitsColors.bgElevated,
                                child: Icon(Icons.play_circle_outline_rounded,
                                    size: 16, color: DuebitsColors.textMuted),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 2,
                                backgroundColor: Colors.black.withOpacity(0.5),
                                valueColor: AlwaysStoppedAnimation(
                                  isCompletedSection ? DuebitsColors.greenPri : const Color(0xFFFF0000),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: DuebitsColors.textPrimary),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  isCompletedSection
                                      ? 'Completed ${entry.completionCount > 1 ? '${entry.completionCount}x' : 'once'}'
                                      : '${entry.watchedSeconds ~/ 60}m watched',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isCompletedSection ? DuebitsColors.greenPri : DuebitsColors.textMuted,
                                    fontWeight: isCompletedSection ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                                if (isCompletedSection && entry.totalWatchedTime > 0) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    '· Total: ${entry.totalWatchedTime ~/ 60}m',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: DuebitsColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          })
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text(
                'No videos',
                style: TextStyle(fontSize: 11, color: DuebitsColors.textMuted),
              ),
            ),
          ),
      ],
    );
  }

  Widget _ytStatRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: DuebitsColors.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  fontSize: 13, color: DuebitsColors.textSecondary)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: DuebitsColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _legendItem(Color color, String label, int count, int total) {
    final pct = total > 0 ? (count / total * 100).round() : 0;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: DuebitsColors.textSecondary,
            ),
          ),
        ),
        Text(
          '$count ($pct%)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: DuebitsColors.textPrimary,
          ),
        ),
      ],
    );
  }

  // ─── Daily Activity Bar Chart (last 14 days) ──────────────────
  Widget _buildDailyActivityChart() {
    return _CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded,
                  color: DuebitsColors.purple, size: 18),
              SizedBox(width: 10),
              Text(
                'Daily Activity',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: DuebitsColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tasks completed per day over the last 14 days',
            style: TextStyle(fontSize: 12, color: DuebitsColors.textMuted),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: _DailyBarChart(dailyLog: _dailyLog),
          ),
        ],
      ),
    );
  }

  // ─── Progress Overview ─────────────────────────────────────────
  Widget _buildProgressOverview() {
    final totalDays = _dailyLog.length;
    final totalWork = _dailyLog.values.fold(0, (a, b) => a + b);
    final avgPerDay =
        totalDays > 0 ? (totalWork / totalDays).toStringAsFixed(1) : '0';

    // Best day
    String bestDay = '-';
    int bestCount = 0;
    for (final entry in _dailyLog.entries) {
      if (entry.value > bestCount) {
        bestCount = entry.value;
        bestDay = entry.key;
      }
    }

    // Current week consistency (days worked in last 7 days)
    final now = DateTime.now();
    int weekActive = 0;
    for (int i = 0; i < 7; i++) {
      final d = now.subtract(Duration(days: i));
      final key = d.toIso8601String().substring(0, 10);
      if ((_dailyLog[key] ?? 0) > 0) weekActive++;
    }

    return _CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events_rounded,
                  color: DuebitsColors.amber, size: 18),
              SizedBox(width: 10),
              Text(
                'Progress Overview',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: DuebitsColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 32,
            runSpacing: 16,
            children: [
              _progressMetric(
                  'Avg Tasks / Day', avgPerDay, DuebitsColors.greenPri),
              _progressMetric(
                  'Best Day', bestDay != '-' ? '$bestCount tasks' : '-',
                  DuebitsColors.amber),
              _progressMetric(
                  'This Week', '$weekActive / 7 days', DuebitsColors.purple),
              _progressMetric('Streak', '$_streak day${_streak != 1 ? 's' : ''}',
                  DuebitsColors.orange),
              _progressMetric('Roadmap Done', '$_totalCompleted tasks',
                  DuebitsColors.emerald),
              _progressMetric(
                  'YT Videos',
                  '${_watchHistory.length} tracked',
                  const Color(0xFFFF0000)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _progressMetric(String label, String value, Color color) {
    return SizedBox(
      width: 160,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: DuebitsColors.textMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _formatMinutes(int min) {
    if (min < 60) return '$min min';
    final h = min ~/ 60;
    final m = min % 60;
    return '${h}h ${m}m';
  }
}

// ═════════════════════════════════════════════════════════════════
//  Stat Card Widget
// ═════════════════════════════════════════════════════════════════
class _StatData {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bgColor;
  const _StatData({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });
}

class _StatCard extends StatefulWidget {
  final _StatData stat;
  const _StatCard({required this.stat});

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.stat;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _hovered ? DuebitsColors.bgCardHover : DuebitsColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hovered ? s.color.withOpacity(0.3) : DuebitsColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: s.bgColor,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Center(child: Icon(s.icon, color: s.color, size: 18)),
            ),
            const SizedBox(height: 14),
            Text(
              s.value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: s.color,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              s.label,
              style: TextStyle(
                fontSize: 11,
                color: DuebitsColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Consistency Heatmap (GitHub-style — last 20 weeks)
// ═════════════════════════════════════════════════════════════════
class _ConsistencyHeatmap extends StatelessWidget {
  final Map<String, int> dailyLog;
  const _ConsistencyHeatmap({required this.dailyLog});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const weeks = 20;
    const days = weeks * 7;
    const cellSize = 14.0;
    const gap = 3.0;

    // Find max for scaling
    int maxVal = 1;
    for (final v in dailyLog.values) {
      if (v > maxVal) maxVal = v;
    }

    // Build grid: 7 rows x 20 cols
    // Start from (weeks*7) days ago, aligned to Monday
    final startDate = now.subtract(const Duration(days: days));
    // Align to Monday
    final offset = startDate.weekday - 1; // Mon=0
    final alignedStart = startDate.subtract(Duration(days: offset));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month labels
          SizedBox(
            height: 16,
            child: Row(
              children: _buildMonthLabels(alignedStart, weeks, cellSize, gap),
            ),
          ),
          const SizedBox(height: 4),
          // Grid
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day labels
              Column(
                children: [
                  for (final label in ['M', '', 'W', '', 'F', '', 'S'])
                    SizedBox(
                      height: cellSize + gap,
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 9,
                          color: DuebitsColors.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 6),
              // Cells
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(weeks + 1, (week) {
                  return Column(
                    children: List.generate(7, (day) {
                      final date =
                          alignedStart.add(Duration(days: week * 7 + day));
                      if (date.isAfter(now)) {
                        return SizedBox(
                            width: cellSize + gap, height: cellSize + gap);
                      }
                      final key =
                          date.toIso8601String().substring(0, 10);
                      final val = dailyLog[key] ?? 0;
                      final level = _calcLevel(val, maxVal);

                      return Tooltip(
                        message: '$key: $val task${val != 1 ? 's' : ''}',
                        child: Container(
                          width: cellSize,
                          height: cellSize,
                          margin: const EdgeInsets.all(gap / 2),
                          decoration: BoxDecoration(
                            color: _heatColor(level),
                            borderRadius: BorderRadius.circular(2.5),
                          ),
                        ),
                      );
                    }),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMonthLabels(
      DateTime start, int weeks, double cellSize, double gap) {
    final labels = <Widget>[];
    String? lastMonth;
    for (int w = 0; w <= weeks; w++) {
      final date = start.add(Duration(days: w * 7));
      final month = _monthName(date.month);
      if (month != lastMonth) {
        labels.add(
          SizedBox(
            width: cellSize + gap,
            child: Text(
              month,
              style: TextStyle(
                  fontSize: 10, color: DuebitsColors.textMuted),
            ),
          ),
        );
        lastMonth = month;
      } else {
        labels.add(SizedBox(width: cellSize + gap));
      }
    }
    return labels;
  }

  String _monthName(int m) {
    const names = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return names[m];
  }

  int _calcLevel(int val, int maxVal) {
    if (val == 0) return 0;
    if (maxVal <= 1) return val > 0 ? 2 : 0;
    final ratio = val / maxVal;
    if (ratio < 0.25) return 1;
    if (ratio < 0.5) return 2;
    if (ratio < 0.75) return 3;
    return 4;
  }
}

// ═════════════════════════════════════════════════════════════════
//  Daily Bar Chart (last 14 days)
// ═════════════════════════════════════════════════════════════════
class _DailyBarChart extends StatelessWidget {
  final Map<String, int> dailyLog;
  const _DailyBarChart({required this.dailyLog});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final List<_BarData> bars = [];

    for (int i = 13; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final key = date.toIso8601String().substring(0, 10);
      final val = dailyLog[key] ?? 0;
      bars.add(_BarData(
        label:
            '${date.day}/${date.month}',
        value: val,
      ));
    }

    final maxVal = bars.fold(1, (a, b) => math.max(a, b.value));

    return LayoutBuilder(
      builder: (context, constraints) {
        final barWidth = (constraints.maxWidth - 14 * 6) / 14;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: bars.map((bar) {
            final ratio = maxVal > 0 ? bar.value / maxVal : 0.0;
            final barHeight = math.max(4.0, ratio * 120.0);
            final isToday = bar == bars.last;

            return Expanded(
              child: Tooltip(
                message: '${bar.label}: ${bar.value} tasks',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (bar.value > 0)
                        Text(
                          '${bar.value}',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: isToday
                                ? DuebitsColors.greenPri
                                : DuebitsColors.textMuted,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Container(
                        width: barWidth.clamp(8.0, 24.0),
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: bar.value == 0
                              ? DuebitsColors.bgElevated
                              : isToday
                                  ? DuebitsColors.greenPri
                                  : DuebitsColors.purple.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        bar.label.split('/')[0],
                        style: TextStyle(
                          fontSize: 9,
                          color: isToday
                              ? DuebitsColors.greenPri
                              : DuebitsColors.textMuted,
                          fontWeight:
                              isToday ? FontWeight.w700 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Shared Widgets
// ═════════════════════════════════════════════════════════════════
class _CardContainer extends StatelessWidget {
  final Widget child;
  const _CardContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: child,
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Models
// ═════════════════════════════════════════════════════════════════
class _WatchEntry {
  final String videoId;
  final String title;
  final String channel;
  final int durationSeconds;
  final int watchedSeconds;
  final int completionCount;
  final int totalWatchedTime;
  final String date;

  const _WatchEntry({
    required this.videoId,
    required this.title,
    required this.channel,
    required this.durationSeconds,
    required this.watchedSeconds,
    required this.completionCount,
    required this.totalWatchedTime,
    required this.date,
  });

  factory _WatchEntry.fromJson(Map<String, dynamic> json) {
    return _WatchEntry(
      videoId: json['videoId'] ?? '',
      title: json['title'] ?? '',
      channel: json['channel'] ?? '',
      durationSeconds: json['durationSeconds'] ?? 0,
      watchedSeconds: json['watchedSeconds'] ?? 0,
      completionCount: json['completionCount'] ?? 0,
      totalWatchedTime: json['totalWatchedTime'] ?? json['watchedSeconds'] ?? 0,
      date: json['date'] ?? '',
    );
  }
}

class _BarData {
  final String label;
  final int value;
  const _BarData({required this.label, required this.value});
}

// ═════════════════════════════════════════════════════════════════
//  Helpers
// ═════════════════════════════════════════════════════════════════
Color _heatColor(int level) {
  switch (level) {
    case 0:
      return const Color(0xFF161B28); // empty
    case 1:
      return DuebitsColors.greenPri.withOpacity(0.2);
    case 2:
      return DuebitsColors.greenPri.withOpacity(0.45);
    case 3:
      return DuebitsColors.greenPri.withOpacity(0.7);
    case 4:
      return DuebitsColors.greenPri;
    default:
      return const Color(0xFF161B28);
  }
}

// ═════════════════════════════════════════════════════════════════
//  Pie/Donut Chart Painter
// ═════════════════════════════════════════════════════════════════
class _PieChartPainter extends CustomPainter {
  final double completed;
  final double ongoing;
  final Color completedColor;
  final Color ongoingColor;
  final Color emptyColor;

  _PieChartPainter({
    required this.completed,
    required this.ongoing,
    required this.completedColor,
    required this.ongoingColor,
    required this.emptyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius - 6);

    final total = completed + ongoing;
    if (total == 0) {
      // Draw empty placeholder circle
      final paint = Paint()
        ..color = emptyColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(center, radius - 6, paint);
      return;
    }

    final double completedAngle = (completed / total) * 2 * math.pi;
    final double ongoingAngle = (ongoing / total) * 2 * math.pi;

    // Draw background track (subtle dark circle)
    final bgPaint = Paint()
      ..color = Colors.black.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(center, radius - 6, bgPaint);

    // Main arcs
    final startAngle = -math.pi / 2;

    if (completed > 0) {
      // Completed glow
      final glowPaint = Paint()
        ..color = completedColor.withOpacity(0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, completedAngle, false, glowPaint);

      // Completed arc
      final paint = Paint()
        ..color = completedColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, completedAngle, false, paint);
    }

    if (ongoing > 0) {
      // Ongoing glow
      final glowPaint = Paint()
        ..color = ongoingColor.withOpacity(0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle + completedAngle, ongoingAngle, false, glowPaint);

      // Ongoing arc
      final paint = Paint()
        ..color = ongoingColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle + completedAngle, ongoingAngle, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.completed != completed ||
        oldDelegate.ongoing != ongoing ||
        oldDelegate.completedColor != completedColor ||
        oldDelegate.ongoingColor != ongoingColor;
  }
}

