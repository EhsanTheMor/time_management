import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';

class TaskDialog extends StatefulWidget {
  final Task? task;

  const TaskDialog({super.key, this.task});

  static Future<TaskDetails?> show(BuildContext context, {Task? task}) =>
      showDialog<TaskDetails>(
        context: context,
        builder: (_) => TaskDialog(task: task),
      );

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _form = GlobalKey<FormState>();
  final _goals = <GoalPeriod, int>{};
  late String name = widget.task?.name ?? '';
  late int minutes = widget.task?.minutes ?? 0;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    Navigator.pop(
      context,
      TaskDetails(
        name: name,
        minutes: minutes,
        goals: Map.unmodifiable(_goals),
      ),
    );
  }

  Widget _minutesField(
    String label,
    int? initial,
    ValueChanged<int?> save, {
    bool last = false,
  }) => TextFormField(
    initialValue: initial == null || initial == 0 ? '' : '$initial',
    keyboardType: TextInputType.number,
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    decoration: InputDecoration(labelText: label, suffixText: 'min'),
    validator: (value) {
      if (value == null || value.trim().isEmpty) return null;
      final n = int.tryParse(value.trim(), radix: 10);
      return n == null || n < 1 || n > Task.maxMinutes
          ? 'Enter 1 to ${Task.maxMinutes} minutes'
          : null;
    },
    onSaved: (value) => save(int.tryParse(value!.trim(), radix: 10)),
    onFieldSubmitted: last ? (_) => _submit() : null,
  );

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      scrollable: true,
      title: Text(editing ? 'Edit task' : 'New task', style: AppTheme.heading),
      content: SizedBox(
        width: 340,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              TextFormField(
                autofocus: true,
                initialValue: name,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Task name',
                  counterText: '',
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a task name' : null,
                onSaved: (v) => name = v!.trim(),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 18),
              _minutesField(
                'Total estimate (optional)',
                minutes,
                (value) => minutes = value ?? 0,
              ),
              const SizedBox(height: 22),
              const Text(
                'Time goals (optional)',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              for (final period in GoalPeriod.values) ...[
                const SizedBox(height: 16),
                _minutesField(
                  switch (period) {
                    GoalPeriod.daily => 'Daily goal',
                    GoalPeriod.weekly => 'Weekly goal',
                    GoalPeriod.monthly => 'Monthly goal',
                  },
                  widget.task?.goals[period],
                  (value) {
                    if (value != null) _goals[period] = value;
                  },
                  last: period == GoalPeriod.monthly,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(editing ? 'Save changes' : 'Create task'),
        ),
      ],
    );
  }
}
