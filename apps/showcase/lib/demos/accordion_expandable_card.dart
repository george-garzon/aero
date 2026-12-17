import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A trip card that opens on a bouncy spring to show the itinerary.
class AccordionExpandableCardDemo extends StatelessWidget {
  const AccordionExpandableCardDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: const AeroBox(
        className: 'gap-4',
        children: [
          AeroExpandableCard(
            initiallyExpanded: true,
            header: _Summary(route: 'Lisbon → Kyoto', detail: 'Sat 14 Jun · 1 stop · 17h 40m'),
            child: AeroBox(
              className: 'gap-3',
              children: [
                AeroSeparator(),
                _Leg(time: '07:15', place: 'LIS · Lisbon', note: 'TP 1352 · Seat 14A'),
                _Leg(time: '13:05', place: 'FRA · Frankfurt', note: '2h 10m layover'),
                _Leg(time: '08:55', place: 'KIX · Osaka Kansai', note: 'Arrives next day'),
              ],
            ),
          ),
          AeroExpandableCard(
            variant: AeroCardVariant.outlined,
            header: _Summary(route: 'Kyoto → Lisbon', detail: 'Sun 29 Jun · 1 stop · 19h 05m'),
            child: AeroBox(
              className: 'gap-3',
              children: [
                AeroSeparator(),
                _Leg(time: '10:40', place: 'KIX · Osaka Kansai', note: 'LH 741 · Seat 22C'),
                _Leg(time: '16:20', place: 'FRA · Frankfurt', note: '1h 35m layover'),
                _Leg(time: '20:45', place: 'LIS · Lisbon', note: 'Arrives same day'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.route, required this.detail});
  final String route;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'row gap-3 items-center',
      children: [
        const AeroBox(
          className: 'size-10 rounded-xl bg-accent/10 text-accent center',
          child: Icon(Icons.flight_takeoff_rounded),
        ),
        AeroBox(
          className: 'flex-1 gap-0.5',
          children: [
            AeroText(route, className: 'text-base font-semibold'),
            AeroText(detail, className: 'text-sm text-muted'),
          ],
        ),
      ],
    );
  }
}

class _Leg extends StatelessWidget {
  const _Leg({required this.time, required this.place, required this.note});
  final String time;
  final String place;
  final String note;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'row gap-3',
      children: [
        AeroText(time, className: 'text-sm font-semibold tabular-nums w-12'),
        AeroBox(
          className: 'flex-1 gap-0.5',
          children: [
            AeroText(place, className: 'text-sm'),
            AeroText(note, className: 'text-xs text-muted'),
          ],
        ),
      ],
    );
  }
}
