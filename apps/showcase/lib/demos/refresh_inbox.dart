import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Pull down to check for new messages. The refresh button does the same for
/// people who can't pull.
class RefreshInboxDemo extends StatefulWidget {
  const RefreshInboxDemo({super.key});

  @override
  State<RefreshInboxDemo> createState() => _RefreshInboxDemoState();
}

class _RefreshInboxDemoState extends State<RefreshInboxDemo> {
  final refresher = GlobalKey<AeroRefreshState>();
  final messages = <(String, String)>[
    ('Gate change', 'Flight TP 1352 now boards at B14.'),
    ('Hotel Avenida', 'Your room is ready for early check-in.'),
    ('Price drop', 'Lisbon → Kyoto is €84 cheaper today.'),
    ('Seat confirmed', 'Window seat 14A on your return flight.'),
    ('Weather', 'Sunny and 24° in Lisbon on Friday.'),
    ('Check-in open', 'Check in for Saturday’s flight now.'),
    ('Receipt', 'Airport transfer, €32, paid by card.'),
  ];
  int fetched = 0;

  Future<void> reload() async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() => messages.insert(0, ('New message ${++fetched}', 'Fetched just now.')));
  }

  @override
  Widget build(BuildContext context) {
    return AeroScaffold(
      topBar: AeroTopBar(
        title: 'Inbox',
        actions: [
          AeroIconButton(
            icon: const Icon(Icons.refresh_rounded),
            semanticLabel: 'Refresh',
            variant: AeroButtonVariant.glass,
            size: AeroButtonSize.sm,
            className: 'rounded-full',
            onPressed: () => refresher.currentState?.refresh(),
          ),
        ],
      ),
      body: AeroRefresh(
        key: refresher,
        onRefresh: reload,
        child: ListView.separated(
          // Bounces on every platform, so the pull always has some give.
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          itemCount: messages.length,
          separatorBuilder: (_, _) => const AeroBox(className: 'h-px bg-border ms-4'),
          itemBuilder: (context, i) {
            final (title, body) = messages[i];
            return AeroBox(
              className: 'px-4 py-3 gap-1',
              children: [
                AeroText(title, className: 'font-semibold'),
                AeroText(body, className: 'text-sm text-muted'),
              ],
            );
          },
        ),
      ),
    );
  }
}
