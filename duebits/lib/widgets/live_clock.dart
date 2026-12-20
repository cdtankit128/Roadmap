import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/duebits_theme.dart';

class LiveClockIST extends StatefulWidget {
  const LiveClockIST({super.key});

  @override
  State<LiveClockIST> createState() => _LiveClockISTState();
}

class _LiveClockISTState extends State<LiveClockIST> {
  late Timer _timer;
  DateTime _ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = _ist.hour % 12 == 0 ? 12 : _ist.hour % 12;
    final m = _ist.minute.toString().padLeft(2, '0');
    final s = _ist.second.toString().padLeft(2, '0');
    final amPm = _ist.hour >= 12 ? 'PM' : 'AM';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DuebitsColors.border.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.access_time_filled_rounded,
            color: DuebitsColors.greenPri,
            size: 18,
          ),
          const SizedBox(width: 12),
          Text(
            '$h:$m:$s',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: DuebitsColors.textPrimary,
              letterSpacing: -0.5,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                amPm,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: DuebitsColors.greenPri,
                  height: 1,
                ),
              ),
              Text(
                'IST',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: DuebitsColors.textMuted,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
