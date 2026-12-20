import 'package:flutter/material.dart';
import '../models/roadmap_models.dart';
import '../theme/duebits_theme.dart';

class TaskWidget extends StatefulWidget {
  final RoadmapTask task;
  final bool done;
  final VoidCallback onToggle;

  const TaskWidget({
    super.key,
    required this.task,
    required this.done,
    required this.onToggle,
  });

  @override
  State<TaskWidget> createState() => _TaskWidgetState();
}

class _TaskWidgetState extends State<TaskWidget> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final done = widget.done;
    final task = widget.task;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: done
              ? DuebitsColors.emeraldSoft
              : (_hovered ? const Color(0x06FFFFFF) : Colors.transparent),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Checkbox
            GestureDetector(
              onTap: widget.onToggle,
              behavior: HitTestBehavior.opaque,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: done ? DuebitsColors.greenPri : Colors.transparent,
                    border: Border.all(
                      color: done
                          ? DuebitsColors.greenPri
                          : (_hovered
                              ? const Color(0x40FFFFFF)
                              : const Color(0x29FFFFFF)),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: done
                        ? [BoxShadow(color: DuebitsColors.greenPriGlow, blurRadius: 12)]
                        : null,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: done
                        ? Center(
                            key: ValueKey('checked'),
                            child: Icon(
                              Icons.check_rounded,
                              size: 12,
                              color: DuebitsColors.bgVoid,
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey('unchecked')),
                  ),
                ),
              ),
            ),
              const SizedBox(width: 14),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                        color: done ? DuebitsColors.textMuted : DuebitsColors.textPrimary,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: DuebitsColors.greenPri,
                      ),
                      child: Text(task.title),
                    ),
                    const SizedBox(height: 3),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: done ? DuebitsColors.textDim : DuebitsColors.textSecondary,
                      ),
                      child: Text(task.desc),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Tag
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: DuebitsColors.tagBg(task.tagClass),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  task.tag,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: DuebitsColors.tagFg(task.tagClass),
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}


