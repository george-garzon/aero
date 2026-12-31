import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A number on its way to a goal, two heavy numerals and a row of small
/// figures. Tap "Read 10 pages" to see the number and the bar move together.
class StatGoalDemo extends StatefulWidget {
  const StatGoalDemo({super.key});

  @override
  State<StatGoalDemo> createState() => _StatGoalDemoState();
}

class _StatGoalDemoState extends State<StatGoalDemo> {
  int pages = 32;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3 items-stretch',
        children: [
          AeroStat(
            label: 'Today',
            value: pages,
            unit: 'pages',
            goal: 50,
            goalDetail: pages < 40 ? '${40 - pages} behind usual' : 'Ahead of usual',
            numberSize: AeroStatNumberSize.lg,
            icon: const Icon(Icons.menu_book_rounded),
            iconColor: AeroColor.success,
            className: 'p-5',
          ),
          const Row(
            children: [
              Expanded(
                child: AeroStat(
                  label: 'Streak',
                  value: 7,
                  unit: 'weeks',
                  numberSize: AeroStatNumberSize.xl,
                  icon: Icon(Icons.local_fire_department_rounded),
                  iconColor: AeroColor.destructive,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: AeroStat(
                  label: 'This year',
                  value: 12,
                  unit: 'books',
                  numberSize: AeroStatNumberSize.xl,
                  icon: Icon(Icons.calendar_today_rounded),
                ),
              ),
            ],
          ),
          const AeroCard(
            child: AeroStatRow(
              items: [
                AeroStatRowItem(value: '18', label: 'days on track'),
                AeroStatRowItem(value: '4', label: 'in a row'),
                AeroStatRowItem(value: '+6 pages', label: 'daily average', color: AeroColor.success),
              ],
            ),
          ),
          AeroButton(
            pages < 50 ? 'Read 10 pages' : 'Start over',
            variant: AeroButtonVariant.secondary,
            onPressed: () => setState(() => pages = pages < 50 ? pages + 10 : 32),
          ),
        ],
      ),
    );
  }
}
