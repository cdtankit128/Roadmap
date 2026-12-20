import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final http.Client _client = http.Client();

  // SharedPreferences Keys matching desktop
  static const prefServerUrl = 'duebits-phone-server-url';
  static const prefDeviceId = 'duebits-phone-device-id';
  static const prefUnlockEnabled = 'duebits-phone-unlock-enabled';

  static const keyCompleted = 'duebits-completed';
  static const keyBackendCompleted = 'duebits-backend-completed';
  static const keyDevopsCompleted = 'duebits-devops-completed';
  static const keyStreak = 'duebits-streak';
  static const keyDailyLog = 'duebits-daily-log';
  
  // Quiz tracking keys
  static const keyQuizAnswered = 'duebits-quiz-answered';
  static const keyQuizCorrect = 'duebits-quiz-correct';

  /// Performs a full two-way sync: Download -> Merge -> Upload
  Future<bool> syncData() async {
    final prefs = await SharedPreferences.getInstance();
    
    final enabled = prefs.getBool(prefUnlockEnabled) ?? false;
    final serverUrl = prefs.getString(prefServerUrl) ?? '';
    final deviceId = prefs.getString(prefDeviceId) ?? '';

    if (!enabled || serverUrl.isEmpty || deviceId.isEmpty) {
      return false; // Sync not enabled/configured
    }

    try {
      // 1. Download data from server
      final downloadUri = Uri.parse('$serverUrl/sync/download?device_id=$deviceId');
      final resp = await _client.get(
        downloadUri,
        headers: {'ngrok-skip-browser-warning': '1'},
      ).timeout(const Duration(seconds: 8));

      if (resp.statusCode != 200) {
        print('[SYNC] Download failed: ${resp.statusCode}');
        return false;
      }

      final Map<String, dynamic> remoteData = jsonDecode(resp.body);

      // 2. Perform two-way merge
      
      // Merge Completed Tasks (Frontend)
      final localCompleted = _getStringList(prefs, keyCompleted);
      final remoteCompleted = _castList(remoteData['completed_tasks']);
      final mergedCompleted = localCompleted.union(remoteCompleted).toList();
      await prefs.setString(keyCompleted, jsonEncode(mergedCompleted));

      // Merge Completed Tasks (Backend)
      final localBackendCompleted = _getStringList(prefs, keyBackendCompleted);
      final remoteBackendCompleted = _castList(remoteData['completed_backend_tasks']);
      final mergedBackendCompleted = localBackendCompleted.union(remoteBackendCompleted).toList();
      await prefs.setString(keyBackendCompleted, jsonEncode(mergedBackendCompleted));

      // Merge Completed Tasks (DevOps)
      final localDevopsCompleted = _getStringList(prefs, keyDevopsCompleted);
      final remoteDevopsCompleted = _castList(remoteData['completed_devops_tasks']);
      final mergedDevopsCompleted = localDevopsCompleted.union(remoteDevopsCompleted).toList();
      await prefs.setString(keyDevopsCompleted, jsonEncode(mergedDevopsCompleted));

      // Merge Daily Log
      final localDailyLog = _getDailyLogMap(prefs);
      final remoteDailyLog = _parseDailyLogMap(remoteData['daily_log']);
      final mergedDailyLog = <String, int>{};
      final allDates = localDailyLog.keys.toSet().union(remoteDailyLog.keys.toSet());
      for (final date in allDates) {
        final localVal = localDailyLog[date] ?? 0;
        final remoteVal = remoteDailyLog[date] ?? 0;
        mergedDailyLog[date] = localVal > remoteVal ? localVal : remoteVal;
      }
      await prefs.setString(keyDailyLog, jsonEncode(mergedDailyLog));

      // Merge Streaks
      final localStreak = _getStreakData(prefs);
      final remoteStreak = _parseStreakData(remoteData['streak']);
      final mergedStreak = _mergeStreaks(localStreak, remoteStreak);
      await prefs.setString(keyStreak, jsonEncode(mergedStreak));

      // Merge Quiz Stats
      final localQuizAnswered = _getStringList(prefs, keyQuizAnswered);
      final remoteQuizAnswered = _castList(remoteData['quiz_answered']);
      final mergedQuizAnswered = localQuizAnswered.union(remoteQuizAnswered).toList();
      await prefs.setString(keyQuizAnswered, jsonEncode(mergedQuizAnswered));

      final localQuizCorrect = _getStringList(prefs, keyQuizCorrect);
      final remoteQuizCorrect = _castList(remoteData['quiz_correct']);
      final mergedQuizCorrect = localQuizCorrect.union(remoteQuizCorrect).toList();
      await prefs.setString(keyQuizCorrect, jsonEncode(mergedQuizCorrect));

      // Merge YouTube Watch History
      final localWatch = _parseWatchHistoryList(prefs.getString(keyWatchHistory));
      final remoteWatch = _parseWatchHistoryList(remoteData['youtube_watch_history']);
      final mergedWatch = _mergeWatchHistory(localWatch, remoteWatch);
      await prefs.setString(keyWatchHistory, jsonEncode(mergedWatch));

      // 3. Upload merged data to server
      final uploadPayload = {
        'device_id': deviceId,
        'completed_tasks': mergedCompleted,
        'completed_backend_tasks': mergedBackendCompleted,
        'completed_devops_tasks': mergedDevopsCompleted,
        'daily_log': mergedDailyLog,
        'streak': mergedStreak,
        'quiz_answered': mergedQuizAnswered,
        'quiz_correct': mergedQuizCorrect,
        'youtube_watch_history': mergedWatch,
      };

      final uploadUri = Uri.parse('$serverUrl/sync/upload');
      final uploadResp = await _client.post(
        uploadUri,
        headers: {
          'Content-Type': 'application/json',
          'ngrok-skip-browser-warning': '1',
        },
        body: jsonEncode(uploadPayload),
      ).timeout(const Duration(seconds: 8));

      if (uploadResp.statusCode == 200) {
        print('[SYNC] Successfully synced and uploaded merged state.');
        return true;
      } else {
        print('[SYNC] Upload failed: ${uploadResp.statusCode}');
        return false;
      }
    } catch (e) {
      print('[SYNC] Error during sync: $e');
      return false;
    }
  }

  // ── Helper Parsing Methods ─────────────────────────────────────

  Set<String> _getStringList(SharedPreferences prefs, String key) {
    final raw = prefs.getString(key);
    if (raw == null) return {};
    try {
      final list = jsonDecode(raw) as List;
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Set<String> _castList(dynamic value) {
    if (value is List) {
      return value.map((e) => e.toString()).toSet();
    }
    return {};
  }

  Map<String, int> _getDailyLogMap(SharedPreferences prefs) {
    final raw = prefs.getString(keyDailyLog);
    if (raw == null) return {};
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return map.map((k, v) => MapEntry(k, v as int));
    } catch (_) {
      return {};
    }
  }

  Map<String, int> _parseDailyLogMap(dynamic value) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), int.tryParse(v.toString()) ?? 0));
    }
    return {};
  }

  Map<String, dynamic> _getStreakData(SharedPreferences prefs) {
    final raw = prefs.getString(keyStreak);
    if (raw == null) return {'count': 0, 'lastDate': ''};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {'count': 0, 'lastDate': ''};
    }
  }

  Map<String, dynamic> _parseStreakData(dynamic value) {
    if (value is Map) {
      return {
        'count': int.tryParse(value['count']?.toString() ?? '0') ?? 0,
        'lastDate': value['lastDate']?.toString() ?? '',
      };
    }
    return {'count': 0, 'lastDate': ''};
  }

  Map<String, dynamic> _mergeStreaks(Map<String, dynamic> local, Map<String, dynamic> remote) {
    final localCount = local['count'] as int? ?? 0;
    final remoteCount = remote['count'] as int? ?? 0;
    final localDate = local['lastDate'] as String? ?? '';
    final remoteDate = remote['lastDate'] as String? ?? '';

    if (localCount > remoteCount) {
      return local;
    } else if (remoteCount > localCount) {
      return remote;
    } else {
      if (localDate.compareTo(remoteDate) >= 0) {
        return local;
      } else {
        return remote;
      }
    }
  }

  static const keyWatchHistory = 'duebits-youtube-watch-history';

  List<Map<String, dynamic>> _parseWatchHistoryList(dynamic value) {
    if (value == null) return [];
    if (value is String) {
      try {
        final list = jsonDecode(value) as List;
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {
        return [];
      }
    } else if (value is List) {
      return value.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  List<Map<String, dynamic>> _mergeWatchHistory(
      List<Map<String, dynamic>> local, List<Map<String, dynamic>> remote) {
    final Map<String, Map<String, dynamic>> merged = {};

    for (final entry in local) {
      final videoId = entry['videoId'] as String?;
      if (videoId != null && videoId.isNotEmpty) {
        merged[videoId] = Map<String, dynamic>.from(entry);
      }
    }

    for (final entry in remote) {
      final videoId = entry['videoId'] as String?;
      if (videoId == null || videoId.isEmpty) continue;

      final existing = merged[videoId];
      if (existing == null) {
        merged[videoId] = Map<String, dynamic>.from(entry);
      } else {
        final localDateStr = existing['date'] as String? ?? '';
        final remoteDateStr = entry['date'] as String? ?? '';
        final localDate = DateTime.tryParse(localDateStr) ?? DateTime.fromMillisecondsSinceEpoch(0);
        final remoteDate = DateTime.tryParse(remoteDateStr) ?? DateTime.fromMillisecondsSinceEpoch(0);

        final bool remoteIsNewer = remoteDate.isAfter(localDate);

        final int localCompletions = (existing['completionCount'] ?? 0) as int;
        final int remoteCompletions = (entry['completionCount'] ?? 0) as int;

        final int localTotalWatched = (existing['totalWatchedTime'] ?? existing['watchedSeconds'] ?? 0) as int;
        final int remoteTotalWatched = (entry['totalWatchedTime'] ?? entry['watchedSeconds'] ?? 0) as int;

        existing['watchedSeconds'] = remoteIsNewer
            ? (entry['watchedSeconds'] ?? 0)
            : (existing['watchedSeconds'] ?? 0);
        existing['completionCount'] = localCompletions > remoteCompletions ? localCompletions : remoteCompletions;
        existing['totalWatchedTime'] = localTotalWatched > remoteTotalWatched ? localTotalWatched : remoteTotalWatched;
        existing['date'] = remoteIsNewer ? remoteDateStr : localDateStr;
        existing['title'] = remoteIsNewer ? (entry['title'] ?? existing['title']) : existing['title'];
        existing['channel'] = remoteIsNewer ? (entry['channel'] ?? existing['channel']) : existing['channel'];
        existing['durationSeconds'] = remoteIsNewer ? (entry['durationSeconds'] ?? existing['durationSeconds']) : existing['durationSeconds'];
      }
    }

    final result = merged.values.toList();
    result.sort((a, b) {
      final dateA = DateTime.tryParse(a['date'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      final dateB = DateTime.tryParse(b['date'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return dateB.compareTo(dateA);
    });

    return result;
  }
}
