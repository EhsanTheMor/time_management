import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/presentation/tasks/checklist_painter.dart';
import 'package:time_manager/features/time_tracking/presentation/tasks/general_focus_tile.dart';
import 'package:time_manager/features/time_tracking/presentation/tasks/task_dialog.dart';
import 'package:time_manager/features/time_tracking/presentation/tasks/task_row.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/focus_timer.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/task_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

class TaskBoard extends StatelessWidget {
  final TrackingViewModel viewModel;

  const TaskBoard({super.key, required this.viewModel});

  Future<void> _edit(BuildContext context, [Task? task]) async {
    final details = await TaskDialog.show(context, task: task);
    if (details == null || !context.mounted) return;
    if (task == null) {
      viewModel.execute(AddTask(details));
    } else {
      viewModel.execute(EditTask(task.id, details));
    }
  }

  void _remove(BuildContext context, Task task) {
    viewModel.execute(DeleteTask(task.id));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Task removed. Records stay in Statistics.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => viewModel.execute(RestoreTask(task.id)),
          ),
        ),
      );
  }

  Widget _row(BuildContext context, Task task) {
    final running = viewModel.timer.isRunning(task.id);

    void openTimer() {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FocusTimer(viewModel: viewModel, taskId: task.id),
        ),
      );
    }

    Widget row(DateTime now) {
      final duration = viewModel.reports.taskTime(task.id, now);
      if (task.id == 0) {
        return GeneralFocusTile(
          name: task.name,
          duration: duration,
          running: running,
          onOpen: openTimer,
        );
      }
      return TaskRow(
        key: ValueKey(task.id),
        task: task,
        running: running,
        duration: duration,
        onComplete: () => viewModel.execute(ToggleCompletion(task.id)),
        onEdit: () => _edit(context, task),
        onOpen: openTimer,
        onRemove: () => _remove(context, task),
      );
    }

    if (!running) return row(viewModel.now.value);
    return ValueListenableBuilder(
      valueListenable: viewModel.now,
      builder: (context, now, _) => row(now),
    );
  }

  @override
  Widget build(BuildContext context) {
    final open = viewModel.query(const ListTasks(done: false));
    final done = viewModel.query(const ListTasks(done: true));
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 550;
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                narrow ? 16 : 28,
                narrow ? 24 : 38,
                narrow ? 16 : 28,
                112,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My tasks',
                                style: TextStyle(
                                  fontSize: narrow ? 28 : 35,
                                  letterSpacing: -1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ValueListenableBuilder(
                                valueListenable: viewModel.now,
                                builder: (context, now, _) {
                                  final dates = MaterialLocalizations.of(
                                    context,
                                  );
                                  return Text(
                                    narrow
                                        ? dates.formatMediumDate(now)
                                        : dates.formatFullDate(now),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: AppColors.muted,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () => _edit(context),
                          icon: const Icon(Icons.add_rounded, size: 21),
                          label: const Text('Add task'),
                        ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: narrow ? 20 : 26,
                        bottom: 6,
                      ),
                      child: _row(context, viewModel.query(const GetTask(0))),
                    ),
                  ),
                  if (open.isEmpty && done.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: narrow ? 36 : 46),
                        child: const Column(
                          children: [
                            CustomPaint(
                              size: Size(184, 132),
                              painter: ChecklistPainter(),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Plan your day',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Add a task, then tap it to open its timer.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  SliverList.builder(
                    itemCount: open.length,
                    itemBuilder: (context, index) => _row(context, open[index]),
                  ),
                  if (done.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(4, 26, 0, 2),
                        child: Text(
                          'Completed (${done.length})',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    SliverList.builder(
                      itemCount: done.length,
                      itemBuilder: (context, index) =>
                          _row(context, done[index]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
