import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/duebits_theme.dart';

class ClockWidget extends StatefulWidget {
  const ClockWidget({super.key});

  @override
  State<ClockWidget> createState() => _ClockWidgetState();
}

class _ClockWidgetState extends State<ClockWidget> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Clock',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: DuebitsColors.textPrimary,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _formatDate(_now),
              style: TextStyle(
                fontSize: 15,
                color: DuebitsColors.textSecondary,
              ),
            ),
            const SizedBox(height: 48),

            // Analog clock + digital clock side by side
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Analog clock
                  _AnalogClock(now: _now),
                  const SizedBox(width: 60),
                  // Digital clock + info
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatTime(_now),
                        style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2,
                          height: 1,
                          color: DuebitsColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _formatAmPm(_now),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: DuebitsColors.greenPri,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _InfoRow(
                        icon: Icons.calendar_today_rounded,
                        label: 'Day',
                        value: _dayOfWeek(_now),
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        icon: Icons.schedule_rounded,
                        label: 'Timezone',
                        value: _now.timeZoneName,
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        icon: Icons.timelapse_rounded,
                        label: 'Week',
                        value: 'Week ${_weekOfYear(_now)}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 64),

            // World clocks
            Text(
              'World Clocks',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: DuebitsColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _WorldClockCard(
                    city: 'New York',
                    offset: const Duration(hours: -5),
                    now: _now),
                _WorldClockCard(
                    city: 'London',
                    offset: Duration.zero,
                    now: _now),
                _WorldClockCard(
                    city: 'Dubai',
                    offset: const Duration(hours: 4),
                    now: _now),
                _WorldClockCard(
                    city: 'India',
                    offset: const Duration(hours: 5, minutes: 30),
                    now: _now),
                _WorldClockCard(
                    city: 'Tokyo',
                    offset: const Duration(hours: 9),
                    now: _now),
                _WorldClockCard(
                    city: 'Sydney',
                    offset: const Duration(hours: 11),
                    now: _now),
              ],
            ),
            const SizedBox(height: 64),

            // Pomodoro-style focus timer
            const _FocusTimer(),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    return '${h.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }

  String _formatAmPm(DateTime dt) => dt.hour >= 12 ? 'PM' : 'AM';

  String _formatDate(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  String _dayOfWeek(DateTime dt) {
    const days = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return days[dt.weekday - 1];
  }

  int _weekOfYear(DateTime dt) {
    final jan1 = DateTime(dt.year, 1, 1);
    return ((dt.difference(jan1).inDays + jan1.weekday - 1) / 7).ceil();
  }
}

// ─── Analog Clock ────────────────────────────────────────────────
class _AnalogClock extends StatelessWidget {
  final DateTime now;
  const _AnalogClock({required this.now});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: DuebitsColors.bgCard,
        border: Border.all(color: DuebitsColors.border, width: 2),
        boxShadow: [
          BoxShadow(
            color: DuebitsColors.greenPriGlow,
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      child: CustomPaint(
        painter: _ClockPainter(now: now),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  final DateTime now;
  _ClockPainter({required this.now});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Hour markers
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30 - 90) * pi / 180;
      final isMain = i % 3 == 0;
      final innerR = radius - (isMain ? 20 : 14);
      final outerR = radius - 8;
      final p1 = Offset(center.dx + innerR * cos(angle), center.dy + innerR * sin(angle));
      final p2 = Offset(center.dx + outerR * cos(angle), center.dy + outerR * sin(angle));
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = isMain
              ? DuebitsColors.textPrimary
              : DuebitsColors.textMuted
          ..strokeWidth = isMain ? 3 : 1.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Minute ticks
    for (int i = 0; i < 60; i++) {
      if (i % 5 != 0) {
        final angle = (i * 6 - 90) * pi / 180;
        final innerR = radius - 10;
        final outerR = radius - 8;
        final p1 = Offset(center.dx + innerR * cos(angle), center.dy + innerR * sin(angle));
        final p2 = Offset(center.dx + outerR * cos(angle), center.dy + outerR * sin(angle));
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = DuebitsColors.textDim
            ..strokeWidth = 0.8
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Hour hand
    final hourAngle = ((now.hour % 12) * 30 + now.minute * 0.5 - 90) * pi / 180;
    _drawHand(canvas, center, hourAngle, radius * 0.45, 4.0, DuebitsColors.textPrimary);

    // Minute hand
    final minuteAngle = (now.minute * 6 + now.second * 0.1 - 90) * pi / 180;
    _drawHand(canvas, center, minuteAngle, radius * 0.65, 2.5, DuebitsColors.greenPri);

    // Second hand
    final secondAngle = (now.second * 6 - 90) * pi / 180;
    _drawHand(canvas, center, secondAngle, radius * 0.7, 1.2, DuebitsColors.rose);

    // Center dot
    canvas.drawCircle(center, 5, Paint()..color = DuebitsColors.greenPri);
    canvas.drawCircle(center, 2.5, Paint()..color = DuebitsColors.bgVoid);
  }

  void _drawHand(Canvas canvas, Offset center, double angle, double length, double width, Color color) {
    final end = Offset(center.dx + length * cos(angle), center.dy + length * sin(angle));
    canvas.drawLine(
      center,
      end,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ClockPainter oldDelegate) => true;
}

// ─── Info Row ────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: DuebitsColors.textMuted),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: DuebitsColors.textMuted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: DuebitsColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

// ─── World Clock Card ────────────────────────────────────────────
class _WorldClockCard extends StatelessWidget {
  final String city;
  final Duration offset;
  final DateTime now;

  const _WorldClockCard({
    required this.city,
    required this.offset,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final utc = now.toUtc().add(offset);
    final h = utc.hour % 12 == 0 ? 12 : utc.hour % 12;
    final amPm = utc.hour >= 12 ? 'PM' : 'AM';
    final time = '${h.toString().padLeft(2, '0')}:${utc.minute.toString().padLeft(2, '0')}';
    final sign = offset.isNegative ? '' : '+';
    final offsetHours = offset.inMinutes / 60;
    final offsetStr = offsetHours == offsetHours.roundToDouble()
        ? '$sign${offsetHours.toInt()}'
        : '$sign${offsetHours.toStringAsFixed(1)}';

    return Container(
      width: 160,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            city,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: DuebitsColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'UTC $offsetStr',
            style: TextStyle(
              fontSize: 11,
              color: DuebitsColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            time,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: DuebitsColors.greenPri,
              letterSpacing: -1,
            ),
          ),
          Text(
            amPm,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: DuebitsColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Focus Timer (Pomodoro) ──────────────────────────────────────
class _FocusTimer extends StatefulWidget {
  const _FocusTimer();

  @override
  State<_FocusTimer> createState() => _FocusTimerState();
}

class _FocusTimerState extends State<_FocusTimer> {
  static const _focusDuration = 25 * 60; // 25 minutes
  static const _breakDuration = 5 * 60;  // 5 minutes
  int _remaining = _focusDuration;
  bool _running = false;
  bool _isBreak = false;
  Timer? _timer;

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() {
          if (_remaining > 0) {
            _remaining--;
          } else {
            _timer?.cancel();
            _running = false;
            _isBreak = !_isBreak;
            _remaining = _isBreak ? _breakDuration : _focusDuration;
          }
        });
      });
      setState(() => _running = true);
    }
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _isBreak = false;
      _remaining = _focusDuration;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mins = (_remaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_remaining % 60).toString().padLeft(2, '0');
    final total = _isBreak ? _breakDuration : _focusDuration;
    final progress = 1.0 - (_remaining / total);

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isBreak ? Icons.coffee_rounded : Icons.center_focus_strong_rounded,
                color: _isBreak ? DuebitsColors.orange : DuebitsColors.greenPri,
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                _isBreak ? 'Break Time' : 'Focus Timer',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: DuebitsColors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: _isBreak ? DuebitsColors.orangeSoft : DuebitsColors.greenPriSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _isBreak ? '5 min break' : '25 min focus',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _isBreak ? DuebitsColors.orange : DuebitsColors.greenPri,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Center(
            child: Text(
              '$mins:$secs',
              style: TextStyle(
                fontSize: 72,
                fontWeight: FontWeight.w800,
                letterSpacing: -3,
                color: _isBreak ? DuebitsColors.orange : DuebitsColors.greenPri,
              ),
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: const Color(0x0DFFFFFF),
                valueColor: AlwaysStoppedAnimation(
                  _isBreak ? DuebitsColors.orange : DuebitsColors.greenPri,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _TimerButton(
                icon: _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                label: _running ? 'Pause' : 'Start',
                color: DuebitsColors.greenPri,
                onTap: _toggle,
              ),
              const SizedBox(width: 16),
              _TimerButton(
                icon: Icons.restart_alt_rounded,
                label: 'Reset',
                color: DuebitsColors.textMuted,
                onTap: _reset,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _TimerButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_TimerButton> createState() => _TimerButtonState();
}

class _TimerButtonState extends State<_TimerButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: _hovered
                ? widget.color.withOpacity(0.15)
                : widget.color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.color.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 18, color: widget.color),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: widget.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
