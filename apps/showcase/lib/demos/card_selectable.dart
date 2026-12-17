import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Fare cards picked from a set, and a card with a full-bleed header.
class CardSelectableDemo extends StatefulWidget {
  const CardSelectableDemo({super.key});

  @override
  State<CardSelectableDemo> createState() => _CardSelectableDemoState();
}

class _CardSelectableDemoState extends State<CardSelectableDemo> {
  static const fares = [
    ('Light', 'Cabin bag only', 412),
    ('Classic', 'One checked bag, seat choice', 486),
    ('Flex', 'Free changes, refundable', 612),
  ];
  int fare = 1;

  @override
  Widget build(BuildContext context) {
    final colors = AeroTheme.of(context).colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3',
        children: [
          for (var i = 0; i < fares.length; i++)
            AeroCard(
              variant: AeroCardVariant.outlined,
              selected: i == fare,
              enabled: i != 2, // Flex is sold out on this flight.
              className: 'py-3 rounded-xl selected:bg-accent/5',
              semanticLabel: '${fares[i].$1}, €${fares[i].$3}, ${fares[i].$2}',
              onPressed: () => setState(() => fare = i),
              child: AeroBox(
                className: 'row items-center gap-3',
                children: [
                  AeroBox(
                    className: 'flex-1 gap-0.5',
                    children: [
                      AeroText(fares[i].$1, className: 'font-semibold'),
                      AeroText(i == 2 ? 'Sold out' : fares[i].$2, className: 'text-sm text-muted'),
                    ],
                  ),
                  AeroText('€${fares[i].$3}', className: 'text-lg font-bold tabular-nums'),
                ],
              ),
            ),
          AeroCard.media(
            mediaExtent: 96,
            onPressed: () {},
            semanticLabel: 'Kyoto in autumn, 12 days to go',
            // Stands in for a photo.
            media: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colors.warning, colors.destructive],
                ),
              ),
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(Icons.temple_buddhist_outlined, color: colors.onDestructive, size: 28),
                ),
              ),
            ),
            child: const AeroBox(
              className: 'gap-0.5',
              children: [
                AeroText('Kyoto in autumn', className: 'font-semibold'),
                AeroText('12 days to go', className: 'text-sm text-muted'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
