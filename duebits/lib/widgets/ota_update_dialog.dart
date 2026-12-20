import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/desktop_ota_update_service.dart';
import '../theme/duebits_theme.dart';

class OtaUpdateDialog extends StatelessWidget {
  const OtaUpdateDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (context) => const OtaUpdateDialog(),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final otaService = DesktopOtaUpdateService();

    return ValueListenableBuilder<OtaState>(
      valueListenable: otaService.state,
      builder: (context, state, _) {
        final updateInfo = state.updateInfo;
        final isDownloading = state.status == OtaStatus.downloading;
        final isReady = state.status == OtaStatus.readyToInstall;
        final isInstalling = state.status == OtaStatus.installing;
        final isError = state.status == OtaStatus.error;
        final isChecking = state.status == OtaStatus.checking;
        final isUpToDate = state.status == OtaStatus.upToDate;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: 520,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: DuebitsColors.bgSurface.withOpacity(0.92),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: DuebitsColors.border.withOpacity(0.8),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.6),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: DuebitsColors.greenPri.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: DuebitsColors.greenPri.withOpacity(0.3),
                            ),
                          ),
                          child: Icon(
                            Icons.system_update_alt_rounded,
                            color: DuebitsColors.greenPri,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isUpToDate
                                    ? 'You Are Up To Date'
                                    : (isReady
                                        ? 'Update Ready to Install'
                                        : 'Software Update Available'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: DuebitsColors.textPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isUpToDate
                                    ? 'Duebits v${state.currentVersion} is the latest version.'
                                    : 'A new version of Duebits is ready for download.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: DuebitsColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isDownloading && !isInstalling)
                          IconButton(
                            icon: Icon(
                              Icons.close_rounded,
                              color: DuebitsColors.textMuted,
                              size: 20,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Version comparison pills
                    if (updateInfo != null && !isUpToDate) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: DuebitsColors.bgVoid.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: DuebitsColors.border),
                        ),
                        child: Row(
                          children: [
                            _buildVersionPill(
                              label: 'Current',
                              version: 'v${state.currentVersion}',
                              isAccent: false,
                            ),
                            const SizedBox(width: 10),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: DuebitsColors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            _buildVersionPill(
                              label: 'Latest',
                              version: 'v${updateInfo.version} (b${updateInfo.build})',
                              isAccent: true,
                            ),
                            const Spacer(),
                            if (updateInfo.sizeBytes > 0)
                              Text(
                                _formatBytes(updateInfo.sizeBytes),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: DuebitsColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Changelog Section
                    if (updateInfo != null && !isUpToDate) ...[
                      Text(
                        "WHAT'S NEW",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 140),
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DuebitsColors.bgVoid.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: DuebitsColors.border.withOpacity(0.5)),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            updateInfo.changelog,
                            style: TextStyle(
                              fontSize: 13,
                              color: DuebitsColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Error Message
                    if (isError) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: DuebitsColors.rose.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: DuebitsColors.rose.withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline_rounded, color: DuebitsColors.rose, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.errorMessage ?? 'An error occurred during update.',
                                style: TextStyle(fontSize: 12, color: DuebitsColors.rose),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Progress Bar during download
                    if (isDownloading) ...[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Downloading update...',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: DuebitsColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${(state.progress * 100).toInt()}% · ${_formatBytes(state.receivedBytes)} / ${_formatBytes(state.totalBytes)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: DuebitsColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: state.progress > 0 ? state.progress : null,
                              backgroundColor: DuebitsColors.bgVoid,
                              color: DuebitsColors.greenPri,
                              minHeight: 6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${state.downloadSpeedMb.toStringAsFixed(1)} MB/s',
                              style: TextStyle(
                                fontSize: 11,
                                color: DuebitsColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Bottom Action Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!isDownloading && !isInstalling)
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              isUpToDate ? 'Close' : 'Later',
                              style: TextStyle(
                                color: DuebitsColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        const SizedBox(width: 10),
                        if (isUpToDate)
                          ElevatedButton.icon(
                            onPressed: () {
                              otaService.checkForUpdates(silent: false);
                            },
                            icon: isChecking
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 16),
                            label: Text(isChecking ? 'Checking...' : 'Check Again'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DuebitsColors.greenPri,
                              foregroundColor: DuebitsColors.bgVoid,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                          )
                        else if (isReady)
                          ElevatedButton.icon(
                            onPressed: isInstalling ? null : () => otaService.installAndRestart(),
                            icon: const Icon(Icons.restart_alt_rounded, size: 16),
                            label: Text(isInstalling ? 'Restarting...' : 'Restart & Update Now'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DuebitsColors.greenPri,
                              foregroundColor: DuebitsColors.bgVoid,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            ),
                          )
                        else if (!isDownloading)
                          ElevatedButton.icon(
                            onPressed: () => otaService.downloadUpdate(),
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: const Text('Download & Update'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DuebitsColors.greenPri,
                              foregroundColor: DuebitsColors.bgVoid,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVersionPill({
    required String label,
    required String version,
    required bool isAccent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isAccent
            ? DuebitsColors.greenPri.withOpacity(0.15)
            : DuebitsColors.bgSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isAccent
              ? DuebitsColors.greenPri.withOpacity(0.4)
              : DuebitsColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              color: isAccent ? DuebitsColors.greenPri : DuebitsColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            version,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: isAccent ? DuebitsColors.greenPri : DuebitsColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
