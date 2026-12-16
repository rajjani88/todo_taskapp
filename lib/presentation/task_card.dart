import 'package:material_ui/material_ui.dart';

import '../domain/tasks.dart';
import 'priority_style.dart';
import 'task_calendar.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.today,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  final Task task;
  final DateTime today;
  final VoidCallback onEdit, onToggle;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final overdue = !task.done && task.due.isBefore(today);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey(task.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: theme.colorScheme.error,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        confirmDismiss: (_) async {
          // The Firestore stream owns removal, including rollback on failure.
          await onDelete();
          return false;
        },
        child: Material(
          color: task.done ? const Color(0xfffafafe) : Colors.white,
          elevation: 1,
          shadowColor: const Color(0x20524d82),
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: task.done ? 'Mark incomplete' : 'Mark complete',
                    onPressed: onToggle,
                    color: theme.colorScheme.primary,
                    icon: Icon(
                      task.done ? Icons.check_circle : Icons.circle_outlined,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: task.done
                                ? Colors.black45
                                : const Color(0xff292c4b),
                            decoration: task.done
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (task.description.isNotEmpty)
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        const SizedBox(height: 3),
                        Text(
                          taskDate(
                            MaterialLocalizations.of(context),
                            task.due,
                            today,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: overdue
                                ? theme.colorScheme.error
                                : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _PriorityBadge(task.priority),
                  IconButton(
                    tooltip: 'Delete task',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.black45,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge(this.priority);
  final Priority priority;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: priority.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          priority.label,
          style: TextStyle(
            color: priority.foreground,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
