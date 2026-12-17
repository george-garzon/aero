import 'dart:async';

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

import '../../demos/bottom_sheet_basic.dart' show SeatList;
import 'price_chart.dart';
import 'route_map.dart';

/// A travel dashboard: a map with the route, and a draggable sheet with the
/// trip's countdown, status, itinerary and fare history.
///
/// All data is fictional. The map is a painted mock: no tiles, no API key.
class TravelDashboard extends StatefulWidget {
  const TravelDashboard({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<TravelDashboard> createState() => _TravelDashboardState();
}

class _TravelDashboardState extends State<TravelDashboard> {
  final _sheet = DraggableScrollableController();
  String _tab = 'overview';
  String _seat = '14A';
  bool _tracking = false;
  double _sheetSize = 0.46;

  @override
  void initState() {
    super.initState();
    _sheet.addListener(() {
      if (_sheet.isAttached) setState(() => _sheetSize = _sheet.size);
    });
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  Future<void> _changeSeat() async {
    final seat = await showAeroSheet<String>(
      context: context,
      detents: const [AeroSheetDetent.medium, AeroSheetDetent.large],
      semanticLabel: 'Choose a seat',
      snapHaptic: AeroHaptic.selection,
      builder: (context) => const SeatList(),
    );
    if (seat != null) setState(() => _seat = seat);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final media = MediaQuery.of(context);
    return LayoutBuilder(builder: (context, c) {
      return Stack(
        children: [
          Positioned.fill(child: RouteMap(progress: 0.38, bottomInset: c.maxHeight * _sheetSize)),
          // Top bar over the map.
          Positioned(
            top: media.padding.top + 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                if (widget.onBack != null)
                  AeroIconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    semanticLabel: 'Back',
                    className: 'bg-surface shadow',
                    onPressed: widget.onBack,
                  ),
                const Expanded(
                  child: Center(
                    child: AeroBox(
                      className: 'bg-surface rounded-full px-4 py-2 mx-2 shadow row gap-2 items-center',
                      children: [
                        AeroBox(className: 'size-2 rounded-full bg-success'),
                        Flexible(child: AeroText('MR 218 · On time', className: 'text-sm font-semibold truncate')),
                      ],
                    ),
                  ),
                ),
                AeroIconButton(
                  icon: const Icon(Icons.ios_share_rounded),
                  semanticLabel: 'Share trip',
                  className: 'bg-surface shadow',
                  onPressed: () {},
                ),
              ],
            ),
          ),
          DraggableScrollableSheet(
            controller: _sheet,
            initialChildSize: 0.46,
            minChildSize: 0.2,
            maxChildSize: 0.94,
            snap: true,
            snapSizes: const [0.46],
            snapAnimationDuration: aeroReduceMotion(context) ? const Duration(milliseconds: 1) : theme.motion.slow,
            builder: (context, scroll) => DecoratedBox(
              decoration: BoxDecoration(
                color: theme.isDark ? theme.colors.elevated : theme.colors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(theme.radii.xl3)),
                boxShadow: theme.shadow(AeroElevation.lg),
              ),
              child: ListView(
                controller: scroll,
                padding: EdgeInsets.fromLTRB(20, 0, 20, media.padding.bottom + 24),
                children: [
                  Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      width: 36,
                      height: 5,
                      decoration: BoxDecoration(color: theme.colors.muted.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  const _TripHeader(),
                  const SizedBox(height: 16),
                  AeroTabs<String>(
                    value: _tab,
                    onChanged: (v) => setState(() => _tab = v),
                    semanticLabel: 'Trip sections',
                    tabs: const [
                      AeroTab(value: 'overview', label: 'Overview'),
                      AeroTab(value: 'itinerary', label: 'Itinerary'),
                      AeroTab(value: 'prices', label: 'Prices'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: aeroReduceMotion(context) ? Duration.zero : theme.motion.normal,
                    switchInCurve: theme.motion.standard,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(a), child: child),
                    ),
                    layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: switch (_tab) {
                        'itinerary' => const _Itinerary(),
                        'prices' => _Prices(
                            tracking: _tracking,
                            onTrack: () => setState(() => _tracking = !_tracking),
                          ),
                        _ => _Overview(seat: _seat, onChangeSeat: _changeSeat),
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _TripHeader extends StatelessWidget {
  const _TripHeader();

  @override
  Widget build(BuildContext context) {
    return const AeroBox(
      className: 'gap-3 items-stretch',
      children: [
        AeroBox(
          className: 'row justify-between items-center',
          children: [
            AeroText('Lisbon to Kyoto', className: 'flex-1 text-2xl font-bold tracking-tight'),
            AeroBox(
              className: 'bg-success/10 rounded-full px-3 py-1',
              child: AeroText('On time', className: 'text-xs font-semibold text-success'),
            ),
          ],
        ),
        AeroBox(
          className: 'row items-center gap-3',
          children: [
            Flexible(flex: 2, child: _Airport(code: 'LIS', time: '08:40', label: 'Lisbon')),
            Expanded(
              flex: 2,
              child: AeroBox(
                className: 'items-center gap-1',
                children: [
                  AeroText('17h 15m · 1 stop', className: 'text-xs text-muted text-center'),
                  AeroBox(className: 'h-[1.5] w-full bg-border'),
                ],
              ),
            ),
            Flexible(flex: 2, child: _Airport(code: 'KIX', time: '06:55', label: 'Osaka +1', end: true)),
          ],
        ),
      ],
    );
  }
}

class _Airport extends StatelessWidget {
  const _Airport({required this.code, required this.time, required this.label, this.end = false});

  final String code;
  final String time;
  final String label;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, $code, $time',
      excludeSemantics: true,
      child: AeroBox(
        style: AeroStyle(crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start),
        children: [
          AeroText(time, className: 'text-2xl font-bold tabular-nums truncate'),
          AeroText('$code · $label', className: 'text-xs text-muted truncate'),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.seat, required this.onChangeSeat});

  final String seat;
  final VoidCallback onChangeSeat;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-3 items-stretch',
      children: [
        const _Countdown().animateIn(slide: 8),
        Row(
          spacing: 10,
          children: [
            const Expanded(child: _Tile(label: 'Terminal', value: '1')),
            const Expanded(child: _Tile(label: 'Gate', value: 'B12')),
            Expanded(child: _Tile(label: 'Seat', value: seat)),
          ],
        ).animateIn(slide: 8, delay: const Duration(milliseconds: 60)),
        AeroButton(
          'Change seat',
          variant: AeroButtonVariant.secondary,
          expand: true,
          leading: const Icon(Icons.event_seat_rounded),
          onPressed: onChangeSeat,
        ),
        AeroButton('Check in', expand: true, onPressed: () {}),
      ],
    );
  }
}

class _Countdown extends StatefulWidget {
  const _Countdown();

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  // Fictional: departure is always 12 days, 4 hours and 31 minutes out when the screen opens.
  late final DateTime _departure = DateTime.now().add(const Duration(days: 12, hours: 4, minutes: 31));
  late Duration _left = _departure.difference(DateTime.now());
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _left = _departure.difference(DateTime.now()));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String two(int v) => v.toString().padLeft(2, '0');
    final parts = [
      (_left.inDays.toString(), 'days'),
      (two(_left.inHours % 24), 'hrs'),
      (two(_left.inMinutes % 60), 'min'),
      (two(_left.inSeconds % 60), 'sec'),
    ];
    return Semantics(
      label: 'Departs in ${_left.inDays} days, ${_left.inHours % 24} hours and ${_left.inMinutes % 60} minutes',
      excludeSemantics: true,
      child: AeroCard(
        variant: AeroCardVariant.filled,
        className: 'rounded-2xl',
        child: AeroBox(
          className: 'gap-2 items-stretch',
          children: [
            const AeroText('Departs in', className: 'text-sm text-muted'),
            // Wraps rather than shrinks under large text sizes.
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                for (final (v, unit) in parts)
                  AeroBox(
                    className: 'items-start',
                    children: [
                      AeroText(v, className: 'text-3xl font-bold tabular-nums tracking-tight'),
                      AeroText(unit, className: 'text-xs text-muted'),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AeroCard(
      variant: AeroCardVariant.outlined,
      className: 'p-3 rounded-xl',
      child: AeroBox(
        children: [
          AeroText(label, className: 'text-xs text-muted'),
          AeroText(value, className: 'text-xl font-bold tabular-nums'),
        ],
      ),
    );
  }
}

class _Itinerary extends StatelessWidget {
  const _Itinerary();

  static const days = [
    (Icons.flight_takeoff_rounded, 'Tue 14', '08:40', 'Depart Lisbon', 'Meridian Air MR 218 · Terminal 1'),
    (Icons.connecting_airports_rounded, 'Tue 14', '19:10', 'Layover in Doha', '2h 05m · Lounge access'),
    (Icons.flight_land_rounded, 'Wed 15', '06:55', 'Arrive Osaka', 'Kansai International'),
    (Icons.train_rounded, 'Wed 15', '09:30', 'Train to Kyoto', 'Haruka Express · 75 min'),
    (Icons.hotel_rounded, 'Wed 15', '15:00', 'Check in', 'Fictional Ryokan Hanami · 3 nights'),
  ];

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-2 items-stretch',
      children: [
        for (final (i, d) in days.indexed)
          AeroCard(
            variant: AeroCardVariant.outlined,
            className: 'p-3 rounded-xl',
            onPressed: () {},
            child: AeroBox(
              className: 'row gap-3 items-center',
              children: [
                AeroBox(
                  className: 'size-10 rounded-lg bg-accent/10 text-accent center',
                  child: Icon(d.$1, size: 20),
                ),
                AeroBox(
                  className: 'flex-1',
                  children: [
                    AeroText(d.$4, className: 'font-semibold'),
                    AeroText(d.$5, className: 'text-sm text-muted', maxLines: 1),
                  ],
                ),
                AeroBox(
                  className: 'items-end',
                  children: [
                    AeroText(d.$3, className: 'font-semibold tabular-nums'),
                    AeroText(d.$2, className: 'text-xs text-muted'),
                  ],
                ),
              ],
            ),
          ).animateIn(slide: 10, delay: Duration(milliseconds: 40 * i)),
      ],
    );
  }
}

class _Prices extends StatelessWidget {
  const _Prices({required this.tracking, required this.onTrack});

  final bool tracking;
  final VoidCallback onTrack;

  // Thirty days of fictional fares.
  static const prices = <double>[
    612, 598, 604, 590, 575, 581, 566, 559, 571, 588, 602, 596, 579, 561, 548,
    552, 539, 527, 533, 541, 529, 515, 508, 519, 503, 497, 506, 492, 489, 486,
  ];

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-4 items-stretch',
      children: [
        const PriceChart(prices: prices),
        const Row(
          spacing: 10,
          children: [
            Expanded(child: _Tile(label: 'Lowest', value: '€486')),
            Expanded(child: _Tile(label: 'Typical', value: '€540')),
            Expanded(child: _Tile(label: 'Change', value: '−21%')),
          ],
        ),
        AeroButton(
          tracking ? 'Tracking price' : 'Track price',
          variant: tracking ? AeroButtonVariant.secondary : AeroButtonVariant.primary,
          leading: Icon(tracking ? Icons.notifications_active_rounded : Icons.notifications_none_rounded),
          expand: true,
          onPressed: onTrack,
        ),
      ],
    );
  }
}
