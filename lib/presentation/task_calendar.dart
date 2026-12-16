import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// Recalculate local midnight after a time-zone change or a suspended session.
final todayProvider = Provider.autoDispose<DateTime>((ref) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(tomorrow.difference(now), ref.invalidateSelf);
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  ref.onDispose(lifecycle.dispose);
  return DateUtils.dateOnly(now);
});

String taskDate(MaterialLocalizations locale, DateTime due, DateTime today) =>
    due.year == today.year
    ? locale.formatMediumDate(due)
    : locale.formatShortDate(due);

String taskGroup(MaterialLocalizations locale, DateTime due, DateTime today) {
  if (due.isBefore(today)) return 'Past due dates';
  if (due == today) return 'Today';
  if (due == DateUtils.addDaysToDate(today, 1)) return 'Tomorrow';
  final nextMonday = DateUtils.addDaysToDate(today, 8 - today.weekday);
  if (due.isBefore(nextMonday)) return 'This week';
  return taskDate(locale, due, today);
}
