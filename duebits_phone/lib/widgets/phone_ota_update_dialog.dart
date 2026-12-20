import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/phone_ota_update_service.dart';

class PhoneOtaUpdateDialog extends StatelessWidget {
  const PhoneOtaUpdateDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (context) => const PhoneOtaUpdateDialog(),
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
    final otaService = PhoneOtaUpdateService();

    return ValueListenableBuilder<PhoneOtaState>(
      valueListenable: otaService.state,
      builder: (context, state, _) {
        final updateInfo = state.updateInfo;
        final isDownloading = state.status == PhoneOtaStatus.downloading;
        final isReady = state.status == PhoneOtaStatus.readyToInstall;
        final isError = state.status == PhoneOtaStatus.error;
        final isChecking = state.status == PhoneOtaStatus.checking;
        final isUpToDate = state.status == PhoneOtaStatus.upToDate;

        const colorAccent = Color(0xFF38BDF8); // Sky blue
        const colorPurple = Color(0xFF8B5CF6);
        const colorCard = Color(0xFF1E1E1E);
        const colorBorder = Color(0xFF2D2D2D);

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colorCard.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colorBorder, width: 1),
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
                            color: colorAccent.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: colorAccent.withOpacity(0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.system_update_rounded,
                            color: colorAccent,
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
                                        ? 'Ready to Install'
                                        : 'Update Available'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isUpToDate
                                    ? 'DUEBITS Phone v${state.currentVersion} is the latest.'
                                    : 'A new version of Duebits Phone is available.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isDownloading)
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.grey, size: 20),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Version comparison pills
                    if (updateInfo != null && !isUpToDate) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141414),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorBorder),
                        ),
                        child: Row(
                          children: [
                            _buildVersionPill(
                              label: 'Current',
                              version: 'v${state.currentVersion}',
                              isAccent: false,
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 14, color: Colors.grey),
                            const SizedBox(width: 8),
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
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey[400],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Changelog Section
                    if (updateInfo != null && !isUpToDate) ...[
                      const Text(
                        "WHAT'S NEW",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 120),
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141414).withOpacity(0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colorBorder.withOpacity(0.5)),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            updateInfo.changelog,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFFCCCCCC),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Error Message
                    if (isError) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF43F5E).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFF43F5E).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded, color: Color(0xFFF43F5E), size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.errorMessage ?? 'An error occurred during update.',
                                style: const TextStyle(fontSize: 12, color: Color(0xFFF43F5E)),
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
                              const Text(
                                'Downloading APK...',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                '${(state.progress * 100).toInt()}% · ${_formatBytes(state.receivedBytes)} / ${_formatBytes(state.totalBytes)}',
                                style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: state.progress > 0 ? state.progress : null,
                              backgroundColor: const Color(0xFF141414),
                              color: colorAccent,
                              minHeight: 6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${state.downloadSpeedMb.toStringAsFixed(1)} MB/s',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Action Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!isDownloading)
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              isUpToDate ? 'Close' : 'Later',
                              style: const TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          ),
                        const SizedBox(width: 10),
                        if (isUpToDate)
                          ElevatedButton.icon(
                            onPressed: isChecking ? null : () => otaService.checkForUpdates(silent: false),
                            icon: isChecking
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 16),
                            label: Text(isChecking ? 'Checking...' : 'Check Again'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorAccent,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                          )
                        else if (isReady)
                          ElevatedButton.icon(
                            onPressed: () => otaService.installApk(),
                            icon: const Icon(Icons.install_mobile_rounded, size: 16),
                            label: const Text('Install Now'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorAccent,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            ),
                          )
                        else if (!isDownloading)
                          ElevatedButton.icon(
                            onPressed: () => otaService.downloadUpdate(),
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: const Text('Download & Install'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorAccent,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    const colorAccent = Color(0xFF38BDF8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isAccent ? colorAccent.withOpacity(0.15) : const Color(0xFF252526),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isAccent ? colorAccent.withOpacity(0.4) : const Color(0xFF2D2D2D),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 10.5,
              color: isAccent ? colorAccent : Colors.grey,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            version,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isAccent ? colorAccent : Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
