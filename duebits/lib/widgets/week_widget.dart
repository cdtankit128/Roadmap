import 'package:flutter/material.dart';
import '../models/roadmap_models.dart' as models;
import '../theme/duebits_theme.dart';
import 'task_section_widget.dart';

class WeekWidget extends StatefulWidget {
  final models.Week week;
  final Set<String> completedTasks;
  final ValueChanged<String> onToggleTask;
  final Color phaseAccent;
  final Color phaseSoft;

  const WeekWidget({
    super.key,
    required this.week,
    required this.completedTasks,
    required this.onToggleTask,
    required this.phaseAccent,
    required this.phaseSoft,
  });

  @override
  State<WeekWidget> createState() => _WeekWidgetState();
}

class _WeekWidgetState extends State<WeekWidget> {
  late bool _open;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _open = widget.week.defaultOpen;
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.phaseAccent;
    final soft = widget.phaseSoft;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: DuebitsColors.bgCard,
          border: Border.all(
            color: _open
                ? accent.withOpacity(0.18)
                : (_hovered ? DuebitsColors.borderHover : DuebitsColors.border),
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: _open
              ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 20, offset: Offset(0, 4))]
              : null,
        ),
        child: Column(
          children: [
            // Toggle header
            GestureDetector(
              onTap: () => setState(() => _open = !_open),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Week icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          widget.week.icon,
                          style: const TextStyle(fontSize: 17),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Meta
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.week.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                              letterSpacing: -0.1,
                              color: DuebitsColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.week.desc,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.6,
                              color: DuebitsColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Right: badge + chevron
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: soft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.week.badge,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: accent,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Transform.rotate(
                          angle: _open ? 3.14159 : 0.0,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 24,
                            color: _open ? accent : DuebitsColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Collapsible body
            if (_open)
              Column(
                children: [
                  for (int i = 0; i < widget.week.sections.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: DuebitsColors.border,
                      ),
                    TaskSectionWidget(
                      section: widget.week.sections[i],
                      completedTasks: widget.completedTasks,
                      onToggleTask: widget.onToggleTask,
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}
