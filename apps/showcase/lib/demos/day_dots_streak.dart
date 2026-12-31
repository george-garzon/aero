import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A streak in weeks and the days of this one. Tap "Log today's reading" to complete
/// today's dot.
class DayDotsStreakDemo extends StatefulWidget {
  const DayDotsStreakDemo({super.key});

  @override
  State<DayDotsStreakDemo> createState() => _DayDotsStreakDemoState();
}

class _DayDotsStreakDemoState extends State<DayDotsStreakDemo> {
  static const today = 4;
  final week = [false, true, true, true, false, false, false];

  @override
  Widget build(BuildContext context) {
    final read = week[today];
    final count = week.where((done) => done).length;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3 items-stretch',
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Expanded(
                  child: _Tile(
                    icon: Icons.local_fire_department_outlined,
                    color: AeroColor.destructive,
                    title: 'Streak',
                    value: '7',
                    unit: 'weeks',
                    size: 60,
                  ),
                ),
                Expanded(
                  child: _Tile(
                    icon: Icons.calendar_today_outlined,
                    color: AeroColor.accent,
                    title: 'This week',
                    value: '$count',
                    unit: 'chapters',
                    size: 44,
                    footer: AeroDayDots(done: week, today: today),
                  ),
                ),
              ],
            ),
          ),
          AeroButton(
            read ? 'Undo' : "Log today's reading",
            variant: AeroButtonVariant.secondary,
            onPressed: () => setState(() => week[today] = !read),
          ),
        ],
      ),
    );
  }
}

/// A card with a tinted icon, one big number and an optional footer.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.unit,
    required this.size,
    this.footer,
  });

  final IconData icon;
  final AeroColor color;
  final String title;
  final String value;
  final String unit;
  final double size;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    return AeroCard(
      className: 'p-3.5',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            spacing: 10,
            children: [
              AeroBox(
                className: 'w-7 h-7 rounded-sm items-center justify-center',
                style: AeroStyle(background: color.withOpacity(0.18)),
                child: Icon(icon, size: 18, color: color.resolve(theme.colors)),
              ),
              Expanded(child: AeroText(title, className: 'text-sm font-semibold text-muted', maxLines: 1)),
            ],
          ),
          const SizedBox(height: 20),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 5,
              children: [
                Text(
                  value,
                  style: theme.typography.textStyle(color: theme.colors.foreground).copyWith(
                        fontSize: size,
                        height: 1,
                        letterSpacing: size * -0.04,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                AeroText(unit, className: 'text-sm font-semibold text-muted'),
              ],
            ),
          ),
          if (footer != null) ...[const SizedBox(height: 12), footer!],
        ],
      ),
    );
  }
}
