import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum OtaStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  installing,
  error,
}

class OtaUpdateInfo {
  final String version;
  final int build;
  final String changelog;
  final int sizeBytes;
  final String? releasedAt;

  const OtaUpdateInfo({
    required this.version,
    required this.build,
    required this.changelog,
    required this.sizeBytes,
    this.releasedAt,
  });

  factory OtaUpdateInfo.fromJson(Map<String, dynamic> json) {
    return OtaUpdateInfo(
      version: json['version'] as String? ?? '1.0.0',
      build: json['build'] as int? ?? 1,
      changelog: json['changelog'] as String? ?? 'General improvements and fixes',
      sizeBytes: json['size_bytes'] as int? ?? 0,
      releasedAt: json['released_at'] as String?,
    );
  }
}

class OtaState {
  final OtaStatus status;
  final String currentVersion;
  final int currentBuild;
  final OtaUpdateInfo? updateInfo;
  final double progress; // 0.0 to 1.0
  final int receivedBytes;
  final int totalBytes;
  final double downloadSpeedMb;
  final String? errorMessage;
  final String? downloadedZipPath;

  const OtaState({
    required this.status,
    required this.currentVersion,
    required this.currentBuild,
    this.updateInfo,
    this.progress = 0.0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.downloadSpeedMb = 0.0,
    this.errorMessage,
    this.downloadedZipPath,
  });

  OtaState copyWith({
    OtaStatus? status,
    String? currentVersion,
    int? currentBuild,
    OtaUpdateInfo? updateInfo,
    double? progress,
    int? receivedBytes,
    int? totalBytes,
    double? downloadSpeedMb,
    String? errorMessage,
    String? downloadedZipPath,
  }) {
    return OtaState(
      status: status ?? this.status,
      currentVersion: currentVersion ?? this.currentVersion,
      currentBuild: currentBuild ?? this.currentBuild,
      updateInfo: updateInfo ?? this.updateInfo,
      progress: progress ?? this.progress,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadSpeedMb: downloadSpeedMb ?? this.downloadSpeedMb,
      errorMessage: errorMessage ?? this.errorMessage,
      downloadedZipPath: downloadedZipPath ?? this.downloadedZipPath,
    );
  }
}

class DesktopOtaUpdateService {
  static final DesktopOtaUpdateService _instance = DesktopOtaUpdateService._internal();
  factory DesktopOtaUpdateService() => _instance;
  DesktopOtaUpdateService._internal();

  final http.Client _client = http.Client();
  final ValueNotifier<OtaState> state = ValueNotifier<OtaState>(
    const OtaState(
      status: OtaStatus.idle,
      currentVersion: '1.0.4',
      currentBuild: 5,
    ),
  );

  static const _keyJustUpdated = 'duebits_just_updated_flag';
  static const _keyLastCheck = 'duebits_last_ota_check';

  Future<String> _resolveServerUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString('duebits-phone-server-url') ?? 
                       prefs.getString('duebits-server-url') ?? '';
      if (savedUrl.isNotEmpty) {
        return savedUrl.endsWith('/') ? savedUrl.substring(0, savedUrl.length - 1) : savedUrl;
      }
    } catch (_) {}

    // Test localhost default
    try {
      final localUri = Uri.parse('http://localhost:8642/health');
      final resp = await _client.get(localUri).timeout(const Duration(milliseconds: 600));
      if (resp.statusCode == 200) {
        return 'http://localhost:8642';
      }
    } catch (_) {}

    // Fallback public server url (configure in Settings)
    return '';
  }

  /// Initial check on startup
  Future<void> init() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final currentVer = info.version.isNotEmpty ? info.version : '1.0.4';
      final currentBuild = int.tryParse(info.buildNumber) ?? 5;
      state.value = state.value.copyWith(
        currentVersion: currentVer,
        currentBuild: currentBuild,
      );
    } catch (_) {}

    // Check if we just updated
    await checkJustUpdated();

    // Perform non-blocking background check
    checkForUpdates(silent: true);
  }

  /// Checks if app was launched right after an OTA update
  Future<bool> checkJustUpdated() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final justUpdated = prefs.getBool(_keyJustUpdated) ?? false;
      if (justUpdated) {
        await prefs.remove(_keyJustUpdated);
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Check server for latest desktop build
  Future<void> checkForUpdates({bool silent = false}) async {
    if (state.value.status == OtaStatus.checking || state.value.status == OtaStatus.downloading) {
      return;
    }

    state.value = state.value.copyWith(
      status: OtaStatus.checking,
      errorMessage: null,
    );

    try {
      final info = await PackageInfo.fromPlatform();
      final currentVer = info.version.isNotEmpty ? info.version : state.value.currentVersion;
      final currentBuild = int.tryParse(info.buildNumber) ?? state.value.currentBuild;

      final serverUrl = await _resolveServerUrl();
      final versionUri = Uri.parse('$serverUrl/desktop/version');

      final resp = await _client.get(
        versionUri,
        headers: {'ngrok-skip-browser-warning': '1'},
      ).timeout(const Duration(seconds: 5));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final updateInfo = OtaUpdateInfo.fromJson(data);

        // Check if server build or version is newer
        final isNewer = updateInfo.build > currentBuild || _isVersionGreater(updateInfo.version, currentVer);

        if (isNewer) {
          state.value = state.value.copyWith(
            status: OtaStatus.available,
            currentVersion: currentVer,
            currentBuild: currentBuild,
            updateInfo: updateInfo,
          );
        } else {
          state.value = state.value.copyWith(
            status: OtaStatus.upToDate,
            currentVersion: currentVer,
            currentBuild: currentBuild,
            updateInfo: updateInfo,
          );
        }
      } else {
        if (!silent) {
          state.value = state.value.copyWith(
            status: OtaStatus.error,
            errorMessage: 'Server returned ${resp.statusCode}',
          );
        } else {
          state.value = state.value.copyWith(status: OtaStatus.idle);
        }
      }
    } catch (e) {
      debugPrint('[OTA] Check failed: $e');
      if (!silent) {
        state.value = state.value.copyWith(
          status: OtaStatus.error,
          errorMessage: 'Could not connect to update server.',
        );
      } else {
        state.value = state.value.copyWith(status: OtaStatus.idle);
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

  /// Downloads the release zip package with progress tracking
  Future<void> downloadUpdate() async {
    if (state.value.updateInfo == null) return;
    if (state.value.status == OtaStatus.downloading) return;

    state.value = state.value.copyWith(
      status: OtaStatus.downloading,
      progress: 0.0,
      receivedBytes: 0,
      downloadSpeedMb: 0.0,
      errorMessage: null,
    );

    try {
      final serverUrl = await _resolveServerUrl();
      final downloadUri = Uri.parse('$serverUrl/desktop/download');

      final req = http.Request('GET', downloadUri);
      req.headers['ngrok-skip-browser-warning'] = '1';

      final streamedResponse = await _client.send(req).timeout(const Duration(seconds: 15));

      if (streamedResponse.statusCode != 200) {
        state.value = state.value.copyWith(
          status: OtaStatus.error,
          errorMessage: 'Download failed (${streamedResponse.statusCode})',
        );
        return;
      }

      final total = streamedResponse.contentLength ?? state.value.updateInfo!.sizeBytes;
      final tempDir = Directory.systemTemp;
      final zipFile = File('${tempDir.path}\\duebits_update_${state.value.updateInfo!.build}.zip');
      
      if (zipFile.existsSync()) {
        try {
          zipFile.deleteSync();
        } catch (_) {}
      }

      final sink = zipFile.openWrite();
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
        status: OtaStatus.readyToInstall,
        progress: 1.0,
        receivedBytes: received,
        totalBytes: total,
        downloadedZipPath: zipFile.path,
      );
    } catch (e) {
      debugPrint('[OTA] Download failed: $e');
      state.value = state.value.copyWith(
        status: OtaStatus.error,
        errorMessage: 'Download failed: $e',
      );
    }
  }

  /// Creates detached batch script, closes current app, extracts files, and relaunches
  Future<void> installAndRestart() async {
    final zipPath = state.value.downloadedZipPath;
    if (zipPath == null || !File(zipPath).existsSync()) {
      state.value = state.value.copyWith(
        status: OtaStatus.error,
        errorMessage: 'Update package not found on disk. Please download again.',
      );
      return;
    }

    state.value = state.value.copyWith(status: OtaStatus.installing);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyJustUpdated, true);

      final exePath = Platform.resolvedExecutable;
      final appDir = File(exePath).parent.path;
      final currentPid = pid;

      final tempDir = Directory.systemTemp;
      final scriptFile = File('${tempDir.path}\\duebits_updater.bat');

      // Create resilient, atomic updater script
      final scriptContent = '''
@echo off
setlocal enabledelayedexpansion
title DUEBITS Updater

set "TARGET_DIR=$appDir"
set "ZIP_PATH=$zipPath"
set "EXE_PATH=$exePath"
set "APP_PID=$currentPid"

echo Waiting for Duebits (PID %APP_PID%) to exit...
:WAIT_LOOP
tasklist /fi "PID eq %APP_PID%" 2>nul | findstr /i "%APP_PID%" >nul
if %ERRORLEVEL% equ 0 (
    timeout /t 1 /nobreak >nul
    goto WAIT_LOOP
)

:: Wait half second for file lock release
timeout /t 1 /nobreak >nul

echo Extracting update files...
tar -xf "%ZIP_PATH%" -C "%TARGET_DIR%"
if %ERRORLEVEL% neq 0 (
    powershell -NoProfile -Command "Expand-Archive -Path '%ZIP_PATH%' -DestinationPath '%TARGET_DIR%' -Force"
)

:: Clean up zip
del /f /q "%ZIP_PATH%" 2>nul

echo Relaunching updated Duebits...
start "" "%EXE_PATH%" --updated

:: Self delete
(goto) 2>nul & del "%~f0"
''';

      await scriptFile.writeAsString(scriptContent, flush: true);

      // Launch updater script detached
      await Process.start(
        'cmd.exe',
        ['/c', scriptFile.path],
        mode: ProcessStartMode.detached,
      );

      // Cleanly exit current process
      exit(0);
    } catch (e) {
      debugPrint('[OTA] Install failed: $e');
      state.value = state.value.copyWith(
        status: OtaStatus.error,
        errorMessage: 'Failed to launch updater: $e',
      );
    }
  }

  void resetState() {
    state.value = state.value.copyWith(
      status: OtaStatus.idle,
      progress: 0.0,
      errorMessage: null,
    );
  }
}
