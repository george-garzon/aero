import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A floating bar with a grey selection pill and a separate round button
/// beside it. Both slide away while you scroll down.
class NavBarDetachedDemo extends StatefulWidget {
  const NavBarDetachedDemo({super.key});

  @override
  State<NavBarDetachedDemo> createState() => _NavBarDetachedDemoState();
}

class _NavBarDetachedDemoState extends State<NavBarDetachedDemo> {
  final scroll = ScrollController();
  int tab = 0;
  int added = 0;

  static const titles = ['Today', 'Reading', 'Trends', 'Plans'];
  static const entries = [
    ('Read before bed', '24 pages'),
    ('Morning run', '5.2 km in 31 min'),
    ('Sleep', '7 h 40 min'),
    ('Piano practice', '20 min'),
    ('Evening walk', '3.1 km'),
  ];

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ListView.separated(
          controller: scroll,
          // Leaves room so the last card can scroll clear of the bar.
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 16, 16, AeroNavBar.heightOf(context) + 16),
          itemCount: 21 + added,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            if (i == 0) return AeroText(titles[tab], className: 'text-3xl font-bold tracking-tight pb-2');
            final (title, detail) = entries[(i - 1 + tab) % entries.length];
            return AeroCard(
              child: AeroBox(
                className: 'gap-1',
                children: [
                  AeroText(title, className: 'font-semibold'),
                  AeroText(detail, className: 'text-sm text-muted'),
                ],
              ),
            );
          },
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AeroNavBar<int>(
            value: tab,
            onChanged: (t) => setState(() => tab = t),
            onReselect: (_) => scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
            hideOnScroll: scroll,
            semanticLabel: 'Main',
            tone: AeroNavBarTone.neutral,
            trailingAction: AeroNavAction(
              icon: const Icon(Icons.add_rounded),
              semanticLabel: 'Add entry',
              onPressed: () {
                setState(() => added++);
                showAeroToast(context, 'Entry added');
              },
            ),
            items: const [
              AeroNavItem(value: 0, icon: Icon(Icons.home_rounded), label: 'Today'),
              AeroNavItem(value: 1, icon: Icon(Icons.menu_book_rounded), label: 'Reading'),
              AeroNavItem(value: 2, icon: Icon(Icons.bar_chart_rounded), label: 'Trends'),
              AeroNavItem(value: 3, icon: Icon(Icons.event_note_rounded), label: 'Plans'),
            ],
          ),
        ),
      ],
    );
  }
}
