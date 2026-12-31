import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Three months of a reading habit. Tap a square, or drag across them, to see
/// the day.
class ActivityGridHabitDemo extends StatefulWidget {
  const ActivityGridHabitDemo({super.key});

  @override
  State<ActivityGridHabitDemo> createState() => _ActivityGridHabitDemoState();
}

class _ActivityGridHabitDemoState extends State<ActivityGridHabitDemo> {
  static final start = DateTime(2026, 9, 9);
  static final end = DateTime(2026, 12, 9);
  static final today = DateTime(2026, 10, 20);

  // Pages read each day, from the start.
  static const pages = [
    20, 30, 18, 22, 20, 24, 19, 8, 21, 30, 32, 20, 18, 22, //
    20, 24, 30, 21, 35, 19, 20, 0, 22, 20, 24, 18, 9, 20,
    21, 31, 20, 24, 18, 20, 22, 30, 20, 0, 19, 22, 24, 10,
  ];
  static const goal = 30;

  DateTime selected = today;

  int pagesOn(DateTime day) {
    // UTC days are always 24 hours long, so clock changes don't shift the count.
    final i = DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays;
    return i >= 0 && i < pages.length ? pages[i] : 0;
  }

  String describe(DateTime day) {
    if (day.isAfter(today)) return 'Still to come';
    final n = pagesOn(day);
    return n == 0 ? 'No reading' : '$n pages';
  }

  @override
  Widget build(BuildContext context) {
    const months = ['Sep', 'Oct', 'Nov', 'Dec'];
    final date = '${months[selected.month - 9]} ${selected.day}';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'items-stretch',
        children: [
          const AeroSectionHeader(title: 'Reading', detail: 'Sep 9 to Dec 9'),
          AeroCard(
            child: AeroActivityGrid(
              start: start,
              end: end,
              today: today,
              value: (day) => pagesOn(day) / goal,
              selected: selected,
              onDaySelected: (day) => setState(() => selected = day),
              dayLabel: (day, _) => '${months[day.month - 9]} ${day.day}, ${describe(day)}',
              semanticLabel: 'Reading',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AeroText('$date · ${describe(selected)}', className: 'text-sm text-muted'),
          ),
        ],
      ),
    );
  }
}
