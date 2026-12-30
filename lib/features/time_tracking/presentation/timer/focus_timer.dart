import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/statistics_sheet.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/countdown_dialog.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/goal_progress_panel.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/timer_panel.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/timer_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

class FocusTimer extends StatefulWidget {
  final TrackingViewModel viewModel;
  final int taskId;

  const FocusTimer({super.key, required this.viewModel, required this.taskId});

  @override
  State<FocusTimer> createState() => _FocusTimerState();
}

class _FocusTimerState extends State<FocusTimer> {
  Duration? _lastSession;
  bool _starting = false;

  Future<void> _countdown({required bool start}) async {
    if (_starting) return;
    final viewModel = widget.viewModel;
    final id = widget.taskId;
    final preset = viewModel.query(GetTask(id)).timerMinutes;
    final minutes = start && preset != null
        ? preset
        : await showDialog<int>(
            context: context,
            builder: (_) => CountdownDialog(
              previousMinutes: preset,
              startAfterSave: start,
              supportsAlerts: viewModel.supportsAlerts,
            ),
          );
    if (!mounted || minutes == null) return;
    if (!start) {
      viewModel.execute(SetTimerMinutes(id, minutes));
      return;
    }

    setState(() => _starting = true);
    await viewModel.requestTimerAccess();
    if (!mounted) return;
    setState(() => _starting = false);
    if (ModalRoute.of(context)?.isCurrent != true) return;
    viewModel.execute(StartCountdown(id, minutes));
    setState(() => _lastSession = null);
  }

  void _toggle() {
    final viewModel = widget.viewModel;
    final stopping = viewModel.timer.isRunning(widget.taskId);
    viewModel.execute(ToggleTimer(widget.taskId));
    setState(() {
      _lastSession = stopping
          ? viewModel.query(LastSessionDuration(widget.taskId))
          : null;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.viewModel,
    builder: (context, _) => _page(context),
  );

  Widget _page(BuildContext context) {
    final viewModel = widget.viewModel;
    final timer = viewModel.timer;
    final task = viewModel.query(GetTask(widget.taskId));
    final active = timer.isRunning(task.id);
    final countingDown = active && timer.countdownEnd != null;
    final finishedSession = viewModel.finishedTaskId == task.id
        ? viewModel.query(LastSessionDuration(task.id))
        : null;
    final warning = switch (viewModel.alert) {
      CountdownAlert.disabled => 'Notifications are off. Enable them in device settings for timer alerts.',
      CountdownAlert.delayed => 'The alert may be late. Allow alarms and reminders in device settings for on-time alerts.',
      CountdownAlert.failed => 'Could not schedule a notification. The timer will still finish on time.',
      _ => null,
    };
    final notes = <String>[
      if (finishedSession != null)
        '${finishedSession.inMinutes} min timer finished.',
      if (countingDown && warning != null) warning,
      if (task.done) 'Starting will reopen this task.',
      if (timer.running && !active)
        'Starting will stop and save “${timer.current.name}”.',
      if (viewModel.storage != StorageStatus.ready)
        'Local storage unavailable. Changes may not be saved.',
    ];
    return Scaffold(
      floatingActionButton: active
          ? null
          : FloatingActionButton(
              heroTag: 'timer-settings',
              tooltip: 'Timer settings',
              backgroundColor: AppColors.violet,
              foregroundColor: Colors.white,
              onPressed: _starting ? null : () => _countdown(start: false),
              child: const Icon(Icons.settings_rounded),
            ),
      appBar: AppBar(
        title: const Text(
          'Tasks',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        centerTitle: false,
        titleSpacing: 0,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            onPressed: () => StatisticsSheet.show(context, viewModel),
            tooltip: 'Statistics',
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: active ? 0 : 80),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 570),
                child: ValueListenableBuilder(
                  valueListenable: viewModel.now,
                  builder: (context, now, _) => Column(
                    children: [
                      TimerPanel(
                        name: task.name,
                        minutes: task.minutes,
                        timerMinutes: task.timerMinutes,
                        countdown: countingDown,
                        finished: finishedSession != null,
                        elapsed: countingDown
                            ? timer.remaining(now)
                            : active
                            ? timer.activeTime(now)
                            : _lastSession ?? Duration.zero,
                        running: active,
                        stopped: _lastSession != null,
                        tracked: viewModel.reports.taskTime(task.id, now),
                        notice: notes.join(' '),
                        onToggle: _starting ? null : _toggle,
                        onStartTimer: _starting
                            ? null
                            : () => _countdown(start: true),
                      ),
                      if (task.goals.isNotEmpty)
                        GoalProgressPanel(
                          goals: viewModel.reports.goalProgress(task.id, now),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
