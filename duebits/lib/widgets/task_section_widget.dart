import 'package:flutter/material.dart';
import '../models/roadmap_models.dart' as models;
import '../theme/duebits_theme.dart';
import 'task_widget.dart';

class TaskSectionWidget extends StatelessWidget {
  final models.TaskSection section;
  final Set<String> completedTasks;
  final ValueChanged<String> onToggleTask;

  const TaskSectionWidget({
    super.key,
    required this.section,
    required this.completedTasks,
    required this.onToggleTask,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section heading with line
          Row(
            children: [
              Text(
                section.heading.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                  color: DuebitsColors.textMuted,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Container(
                  height: 1,
                  color: DuebitsColors.border,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Tasks (optimized with ListView.builder)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: section.tasks.length,
            itemBuilder: (context, idx) {
              final task = section.tasks[idx];
              return TaskWidget(
                key: ValueKey(task.id),
                task: task,
                done: completedTasks.contains(task.id),
                onToggle: () => onToggleTask(task.id),
              );
            },
          ),
        ],
      ),
    );
  }
}
