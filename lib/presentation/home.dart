import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/tasks.dart';
import '../application/providers.dart';
import 'editor.dart';
import 'priority_style.dart';
import 'task_calendar.dart';
import 'task_card.dart';

class Home extends ConsumerStatefulWidget {
  const Home({super.key, required this.uid});
  final String uid;
  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> {
  Status status = Status.all;
  Priority? priority;
  final searchFocus = FocusNode();
  final search = TextEditingController();
  DateTime? day;

  @override
  void dispose() {
    searchFocus.dispose();
    search.dispose();
    super.dispose();
  }

  List<Task> filtered(Iterable<Task> items) => selectTasks(
    items,
    priority: priority,
    status: status,
    search: search.text,
    day: day,
  );

  void clearFilters() {
    searchFocus.unfocus();
    search.clear();
    setState(() {
      day = null;
      priority = null;
      status = Status.all;
    });
  }

  Future<void> selectDay() async {
    searchFocus.unfocus();
    final selected = await showDatePicker(
      context: context,
      initialDate: day ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      helpText: 'Show tasks due on',
    );
    if (mounted && selected != null) setState(() => day = selected);
  }

  TaskRepository get store => ref.read(repository(widget.uid));

  bool signingOut = false;

  Future<void> logout() async {
    final confirmed = await confirmAction(
      title: 'Log out?',
      message: 'You’ll need to log in again to access your tasks.',
      action: 'Log out',
    );
    if (!mounted || !confirmed) return;

    setState(() => signingOut = true);
    try {
      await ref.read(accounts).logout();
    } catch (error) {
      if (!mounted) return;
      final message = error is AccountError
          ? error.message
          : 'Could not log out. Please try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => signingOut = false);
    }
  }

  // Firestore emits local changes immediately, even while awaiting the server.
  Future<void> write(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Change failed. Please try again.')),
        );
      }
    }
  }

  Future<void> edit([Task? task]) async {
    searchFocus.unfocus();
    final result = await showModalBottomSheet<Task>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => Editor(task: task, initialDate: day),
    );
    if (!mounted || result == null) return;
    // Keep matching filters, but don't hide a newly created task.
    if (task == null && filtered([result]).isEmpty) clearFilters();
    unawaited(write(() => store.save(result)));
  }

  Future<bool> confirmAction({
    required String title,
    required String message,
    required String action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> remove(Task task) async {
    final confirmed = await confirmAction(
      title: 'Delete task?',
      message: task.title,
      action: 'Delete',
    );
    if (mounted && confirmed) {
      unawaited(write(() => store.delete(task.id)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    final locale = MaterialLocalizations.of(context);
    final feed = ref.watch(tasks(widget.uid));
    final primary = Theme.of(context).colorScheme.primary;
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        height: 64,
        color: Colors.white,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Show all tasks',
              onPressed: clearFilters,
              icon: Icon(
                Icons.format_list_bulleted_rounded,
                color: day == null ? primary : Colors.black45,
              ),
            ),
            IconButton(
              tooltip: 'Choose a date',
              onPressed: selectDay,
              icon: Icon(
                Icons.calendar_today_outlined,
                color: day != null ? primary : Colors.black45,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => edit(),
        foregroundColor: Colors.white,
        backgroundColor: Theme.of(context).colorScheme.primary,
        icon: const Icon(Icons.add),
        label: const Text('New task'),
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xff574bd4), Color(0xff8178ef)],
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(30),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 720),
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            locale.formatMediumDate(today),
                            style: const TextStyle(color: Colors.white),
                          ),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'My tasks',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 30,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Log out',
                                onPressed: signingOut ? null : logout,
                                icon: const Icon(
                                  Icons.logout,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: search,
                            focusNode: searchFocus,
                            onTapOutside: (_) => searchFocus.unfocus(),
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              fillColor: Colors.white,
                              hintText: 'Search tasks',
                              prefixIcon: Icon(Icons.search),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Center(
                child: Container(
                  width: 720,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (day != null)
                        InputChip(
                          label: Text(taskDate(locale, day!, today)),
                          onDeleted: () => setState(() => day = null),
                        ),
                      for (final s in Status.values)
                        ChoiceChip(
                          label: Text(switch (s) {
                            Status.all => 'All',
                            Status.incomplete => 'Incomplete',
                            Status.completed => 'Completed',
                          }),
                          showCheckmark: false,
                          selected: s == status,
                          onSelected: (_) => setState(() => status = s),
                        ),
                      PopupMenuButton<int>(
                        tooltip: 'Filter priority',
                        onSelected: (i) => setState(
                          () => priority = i < 0 ? null : Priority.values[i],
                        ),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: -1,
                            child: Text('All priorities'),
                          ),
                          for (final p in Priority.values)
                            PopupMenuItem(value: p.index, child: Text(p.label)),
                        ],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.tune, size: 20),
                              const SizedBox(width: 6),
                              Text(priority?.label ?? 'Priority'),
                              const Icon(Icons.expand_more),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ...feed.when<List<Widget>>(
              loading: () => [
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (_, _) => [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(tasks(widget.uid)),
                      child: const Text('Couldn’t load tasks. Retry'),
                    ),
                  ),
                ),
              ],
              data: (all) {
                final visible = filtered(all);
                if (visible.isEmpty) {
                  return [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.task_alt_rounded,
                              size: 64,
                              color: Color(0xff8880ee),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              all.isEmpty
                                  ? 'Add your first task'
                                  : 'No matching tasks',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (all.isNotEmpty)
                              TextButton(
                                onPressed: clearFilters,
                                child: const Text('Clear filters'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ];
                }
                return [
                  SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, i) {
                      final task = visible[i];
                      final group = taskGroup(locale, task.due, today);
                      final first =
                          i == 0 ||
                          taskGroup(locale, visible[i - 1].due, today) != group;
                      return Center(
                        child: Container(
                          width: 720,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (first)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    4,
                                    20,
                                    0,
                                    10,
                                  ),
                                  child: Text(
                                    group,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              TaskCard(
                                today: today,
                                task: task,
                                onEdit: () => edit(task),
                                onDelete: () => remove(task),
                                onToggle: () => write(
                                  () => store.setDone(task.id, !task.done),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }
}
