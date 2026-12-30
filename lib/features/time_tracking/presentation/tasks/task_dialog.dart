import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';

class TaskDialog extends StatefulWidget {
  const TaskDialog({super.key, this.task});

  static Future<TaskDetails?> show(BuildContext context, {Task? task}) =>
      showDialog<TaskDetails>(
        context: context,
        builder: (_) => TaskDialog(task: task),
      );
  final Task? task;
  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  final _form = GlobalKey<FormState>();
  late String name = widget.task?.name ?? '';
  late int minutes = widget.task?.minutes ?? 0;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    Navigator.pop(context, (name: name, minutes: minutes));
  }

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
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              TextFormField(
                initialValue: minutes == 0 ? '' : '$minutes',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Estimate (optional)',
                  suffixText: 'min',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final n = int.tryParse(v.trim());
                  return n == null || n < 1 || n > Task.maxMinutes
                      ? 'Enter 1 to ${Task.maxMinutes} minutes'
                      : null;
                },
                onSaved: (v) => minutes = int.tryParse(v!.trim()) ?? 0,
                onFieldSubmitted: (_) => _submit(),
              ),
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
