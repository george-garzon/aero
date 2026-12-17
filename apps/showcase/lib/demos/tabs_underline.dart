import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Underline tabs for page sections, and a scrollable row for many tabs that
/// keeps the selected one in view.
class TabsUnderlineDemo extends StatefulWidget {
  const TabsUnderlineDemo({super.key});

  @override
  State<TabsUnderlineDemo> createState() => _TabsUnderlineDemoState();
}

class _TabsUnderlineDemoState extends State<TabsUnderlineDemo> {
  static const cities = ['Kyoto', 'Lisbon', 'Reykjavík', 'Oaxaca', 'Hoi An', 'Cape Town', 'Tbilisi', 'Valparaíso'];
  String section = 'overview';
  String city = 'Kyoto';

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-6',
        children: [
          AeroTabs<String>(
            variant: AeroTabsVariant.underline,
            semanticLabel: 'Trip sections',
            value: section,
            onChanged: (v) => setState(() => section = v),
            tabs: const [
              AeroTab(value: 'overview', label: 'Overview'),
              AeroTab(value: 'stays', label: 'Stays', badge: 2),
              AeroTab(value: 'notes', label: 'Notes'),
            ],
          ),
          AeroTabs<String>(
            variant: AeroTabsVariant.underline,
            scrollable: true,
            semanticLabel: 'Cities',
            value: city,
            onChanged: (v) => setState(() => city = v),
            tabs: [for (final c in cities) AeroTab(value: c, label: c)],
          ),
          AeroText('$city · $section', className: 'text-sm text-muted text-center'),
        ],
      ),
    );
  }
}
