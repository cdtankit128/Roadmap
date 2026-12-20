import 'package:flutter/material.dart';
import '../models/roadmap_models.dart';
import '../theme/duebits_theme.dart';
import 'phase_timeline.dart';

class StatsPanel extends StatelessWidget {
  final List<Phase> phases;
  final List<PhaseProgress> phaseProgress;
  final int activePhase;
  final ValueChanged<int> onPhaseClick;
  final int doneCount;
  final int totalCount;
  final int remainCount;
  final int pct;
  final int streak;
  final String currentFocus;

  const StatsPanel({
    super.key,
    required this.phases,
    required this.phaseProgress,
    required this.activePhase,
    required this.onPhaseClick,
    required this.doneCount,
    required this.totalCount,
    required this.remainCount,
    required this.pct,
    required this.streak,
    required this.currentFocus,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 340,
      child: Column(
        children: [
          // Overview
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardTitle(icon: Icons.bar_chart_rounded, title: 'Roadmap Overview'),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: _StatCell(value: '$doneCount', label: 'Completed', isGradient: true)),
                    Expanded(child: _StatCell(value: '$totalCount', label: 'Total')),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: _StatCell(value: '$remainCount', label: 'Remaining')),
                    Expanded(child: _StatCell(value: '$pct%', label: 'Progress', isGradient: true)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Streak
          _Card(
            child: Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  size: 28,
                  color: Color(0xFFF97316),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak Day Streak',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: DuebitsColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      streak > 0 ? 'Keep the momentum going!' : 'Complete a task to start!',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: DuebitsColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Current Focus
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardTitle(icon: Icons.gps_fixed_rounded, title: 'Current Focus'),
                const SizedBox(height: 12),
                Text(
                  currentFocus,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                    color: DuebitsColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Phases
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardTitle(icon: Icons.format_list_bulleted_rounded, title: 'Phases'),
                const SizedBox(height: 8),
                for (int i = 0; i < phases.length; i++)
                  _PhaseRow(
                    name: phases[i].headline,
                    pct: phaseProgress[i].pct,
                    color: DuebitsColors.phaseAccents[i],
                    isActive: activePhase == i,
                    isLast: i == phases.length - 1,
                    onTap: () => onPhaseClick(i),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatefulWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
        decoration: BoxDecoration(
          color: DuebitsColors.bgCard,
          border: Border.all(
            color: _hovered ? DuebitsColors.borderHover : DuebitsColors.border,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: widget.child,
      ),
    );
  }
}

class _CardTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  const _CardTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: DuebitsColors.textMuted.withOpacity(0.5)),
        const SizedBox(width: 6),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w600,
            color: DuebitsColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  final String value;
  final String label;
  final bool isGradient;
  const _StatCell({required this.value, required this.label, this.isGradient = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isGradient
            ? ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [DuebitsColors.greenPri, DuebitsColors.purple],
                ).createShader(bounds),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    letterSpacing: -0.5,
                    color: Colors.white,
                  ),
                ),
              )
            : Text(
                value,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  letterSpacing: -0.5,
                  color: DuebitsColors.textPrimary,
                ),
              ),
        const SizedBox(height: 7),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
            color: DuebitsColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _PhaseRow extends StatefulWidget {
  final String name;
  final int pct;
  final Color color;
  final bool isActive;
  final bool isLast;
  final VoidCallback onTap;

  const _PhaseRow({
    required this.name,
    required this.pct,
    required this.color,
    required this.isActive,
    required this.isLast,
    required this.onTap,
  });

  @override
  State<_PhaseRow> createState() => _PhaseRowState();
}

class _PhaseRowState extends State<_PhaseRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: widget.isLast
                ? null
                : Border(
                    bottom: BorderSide(color: DuebitsColors.border, width: 1),
                  ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: widget.isActive
                            ? DuebitsColors.greenPri
                            : (_hovered
                                ? DuebitsColors.textPrimary
                                : DuebitsColors.textSecondary),
                      ),
                    ),
                  ),
                  Text(
                    '${widget.pct}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: DuebitsColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 3,
                  child: Stack(
                    children: [
                      Container(color: const Color(0x0DFFFFFF)),
                      FractionallySizedBox(
                        widthFactor: widget.pct / 100.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: widget.color,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
