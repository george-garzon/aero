import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A navigation bar with badge counts, a raised centre action, and a bar that
/// slides away while you scroll down and returns when you scroll up.
class NavBarActionsDemo extends StatefulWidget {
  const NavBarActionsDemo({super.key});

  @override
  State<NavBarActionsDemo> createState() => _NavBarActionsDemoState();
}

class _NavBarActionsDemoState extends State<NavBarActionsDemo> {
  final scroll = ScrollController();
  int tab = 0;
  int unread = 128;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        ListView.separated(
          controller: scroll,
          padding: EdgeInsets.fromLTRB(16, top + 16, 16, AeroNavBar.heightOf(context) + 16),
          itemCount: 25,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, i) => i == 0
              ? const AeroText('Scroll down to hide the bar', className: 'text-2xl font-bold tracking-tight pb-2')
              : AeroCard(
                  variant: AeroCardVariant.filled,
                  className: 'py-3 rounded-xl',
                  child: AeroText('Booking update $i', className: 'font-medium'),
                ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AeroNavBar<int>(
            value: tab,
            onChanged: (t) => setState(() {
              tab = t;
              if (t == 1) unread = 0;
            }),
            onReselect: (_) => scroll.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
            hideOnScroll: scroll,
            semanticLabel: 'Main',
            centerAction: AeroNavAction(
              icon: const Icon(Icons.add_rounded),
              semanticLabel: 'New trip',
              onPressed: () => showAeroToast(context, 'New trip', description: 'This is where planning would start.'),
            ),
            items: [
              const AeroNavItem(value: 0, icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore), label: 'Explore'),
              AeroNavItem(value: 1, icon: const Icon(Icons.inbox_outlined), activeIcon: const Icon(Icons.inbox), label: 'Inbox', badgeCount: unread),
              const AeroNavItem(value: 2, icon: Icon(Icons.favorite_border), activeIcon: Icon(Icons.favorite), label: 'Saved', dot: true),
              const AeroNavItem(value: 3, icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        ),
      ],
    );
  }
}
