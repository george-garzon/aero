import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A flight's status. "Next step" moves the current entry; the connector
/// grows to it on a spring.
class TimelineFlightDemo extends StatefulWidget {
  const TimelineFlightDemo({super.key});

  @override
  State<TimelineFlightDemo> createState() => _TimelineFlightDemoState();
}

class _TimelineFlightDemoState extends State<TimelineFlightDemo> {
  int step = 2;

  static const _steps = [
    ('Booked', 'TP 1234 · Lisbon → Kyoto', '12 May', Icons.confirmation_number_outlined),
    ('Checked in', 'Seat 14A', '06:10', Icons.how_to_reg_outlined),
    ('Boarding', 'Gate B12', '07:40', Icons.door_sliding_outlined),
    ('Departure', null, '08:15', Icons.flight_takeoff_rounded),
    ('Arrival', 'Kansai, Terminal 1', '07:05 +1', Icons.flight_land_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-stretch',
        children: [
          AeroTimeline(
            semanticLabel: 'Flight TP 1234 status',
            entries: [
              for (var i = 0; i < _steps.length; i++)
                AeroTimelineEntry(
                  title: _steps[i].$1,
                  subtitle: _steps[i].$2,
                  time: _steps[i].$3,
                  icon: Icon(_steps[i].$4),
                  state: i < step
                      ? AeroTimelineState.done
                      : i == step
                          ? AeroTimelineState.current
                          : AeroTimelineState.upcoming,
                ),
            ],
          ),
          AeroButton(
            step < _steps.length - 1 ? 'Next step' : 'Start over',
            variant: AeroButtonVariant.secondary,
            onPressed: () => setState(() => step = step < _steps.length - 1 ? step + 1 : 0),
          ),
        ],
      ),
    );
  }
}
