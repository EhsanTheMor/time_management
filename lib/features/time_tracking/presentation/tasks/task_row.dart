import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';

enum _TaskAction { edit, remove }

class TaskRow extends StatelessWidget {
  final Task task;
  final bool running;
  final Duration duration;
  final VoidCallback onComplete, onEdit, onOpen, onRemove;

  const TaskRow({
    super.key,
    required this.task,
    required this.running,
    required this.duration,
    required this.onComplete,
    required this.onEdit,
    required this.onOpen,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final estimate = task.minutes > 0 ? ' / ${task.minutes} min' : '';
    final goals = task.goals;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: running ? AppColors.lavender : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: running ? AppColors.violet : AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 6, 16),
            child: Row(
              children: [
                Checkbox(
                  value: task.done,
                  shape: const CircleBorder(),
                  semanticLabel:
                      '${task.done ? 'Reopen' : 'Complete'} ${task.name}',
                  onChanged: (_) => onComplete(),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: task.done ? AppColors.muted : AppColors.ink,
                          decoration: task.done
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${running ? 'Running  ·  ' : ''}${formatDuration(duration)}$estimate',
                        style: TextStyle(
                          fontFeatures: AppTheme.numbers,
                          color: running ? AppColors.violet : AppColors.muted,
                          fontSize: 14,
                        ),
                      ),
                      if (goals.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            if (goals[GoalPeriod.daily] case final minutes?)
                              _goal('$minutes min/day'),
                            if (goals[GoalPeriod.weekly] case final minutes?)
                              _goal('$minutes min/week'),
                            if (goals[GoalPeriod.monthly] case final minutes?)
                              _goal('$minutes min/month'),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<_TaskAction>(
                  tooltip: 'Options for ${task.name}',
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.muted,
                  ),
                  onSelected: (action) =>
                      action == _TaskAction.edit ? onEdit() : onRemove(),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _TaskAction.edit,
                      child: Text('Edit task'),
                    ),
                    PopupMenuItem(
                      value: _TaskAction.remove,
                      child: Text('Remove task'),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'Open timer for ${task.name}',
                  onPressed: onOpen,
                  icon: Icon(
                    running ? Icons.timer_rounded : Icons.chevron_right_rounded,
                    color: AppColors.violet,
                    size: 25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _goal(String label) => Text(
    label,
    style: const TextStyle(
      fontSize: 13,
      color: AppColors.violet,
      fontWeight: FontWeight.w600,
    ),
  );
}
