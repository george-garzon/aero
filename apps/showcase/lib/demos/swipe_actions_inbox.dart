import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Swipe a trip left for Delete and Mute, or right to pin it. A long swipe
/// left deletes straight away.
class SwipeActionsInboxDemo extends StatefulWidget {
  const SwipeActionsInboxDemo({super.key});

  @override
  State<SwipeActionsInboxDemo> createState() => _SwipeActionsInboxDemoState();
}

class _SwipeActionsInboxDemoState extends State<SwipeActionsInboxDemo> {
  static const _all = [
    ('Lisbon → Kyoto', 'Departs in 12 days'),
    ('Porto → Reykjavík', 'Price dropped to €212'),
    ('Madrid → Marrakesh', 'Check-in opens tomorrow'),
    ('Paris → Montréal', 'Seat 14A confirmed'),
  ];
  late List<(String, String)> trips = [..._all];
  final pinned = <String>{};
  final muted = <String>{};

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3',
        children: [
          AeroListSection(
            header: 'Upcoming',
            footer: trips.isEmpty ? null : 'Swipe a trip, or focus it and press ← or →.',
            children: [
              for (final (title, detail) in trips)
                AeroSwipeActions(
                  key: ValueKey(title),
                  leading: [
                    AeroSwipeAction(
                      label: pinned.contains(title) ? 'Unpin' : 'Pin',
                      icon: const Icon(Icons.push_pin_rounded),
                      tone: AeroSwipeActionTone.accent,
                      onPressed: () => setState(() {
                        if (!pinned.remove(title)) pinned.add(title);
                      }),
                    ),
                  ],
                  trailing: [
                    AeroSwipeAction(
                      label: 'Delete',
                      icon: const Icon(Icons.delete_rounded),
                      tone: AeroSwipeActionTone.destructive,
                      onPressed: () => setState(() => trips.removeWhere((t) => t.$1 == title)),
                    ),
                    AeroSwipeAction(
                      label: muted.contains(title) ? 'Unmute' : 'Mute',
                      icon: const Icon(Icons.notifications_off_rounded),
                      onPressed: () => setState(() {
                        if (!muted.remove(title)) muted.add(title);
                      }),
                    ),
                  ],
                  child: AeroListTile(
                    leading: Icon(pinned.contains(title) ? Icons.push_pin_rounded : Icons.flight_takeoff_rounded),
                    title: title,
                    subtitle: muted.contains(title) ? 'Muted · $detail' : detail,
                    chevron: true,
                    onPressed: () {},
                  ),
                ),
              if (trips.isEmpty) const AeroListTile(title: 'No trips left'),
            ],
          ),
          if (trips.length < _all.length)
            AeroButton(
              'Restore trips',
              variant: AeroButtonVariant.ghost,
              size: AeroButtonSize.sm,
              onPressed: () => setState(() => trips = [..._all]),
            ),
        ],
      ),
    );
  }
}
