import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_windows/webview_windows.dart';
import '../theme/duebits_theme.dart';
import '../services/app_state_service.dart';
import '../services/sync_service.dart';


const _watchHistoryPref = 'duebits-youtube-watch-history';

/// Full-screen or inline video player page using a WebView2 embed.
/// If [tracked] is true, a timer counts watch time and saves it
/// to SharedPreferences on exit.
class VideoPlayerPage extends StatefulWidget {
  final String videoId;
  final String title;
  final String channel;
  final int durationSeconds;
  final bool tracked;
  final int startSeconds;
  final VoidCallback onBack;

  const VideoPlayerPage({
    super.key,
    required this.videoId,
    required this.title,
    required this.channel,
    required this.durationSeconds,
    required this.tracked,
    required this.startSeconds,
    required this.onBack,
  });

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  final _controller = WebviewController();
  bool _ready = false;
  bool _failed = false;
  Timer? _timer;
  int _watchedSeconds = 0;
  bool _hasCompletedThisSession = false;
  bool _isEligibleForCompletion = false;

  @override
  void initState() {
    super.initState();
    _isEligibleForCompletion = widget.durationSeconds > 0 &&
        widget.startSeconds < (0.9 * widget.durationSeconds);
    _initWebview();
    if (widget.tracked) _startTimer();
  }

  Future<void> _initWebview() async {
    try {
      await AppStateService().ensureWebViewEnvironmentInitialized();

      await _controller.initialize();
      await _controller.setBackgroundColor(const Color(0xFF000000));
      await _controller.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);

      // Set up virtual host mapping for local redirector page
      final localAppData = Platform.environment['LOCALAPPDATA'];
      if (localAppData != null) {
        final htmlDir = Directory('$localAppData\\Duebits\\Html');
        if (!await htmlDir.exists()) {
          await htmlDir.create(recursive: true);
        }

        final htmlFile = File('${htmlDir.path}\\youtube_player.html');
        await htmlFile.writeAsString('''<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <title>Redirecting...</title>
</head>
<body style="background:#000;">
  <script>
    const urlParams = new URLSearchParams(window.location.search);
    const videoId = urlParams.get('v');
    const start = urlParams.get('start') || 0;
    if (videoId) {
      // JavaScript top-level redirection sends the correct HTTP Referer origin
      // to bypass YouTube's Error 153 origin check.
      window.location.replace(`https://www.youtube-nocookie.com/embed/\${videoId}?start=\${start}&autoplay=1&modestbranding=1&rel=0`);
    }
  </script>
</body>
</html>''');

        await _controller.addVirtualHostNameMapping(
          'duebits.local',
          htmlDir.path,
          WebviewHostResourceAccessKind.allow,
        );
      }

      // Load the redirector HTML page from our mapped virtual host
      await _controller.loadUrl(
        'https://duebits.local/youtube_player.html?v=${widget.videoId}&start=${widget.startSeconds}',
      );
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      debugPrint('WebView init error: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _watchedSeconds++;
        final currentPos = widget.startSeconds + _watchedSeconds;
        if (widget.durationSeconds > 0 &&
            _isEligibleForCompletion &&
            !_hasCompletedThisSession &&
            currentPos >= (0.9 * widget.durationSeconds)) {
          _hasCompletedThisSession = true;
          // Save watch history when completion threshold is reached to register it instantly
          _saveWatchHistory();
        }
      });
    });
  }

  Future<void> _saveWatchHistory() async {
    if (!widget.tracked || _watchedSeconds < 2) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_watchHistoryPref);
      List<Map<String, dynamic>> history = [];

      if (raw != null) {
        try {
          history =
              (jsonDecode(raw) as List).cast<Map<String, dynamic>>().toList();
        } catch (_) {}
      }

      final existingIndex =
          history.indexWhere((h) => h['videoId'] == widget.videoId);

      final previousCompletions = existingIndex >= 0 ? (history[existingIndex]['completionCount'] ?? 0) as int : 0;
      final previousTotalWatched = existingIndex >= 0 ? (history[existingIndex]['totalWatchedTime'] ?? history[existingIndex]['watchedSeconds'] ?? 0) as int : 0;

      final entry = {
        'videoId': widget.videoId,
        'title': widget.title,
        'channel': widget.channel,
        'durationSeconds': widget.durationSeconds,
        'watchedSeconds': (widget.startSeconds + _watchedSeconds).clamp(0, widget.durationSeconds),
        'completionCount': previousCompletions + (_hasCompletedThisSession ? 1 : 0),
        'totalWatchedTime': previousTotalWatched + _watchedSeconds,
        'date': DateTime.now().toIso8601String(),
      };

      if (existingIndex >= 0) {
        history.removeAt(existingIndex);
      }
      history.insert(0, entry); // Most recent first

      await prefs.setString(_watchHistoryPref, jsonEncode(history));
      
      // Sync in background to update server
      SyncService().syncData();
    } catch (e) {
      debugPrint('Save watch history error: $e');
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _saveWatchHistory();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          // ── Top Bar ──
          _buildTopBar(),
          // ── WebView ──
          Expanded(child: _buildPlayer()),
          // ── Bottom Info (only when tracking) ──
          if (widget.tracked) _buildTrackingBar(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      decoration: const BoxDecoration(
        color: Color(0xFF0F0F0F),
        border: Border(
          bottom: BorderSide(color: Color(0xFF272727)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: widget.onBack,
              splashRadius: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.channel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFAAAAAA),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.tracked) ...[
              const SizedBox(width: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: DuebitsColors.greenPriSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.fiber_manual_record_rounded,
                        color: DuebitsColors.greenPri, size: 8),
                    const SizedBox(width: 6),
                    Text(
                      _formatTime(widget.startSeconds + _watchedSeconds),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: DuebitsColors.greenPri,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlayer() {
    if (_failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white54, size: 56),
            const SizedBox(height: 16),
            const Text(
              'WebView2 is not available.\nPlease install Microsoft Edge WebView2 Runtime.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: widget.onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text('Go Back'),
              style: TextButton.styleFrom(foregroundColor: Colors.white70),
            ),
          ],
        ),
      );
    }

    if (!_ready) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Color(0xFFFF0000),
              strokeWidth: 2.5,
            ),
            SizedBox(height: 16),
            Text(
              'Loading player...',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return Webview(
      _controller,
      permissionRequested: (url, kind, isUserInitiated) =>
          WebviewPermissionDecision.allow,
    );
  }

  Widget _buildTrackingBar() {
    final progress = widget.durationSeconds > 0
        ? ((widget.startSeconds + _watchedSeconds) / widget.durationSeconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0F0F0F),
        border: Border(
          top: BorderSide(color: Color(0xFF272727)),
        ),
      ),
      child: Column(
        children: [
          if (widget.durationSeconds > 0) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                backgroundColor: const Color(0xFF272727),
                valueColor:
                    AlwaysStoppedAnimation(DuebitsColors.greenPri),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Icon(Icons.timer_rounded,
                  color: DuebitsColors.greenPri, size: 16),
              const SizedBox(width: 6),
              Text(
                'Tracking: ${_formatTime(widget.startSeconds + _watchedSeconds)}',
                style: TextStyle(
                  fontSize: 12,
                  color: DuebitsColors.greenPri,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (widget.durationSeconds > 0) ...[
                Text(
                  ' / ${_formatTime(widget.durationSeconds)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF666666),
                  ),
                ),
                const Spacer(),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DuebitsColors.greenPri,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
