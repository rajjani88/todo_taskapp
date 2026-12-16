import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/tasks.dart';
import 'priority_style.dart';
import 'task_calendar.dart';

class Editor extends StatefulWidget {
  const Editor({super.key, this.task, this.initialDate});
  final DateTime? initialDate;
  final Task? task;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late final title = TextEditingController(text: widget.task?.title);
  late final notes = TextEditingController(text: widget.task?.description);
  late DateTime date =
      widget.task?.due ??
      widget.initialDate ??
      DateUtils.dateOnly(DateTime.now());
  late Priority priority = widget.task?.priority ?? Priority.medium;
  final titleFocus = FocusNode();
  bool invalid = false;

  @override
  void dispose() {
    titleFocus.dispose();
    title.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    FocusScope.of(context).unfocus();
    final next = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
    );
    if (mounted && next != null) setState(() => date = next);
  }

  void save() {
    if (title.text.trim().isEmpty) {
      titleFocus.requestFocus();
      setState(() => invalid = true);
      return;
    }
    Navigator.pop(
      context,
      Task(
        id: widget.task?.id ?? '',
        title: title.text.trim(),
        description: notes.text.trim(),
        due: date,
        priority: priority,
        done: widget.task?.done ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.task != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SheetHeader(editing: editing),
                    const SizedBox(height: 16),
                    TextField(
                      controller: title,
                      focusNode: titleFocus,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 120,
                      minLines: 1,
                      maxLines: 4,
                      onChanged: (value) {
                        if (invalid && value.trim().isNotEmpty) {
                          setState(() => invalid = false);
                        }
                      },
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 17,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Task title',
                        errorText: invalid ? 'Enter a task title' : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notes,
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 2000,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'Description (optional)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DueDate(date: date, onTap: pick),
                    const Divider(height: 24, color: Color(0xffececf3)),
                    Text(
                      'Priority',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    _PriorityPicker(
                      selected: priority,
                      onChanged: (value) => setState(() => priority = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: save,
              icon: Icon(editing ? Icons.check_rounded : Icons.add_rounded),
              label: Text(editing ? 'Save changes' : 'Add task'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 52),
                textStyle: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.editing});
  final bool editing;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        Container(
          width: 38,
          height: 4,
          margin: const EdgeInsets.only(top: 12, bottom: 10),
          decoration: BoxDecoration(
            color: const Color(0xffdcdce6),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                editing ? Icons.edit_outlined : Icons.add_task_rounded,
                color: primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                editing ? 'Edit task' : 'New task',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: Color(0xff68687c)),
            ),
          ],
        ),
      ],
    );
  }
}

class _DueDate extends ConsumerWidget {
  const _DueDate({required this.date, required this.onTap});
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final label = DateUtils.isSameDay(date, today)
        ? 'Today'
        : DateUtils.isSameDay(date, DateUtils.addDaysToDate(today, 1))
        ? 'Tomorrow'
        : MaterialLocalizations.of(context).formatShortDate(date);
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, size: 20, color: primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Due date',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.end,
                style: TextStyle(color: primary, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: primary),
          ],
        ),
      ),
    );
  }
}

class _PriorityPicker extends StatelessWidget {
  const _PriorityPicker({required this.selected, required this.onChanged});
  final Priority selected;
  final ValueChanged<Priority> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < MediaQuery.textScalerOf(context).scale(300);
      final width = stacked
          ? constraints.maxWidth
          : (constraints.maxWidth - 16) / 3;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final value in Priority.values)
            SizedBox(
              width: width,
              child: Semantics(
                selected: selected == value,
                child: OutlinedButton.icon(
                  onPressed: () => onChanged(value),
                  icon: Icon(
                    selected == value
                        ? Icons.check_circle_rounded
                        : Icons.flag_outlined,
                    size: 17,
                    color: value.foreground,
                  ),
                  label: Text(value.label),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    backgroundColor: selected == value
                        ? value.background
                        : Colors.white,
                    foregroundColor: selected == value
                        ? value.foreground
                        : const Color(0xff434357),
                    side: BorderSide(
                      color: selected == value
                          ? value.foreground
                          : const Color(0xffe2e2ed),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
