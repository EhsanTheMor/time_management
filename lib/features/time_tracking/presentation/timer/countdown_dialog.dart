import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';

class CountdownDialog extends StatefulWidget {
  final int? previousMinutes;
  final bool startAfterSave;
  final bool supportsAlerts;

  const CountdownDialog({
    super.key,
    required this.startAfterSave,
    required this.supportsAlerts,
    this.previousMinutes,
  });

  @override
  State<CountdownDialog> createState() => _CountdownDialogState();
}

class _CountdownDialogState extends State<CountdownDialog> {
  final _form = GlobalKey<FormState>();
  late int _minutes;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    Navigator.pop(context, _minutes);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.all(16),
    scrollable: true,
    title: const Text('Timer settings', style: AppTheme.heading),
    content: SizedBox(
      width: 320,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            TextFormField(
              autofocus: true,
              initialValue: widget.previousMinutes?.toString() ?? '',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Minutes',
                hintText: '40',
                suffixText: 'min',
              ),
              validator: (value) {
                final n = int.tryParse(value?.trim() ?? '', radix: 10);
                if (n == null || n < 1 || n > Task.maxMinutes) {
                  return 'Enter 1 to ${Task.maxMinutes} minutes';
                }
                return null;
              },
              onSaved: (value) =>
                  _minutes = int.parse(value!.trim(), radix: 10),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 14),
            Text(
              widget.supportsAlerts
                  ? 'Allow notifications to get an alert when the screen is locked. On Android, allow alarms and reminders for on-time alerts.'
                  : 'The session ends automatically. Alerts are available on Android and iOS.',
              style: const TextStyle(color: AppColors.muted),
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
        child: Text(widget.startAfterSave ? 'Save & start' : 'Save'),
      ),
    ],
  );
}
