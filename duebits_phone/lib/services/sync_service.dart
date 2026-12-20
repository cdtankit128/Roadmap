import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final http.Client _client = http.Client();

  // SharedPreferences Keys
  static const prefServerUrl = 'duebits-server-url';
  static const prefDeviceId = 'duebits-device-id';
  static const prefPaired = 'duebits-paired';

  static const keyCompleted = 'duebits-completed';
  static const keyBackendCompleted = 'duebits-backend-completed';
  static const keyDevopsCompleted = 'duebits-devops-completed';
  static const keyStreak = 'duebits-streak';
  static const keyDailyLog = 'duebits-daily-log';
  
  // Quiz tracking keys
  static const keyQuizAnswered = 'duebits-quiz-answered';
  static const keyQuizCorrect = 'duebits-quiz-correct';

  // Interview prep tracking
  static const keyMasteredQuestions = 'mastered_java_questions';

  /// Performs a full two-way sync: Download -> Merge -> Upload
  Future<bool> syncData() async {
    final prefs = await SharedPreferences.getInstance();
    
    final paired = prefs.getBool(prefPaired) ?? false;
    final serverUrl = prefs.getString(prefServerUrl) ?? '';
    final deviceId = prefs.getString(prefDeviceId) ?? '';

    if (!paired || serverUrl.isEmpty || deviceId.isEmpty) {
      return false; // Not paired, cannot sync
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

      // Merge Mastered Interview Questions
      final localMastered = _getStringList(prefs, keyMasteredQuestions);
      final remoteMastered = _castList(remoteData['mastered_java_questions']);
      final mergedMastered = localMastered.union(remoteMastered).toList();
      await prefs.setString(keyMasteredQuestions, jsonEncode(mergedMastered));
      // Also keep the StringList format for interview screen compatibility
      await prefs.setStringList(keyMasteredQuestions, mergedMastered);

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
        'mastered_java_questions': mergedMastered,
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
      // If counts are equal, take the one with the more recent date
      if (localDate.compareTo(remoteDate) >= 0) {
        return local;
      } else {
        return remote;
      }
    }
  }
}
