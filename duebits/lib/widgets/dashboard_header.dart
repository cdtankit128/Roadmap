import 'package:flutter/material.dart';
import '../theme/duebits_theme.dart';

class DashboardHeader extends StatelessWidget {
  final int pct;
  final int streak;
  final String currentFocus;
  final int remainCount;

  const DashboardHeader({
    super.key,
    required this.pct,
    required this.streak,
    required this.currentFocus,
    required this.remainCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(40, 32, 40, 24),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: DuebitsColors.border, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: title + stats
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left — Title
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Student → ',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            height: 1.2,
                            color: DuebitsColors.textPrimary,
                          ),
                        ),
                        ShaderMask(
                          shaderCallback: (bounds) => LinearGradient(
                            colors: [
                              DuebitsColors.greenPri,
                              DuebitsColors.purple,
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            'Hired.',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.8,
                              height: 1.2,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '6-Month Dev Roadmap · 2026',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: DuebitsColors.textMuted,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),

              // Right — Stats
              Row(
                children: [
                  _StatBadge(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: const Color(0xFFF97316),
                    value: '$streak',
                    label: 'Day Streak',
                  ),
                  const SizedBox(width: 12),
                  _StatBadge(
                    icon: Icons.access_time_rounded,
                    iconColor: DuebitsColors.greenPri,
                    value: currentFocus,
                    label: 'Current Focus',
                    isFocus: true,
                  ),
                  const SizedBox(width: 12),
                  _StatBadge(
                    icon: Icons.check_box_rounded,
                    iconColor: DuebitsColors.purple,
                    value: '$remainCount',
                    label: 'Tasks Left',
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Progress bar
          Row(
            children: [
              Text(
                'Overall Progress',
                style: TextStyle(
                  fontSize: 12,
                  color: DuebitsColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: DuebitsColors.greenPri,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(
                children: [
                  Container(
                    color: const Color(0x0DFFFFFF),
                  ),
                  FractionallySizedBox(
                    widthFactor: pct / 100.0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [DuebitsColors.greenPri, DuebitsColors.purple],
                        ),
                        borderRadius: BorderRadius.circular(3),
                        boxShadow: [
                          BoxShadow(
                            color: DuebitsColors.greenPriGlow,
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBadge extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final bool isFocus;

  const _StatBadge({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.isFocus = false,
  });

  @override
  State<_StatBadge> createState() => _StatBadgeState();
}

class _StatBadgeState extends State<_StatBadge> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: DuebitsColors.bgCard,
          border: Border.all(
            color: _hovered ? DuebitsColors.borderHover : DuebitsColors.border,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: _hovered
              ? const [BoxShadow(color: Color(0x26000000), blurRadius: 16, offset: Offset(0, 4))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 20, color: widget.iconColor),
            const SizedBox(width: 11),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                widget.isFocus
                    ? ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 160),
                        child: Text(
                          widget.value,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DuebitsColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : Text(
                        widget.value,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: DuebitsColors.textPrimary,
                        ),
                      ),
                const SizedBox(height: 2),
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: DuebitsColors.textMuted,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
