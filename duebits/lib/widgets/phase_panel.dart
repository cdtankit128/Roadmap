import 'package:flutter/material.dart';
import '../models/roadmap_models.dart' as models;
import '../theme/duebits_theme.dart';
import 'week_widget.dart';

class PhasePanel extends StatelessWidget {
  final models.Phase phase;
  final int index;
  final Set<String> completedTasks;
  final ValueChanged<String> onToggleTask;

  const PhasePanel({
    super.key,
    required this.phase,
    required this.index,
    required this.completedTasks,
    required this.onToggleTask,
  });

  @override
  Widget build(BuildContext context) {
    final accent = DuebitsColors.phaseAccents[index];
    final soft = DuebitsColors.phaseSoft[index];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Phase header
        Container(
          margin: const EdgeInsets.only(bottom: 28),
          padding: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: DuebitsColors.border, width: 1),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                phase.headline,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  color: DuebitsColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                phase.byline,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: DuebitsColors.textMuted,
                ),
              ),
            ],
          ),
        ),

        // Weeks
        for (final week in phase.weeks)
          WeekWidget(
            key: ValueKey(week.id),
            week: week,
            completedTasks: completedTasks,
            onToggleTask: onToggleTask,
            phaseAccent: accent,
            phaseSoft: soft,
          ),
      ],
    );
  }
}
