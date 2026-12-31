import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A reading journal. Tap a day to see its entry, or swipe the strip to look
/// at earlier weeks. Days after today can't be picked.
class WeekStripJournalDemo extends StatefulWidget {
  const WeekStripJournalDemo({super.key});

  @override
  State<WeekStripJournalDemo> createState() => _WeekStripJournalDemoState();
}

class _WeekStripJournalDemoState extends State<WeekStripJournalDemo> {
  static final today = DateTime(2026, 12, 15);
  static const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  final pages = {
    DateTime(2026, 12, 7): 18,
    DateTime(2026, 12, 9): 42,
    DateTime(2026, 12, 10): 25,
    DateTime(2026, 12, 13): 31,
    DateTime(2026, 12, 14): 12,
    DateTime(2026, 12, 15): 24,
  };

  DateTime day = today;

  @override
  Widget build(BuildContext context) {
    final read = pages[day];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        className: 'p-4',
        child: AeroBox(
          className: 'gap-4 items-stretch',
          children: [
            AeroBox(
              className: 'row items-center gap-3',
              children: [
                AeroText(day == today ? 'Today' : 'Reading', className: 'flex-1 truncate font-semibold'),
                AeroText('${day.day} ${months[day.month - 1]} ${day.year}', className: 'text-sm text-muted'),
              ],
            ),
            AeroWeekStrip(
              semanticLabel: 'Journal day',
              value: day,
              today: today,
              lastDate: today,
              hasEntry: pages.containsKey,
              onChanged: (d) => setState(() => day = d),
            ),
            AeroText(
              read == null ? 'Nothing logged this day.' : 'You read $read pages.',
              className: 'text-sm text-muted',
            ),
          ],
        ),
      ),
    );
  }
}
