import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A quiet header with a detail, and prominent headers with an action.
/// Tap "New" to add a route.
class SectionHeaderVariantsDemo extends StatefulWidget {
  const SectionHeaderVariantsDemo({super.key});

  @override
  State<SectionHeaderVariantsDemo> createState() => _SectionHeaderVariantsDemoState();
}

class _SectionHeaderVariantsDemoState extends State<SectionHeaderVariantsDemo> {
  int routes = 2;
  bool showAll = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'items-stretch',
        children: [
          const AeroSectionHeader(title: 'Today', detail: '2 of 3'),
          const AeroCard(child: AeroText('Read 20 pages and slept 7h 40m.')),
          const SizedBox(height: 20),
          AeroSectionHeader(
            title: 'My routes',
            variant: AeroSectionHeaderVariant.prominent,
            actionLabel: 'New',
            actionIcon: const Icon(Icons.add_rounded),
            onAction: () => setState(() => routes++),
          ),
          AeroCard(child: AeroText('$routes routes saved')),
          const SizedBox(height: 20),
          AeroSectionHeader(
            title: 'Recent runs',
            variant: AeroSectionHeaderVariant.prominent,
            actionLabel: showAll ? 'Show less' : 'See all',
            onAction: () => setState(() => showAll = !showAll),
          ),
          AeroCard(
            child: AeroBox(
              className: 'gap-2',
              children: [
                const AeroText('River loop, 5.2 km'),
                if (showAll) const AeroText('Hill repeats, 6.8 km'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
