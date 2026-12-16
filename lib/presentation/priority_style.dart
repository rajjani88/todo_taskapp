import 'package:material_ui/material_ui.dart';

import '../domain/tasks.dart';

extension PriorityStyle on Priority {
  String get label => switch (this) {
    Priority.low => 'Low',
    Priority.medium => 'Medium',
    Priority.high => 'High',
  };

  Color get foreground => switch (this) {
    Priority.low => const Color(0xff076851),
    Priority.medium => const Color(0xff874a00),
    Priority.high => const Color(0xffaa2644),
  };

  Color get background => switch (this) {
    Priority.low => const Color(0xffdaf6eb),
    Priority.medium => const Color(0xffffedcd),
    Priority.high => const Color(0xffffe2e8),
  };
}
