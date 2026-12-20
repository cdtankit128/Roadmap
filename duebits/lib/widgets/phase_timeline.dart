import 'package:flutter/material.dart';
import '../models/roadmap_models.dart';
import '../theme/duebits_theme.dart';

class PhaseProgress {
  final int total;
  final int done;
  final int pct;
  const PhaseProgress({required this.total, required this.done, required this.pct});
}

const _phaseIcons = [
  Icons.layers_rounded,
  Icons.bar_chart_rounded,
  Icons.mail_rounded,
  Icons.work_rounded,
];

class PhaseTimeline extends StatelessWidget {
  final List<Phase> phases;
  final List<PhaseProgress> phaseProgress;
  final int activePhase;
  final ValueChanged<int> onPhaseClick;

  const PhaseTimeline({
    super.key,
    required this.phases,
    required this.phaseProgress,
    required this.activePhase,
    required this.onPhaseClick,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 28, 40, 32),
      child: Row(
        children: List.generate(phases.length, (i) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: i == 0 ? 0 : 8,
                right: i == phases.length - 1 ? 0 : 8,
              ),
              child: _PhaseCard(
                phase: phases[i],
                progress: phaseProgress[i],
                isActive: activePhase == i,
                accent: DuebitsColors.phaseAccents[i],
                accentSoft: DuebitsColors.phaseSoft[i],
                icon: _phaseIcons[i],
                onTap: () => onPhaseClick(i),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _PhaseCard extends StatefulWidget {
  final Phase phase;
  final PhaseProgress progress;
  final bool isActive;
  final Color accent;
  final Color accentSoft;
  final IconData icon;
  final VoidCallback onTap;

  const _PhaseCard({
    required this.phase,
    required this.progress,
    required this.isActive,
    required this.accent,
    required this.accentSoft,
    required this.icon,
    required this.onTap,
  });

  @override
  State<_PhaseCard> createState() => _PhaseCardState();
}

class _PhaseCardState extends State<_PhaseCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isActive = widget.isActive;
    final accent = widget.accent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
          margin: const EdgeInsets.only(top: 2, bottom: 2),
          decoration: BoxDecoration(
            color: isActive
                ? Color.alphaBlend(accent.withOpacity(0.04), DuebitsColors.bgCard)
                : (_hovered ? DuebitsColors.bgCardHover : DuebitsColors.bgCard),
            border: Border.all(
              color: isActive
                  ? accent.withOpacity(0.35)
                  : (_hovered ? DuebitsColors.borderHover : DuebitsColors.border),
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: isActive
                ? [BoxShadow(color: accent.withOpacity(0.06), blurRadius: 20)]
                : (_hovered
                    ? const [BoxShadow(color: Color(0x33000000), blurRadius: 28, offset: Offset(0, 8))]
                    : null),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row: icon + pct
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: DuebitsColors.bgElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Icon(widget.icon, size: 20, color: DuebitsColors.textSecondary),
                    ),
                  ),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                    child: Text('${widget.progress.pct}%'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Name
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  letterSpacing: -0.15,
                  color: DuebitsColors.textPrimary,
                ),
                child: Text(
                  widget.phase.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 4),
              // Sub
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: DuebitsColors.textMuted,
                ),
                child: Text(widget.phase.number),
              ),
              const SizedBox(height: 14),
              // Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  height: 3,
                  child: Stack(
                    children: [
                      Container(color: const Color(0x0FFFFFFF)),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        width: (widget.progress.pct / 100.0) * MediaQuery.of(context).size.width,
                        constraints: BoxConstraints(
                          maxWidth: double.infinity,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom accent bar for active
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: isActive
                    ? Column(
                        key: const ValueKey('active'),
                        children: [
                          const SizedBox(height: 8),
                          Container(
                            height: 3,
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(key: ValueKey('inactive')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
