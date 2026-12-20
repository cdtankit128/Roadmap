import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PhoneOtaStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  error,
}

class PhoneOtaInfo {
  final String version;
  final int build;
  final String changelog;
  final int sizeBytes;
  final String? releasedAt;

  const PhoneOtaInfo({
    required this.version,
    required this.build,
    required this.changelog,
    required this.sizeBytes,
    this.releasedAt,
  });

  factory PhoneOtaInfo.fromJson(Map<String, dynamic> json) {
    return PhoneOtaInfo(
      version: json['version'] as String? ?? '1.0.0',
      build: json['build'] as int? ?? 1,
      changelog: json['changelog'] as String? ?? '• Performance optimizations and bug fixes',
      sizeBytes: json['size_bytes'] as int? ?? 0,
      releasedAt: json['released_at'] as String?,
    );
  }
}

class PhoneOtaState {
  final PhoneOtaStatus status;
  final String currentVersion;
  final int currentBuild;
  final PhoneOtaInfo? updateInfo;
  final double progress; // 0.0 to 1.0
  final int receivedBytes;
  final int totalBytes;
  final double downloadSpeedMb;
  final String? errorMessage;
  final String? downloadedApkPath;

  const PhoneOtaState({
    required this.status,
    required this.currentVersion,
    required this.currentBuild,
    this.updateInfo,
    this.progress = 0.0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.downloadSpeedMb = 0.0,
    this.errorMessage,
    this.downloadedApkPath,
  });

  PhoneOtaState copyWith({
    PhoneOtaStatus? status,
    String? currentVersion,
    int? currentBuild,
    PhoneOtaInfo? updateInfo,
    double? progress,
    int? receivedBytes,
    int? totalBytes,
    double? downloadSpeedMb,
    String? errorMessage,
    String? downloadedApkPath,
  }) {
    return PhoneOtaState(
      status: status ?? this.status,
      currentVersion: currentVersion ?? this.currentVersion,
      currentBuild: currentBuild ?? this.currentBuild,
      updateInfo: updateInfo ?? this.updateInfo,
      progress: progress ?? this.progress,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadSpeedMb: downloadSpeedMb ?? this.downloadSpeedMb,
      errorMessage: errorMessage ?? this.errorMessage,
      downloadedApkPath: downloadedApkPath ?? this.downloadedApkPath,
    );
  }
}

class PhoneOtaUpdateService {
  static final PhoneOtaUpdateService _instance = PhoneOtaUpdateService._internal();
  factory PhoneOtaUpdateService() => _instance;
  PhoneOtaUpdateService._internal();

  final http.Client _client = http.Client();
  final ValueNotifier<PhoneOtaState> state = ValueNotifier<PhoneOtaState>(
    const PhoneOtaState(
      status: PhoneOtaStatus.idle,
      currentVersion: '1.1.25',
      currentBuild: 44,
    ),
  );

  static const _h = {'ngrok-skip-browser-warning': '1'};

  static const _prefLastCheckKey = 'phone_ota_last_check_timestamp';
  Timer? _periodicCheckTimer;

  Future<String> _resolveServerUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString('duebits-server-url') ?? 
                       prefs.getString('duebits-phone-server-url') ?? '';
      if (savedUrl.isNotEmpty) {
        return savedUrl.endsWith('/') ? savedUrl.substring(0, savedUrl.length - 1) : savedUrl;
      }
    } catch (_) {}

    // Fallback public tunnel URL (configure in Settings)
    return '';
  }

  /// Initial check on startup and schedule periodic daily checks
  Future<void> init() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVer = info.version.isNotEmpty ? info.version : '1.1.25';
      final currentBuild = int.tryParse(info.buildNumber) ?? 44;
      state.value = state.value.copyWith(
        currentVersion: currentVer,
        currentBuild: currentBuild,
      );
    } catch (_) {}

    // Run non-blocking background check
    await checkDailyIfDue();

    // Start periodic background timer to keep app checking daily
    _periodicCheckTimer?.cancel();
    _periodicCheckTimer = Timer.periodic(const Duration(hours: 4), (_) {
      checkDailyIfDue();
    });
  }

  /// Automated daily check: only queries server if 24 hours elapsed since last check
  Future<void> checkDailyIfDue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastCheckMs = prefs.getInt(_prefLastCheckKey) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      const oneDayMs = 24 * 60 * 60 * 1000;

      if (nowMs - lastCheckMs >= oneDayMs) {
        debugPrint('[PHONE OTA] 24h elapsed since last check. Checking for updates...');
        await checkForUpdates(silent: true);
      } else {
        debugPrint('[PHONE OTA] Already checked within the last 24 hours.');
      }
    } catch (e) {
      debugPrint('[PHONE OTA] Daily check error: $e');
    }
  }

  /// Check server for latest Android build
  Future<void> checkForUpdates({bool silent = false}) async {
    if (state.value.status == PhoneOtaStatus.checking || state.value.status == PhoneOtaStatus.downloading) {
      return;
    }

    state.value = state.value.copyWith(
      status: PhoneOtaStatus.checking,
      errorMessage: null,
    );

    try {
      final info = await PackageInfo.fromPlatform();
      final currentVer = info.version.isNotEmpty ? info.version : state.value.currentVersion;
      final currentBuild = int.tryParse(info.buildNumber) ?? state.value.currentBuild;

      final serverUrl = await _resolveServerUrl();
      final versionUri = Uri.parse('$serverUrl/app/version');

      final resp = await _client.get(
        versionUri,
        headers: _h,
      ).timeout(const Duration(seconds: 6));

      if (resp.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_prefLastCheckKey, DateTime.now().millisecondsSinceEpoch);

        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final updateInfo = PhoneOtaInfo.fromJson(data);

        final isNewer = updateInfo.build > currentBuild || _isVersionGreater(updateInfo.version, currentVer);

        if (isNewer) {
          state.value = state.value.copyWith(
            status: PhoneOtaStatus.available,
            currentVersion: currentVer,
            currentBuild: currentBuild,
            updateInfo: updateInfo,
          );
        } else {
          state.value = state.value.copyWith(
            status: PhoneOtaStatus.upToDate,
            currentVersion: currentVer,
            currentBuild: currentBuild,
            updateInfo: updateInfo,
          );
        }
      } else {
        if (!silent) {
          state.value = state.value.copyWith(
            status: PhoneOtaStatus.error,
            errorMessage: 'Server returned error ${resp.statusCode}',
          );
        } else {
          state.value = state.value.copyWith(status: PhoneOtaStatus.idle);
        }
      }
    } catch (e) {
      debugPrint('[PHONE OTA] Check failed: $e');
      if (!silent) {
        state.value = state.value.copyWith(
          status: PhoneOtaStatus.error,
          errorMessage: 'Could not connect to update server.',
        );
      } else {
        state.value = state.value.copyWith(status: PhoneOtaStatus.idle);
      }
    }
  }

  bool _isVersionGreater(String remote, String current) {
    try {
      final rParts = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      for (int i = 0; i < 3; i++) {
        final r = i < rParts.length ? rParts[i] : 0;
        final c = i < cParts.length ? cParts[i] : 0;
        if (r > c) return true;
        if (r < c) return false;
      }
    } catch (_) {}
    return false;
  }

  /// Downloads the APK with progress and transfer speed tracking
  Future<void> downloadUpdate() async {
    if (state.value.updateInfo == null) return;
    if (state.value.status == PhoneOtaStatus.downloading) return;

    state.value = state.value.copyWith(
      status: PhoneOtaStatus.downloading,
      progress: 0.0,
      receivedBytes: 0,
      downloadSpeedMb: 0.0,
      errorMessage: null,
    );

    try {
      final serverUrl = await _resolveServerUrl();
      final downloadUri = Uri.parse('$serverUrl/app/download');

      final req = http.Request('GET', downloadUri);
      _h.forEach((k, v) => req.headers[k] = v);

      final streamedResponse = await _client.send(req).timeout(const Duration(seconds: 15));

      if (streamedResponse.statusCode != 200) {
        state.value = state.value.copyWith(
          status: PhoneOtaStatus.error,
          errorMessage: 'Download failed with status ${streamedResponse.statusCode}',
        );
        return;
      }

      final total = streamedResponse.contentLength ?? state.value.updateInfo!.sizeBytes;
      final dir = await getTemporaryDirectory();
      final apkFile = File('${dir.path}/duebits_phone_update.apk');

      if (apkFile.existsSync()) {
        try {
          apkFile.deleteSync();
        } catch (_) {}
      }

      final sink = apkFile.openWrite();
      int received = 0;
      final stopwatch = Stopwatch()..start();
      int lastSpeedCheckBytes = 0;
      int lastSpeedCheckTimeMs = 0;
      double speed = 0.0;

      await for (final chunk in streamedResponse.stream) {
        sink.add(chunk);
        received += chunk.length;

        final elapsedMs = stopwatch.elapsedMilliseconds;
        if (elapsedMs - lastSpeedCheckTimeMs > 400) {
          final bytesDelta = received - lastSpeedCheckBytes;
          final timeDeltaSec = (elapsedMs - lastSpeedCheckTimeMs) / 1000.0;
          if (timeDeltaSec > 0) {
            speed = (bytesDelta / (1024 * 1024)) / timeDeltaSec;
          }
          lastSpeedCheckBytes = received;
          lastSpeedCheckTimeMs = elapsedMs;

          final progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
          state.value = state.value.copyWith(
            progress: progress,
            receivedBytes: received,
            totalBytes: total,
            downloadSpeedMb: speed,
          );
        }
      }

      await sink.flush();
      await sink.close();
      stopwatch.stop();

      state.value = state.value.copyWith(
        status: PhoneOtaStatus.readyToInstall,
        progress: 1.0,
        receivedBytes: received,
        totalBytes: total,
        downloadedApkPath: apkFile.path,
      );

      // Trigger installer automatically
      await installApk();
    } catch (e) {
      debugPrint('[PHONE OTA] Download failed: $e');
      state.value = state.value.copyWith(
        status: PhoneOtaStatus.error,
        errorMessage: 'Download error: $e',
      );
    }
  }

  /// Opens the downloaded APK with the system installer
  Future<void> installApk() async {
    final apkPath = state.value.downloadedApkPath;
    if (apkPath == null || !File(apkPath).existsSync()) {
      state.value = state.value.copyWith(
        status: PhoneOtaStatus.error,
        errorMessage: 'APK file not found on device.',
      );
      return;
    }

    try {
      final result = await OpenFilex.open(
        apkPath,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        debugPrint('[PHONE OTA] OpenFilex result: ${result.message}');
      }
    } catch (e) {
      debugPrint('[PHONE OTA] Install launch error: $e');
      state.value = state.value.copyWith(
        status: PhoneOtaStatus.error,
        errorMessage: 'Could not open installer: $e',
      );
    }
  }
}
