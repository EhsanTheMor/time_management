import 'package:material_ui/material_ui.dart';
import 'package:time_manager/features/time_tracking/application/tracking_controller.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_reports.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/statistics_sheet.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/timer_panel.dart';

class FocusTimer extends StatefulWidget {
  const FocusTimer({super.key, required this.controller, required this.taskId});
  final TrackingController controller;
  final int taskId;

  @override
  State<FocusTimer> createState() => _FocusTimerState();
}

class _FocusTimerState extends State<FocusTimer> {
  Duration? _lastSession;

  void _toggle() {
    final controller = widget.controller;
    final stopping =
        controller.state.running &&
        controller.state.selectedId == widget.taskId;
    controller.toggleTimer(widget.taskId);
    final task = controller.state.items[widget.taskId];
    setState(
      () => _lastSession = stopping ? task.sessions.last.duration : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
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
            onPressed: () => StatisticsSheet.show(context, controller),
            tooltip: 'Statistics',
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 570),
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  final state = controller.state;
                  final task = state.items[widget.taskId];
                  final active = state.running && task.id == state.selectedId;
                  final notes = <String>[
                    if (task.done) 'Starting will reopen this task.',
                    if (state.running && !active)
                      'Starting will stop and save “${state.current.name}”.',
                    if (controller.storage != StorageStatus.ready)
                      'Local storage unavailable. Changes may not be saved.',
                  ];
                  return ValueListenableBuilder(
                    valueListenable: controller.now,
                    builder: (context, now, _) => TimerPanel(
                      name: task.name,
                      minutes: task.minutes,
                      elapsed: active
                          ? state.activeTime(now)
                          : _lastSession ?? Duration.zero,
                      running: active,
                      stopped: _lastSession != null,
                      tracked: state.taskTime(task, now),
                      notice: notes.join(' '),
                      onToggle: _toggle,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
