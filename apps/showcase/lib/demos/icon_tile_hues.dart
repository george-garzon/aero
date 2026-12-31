import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A "what are you logging?" list: one hue per kind of entry.
class IconTileHuesDemo extends StatefulWidget {
  const IconTileHuesDemo({super.key});

  @override
  State<IconTileHuesDemo> createState() => _IconTileHuesDemoState();
}

class _IconTileHuesDemoState extends State<IconTileHuesDemo> {
  static const entries = [
    (Icons.menu_book_outlined, AeroIconTileHue.accent, 'Reading', 'Pages or minutes'),
    (Icons.directions_run_rounded, AeroIconTileHue.green, 'Run', 'Distance and pace'),
    (Icons.favorite_outline_rounded, AeroIconTileHue.red, 'Heart rate', 'At rest or after a run'),
    (Icons.restaurant_rounded, AeroIconTileHue.amber, 'Meal', 'What you ate'),
    (Icons.water_drop_outlined, AeroIconTileHue.teal, 'Water', 'One glass at a time'),
    (Icons.bedtime_outlined, AeroIconTileHue.violet, 'Sleep', 'How last night went'),
    (Icons.sticky_note_2_outlined, AeroIconTileHue.yellow, 'Note', 'Anything on your mind'),
    (Icons.more_horiz_rounded, AeroIconTileHue.neutral, 'Something else', 'Make your own entry'),
  ];

  String? picked;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroListSection(
        footer: picked == null ? 'Pick what to log.' : 'Logging: $picked',
        children: [
          for (final (icon, hue, title, subtitle) in entries)
            AeroListTile(
              leading: AeroIconTile(icon: Icon(icon), hue: hue),
              title: title,
              subtitle: subtitle,
              chevron: true,
              onPressed: () => setState(() => picked = title),
            ),
        ],
      ),
    );
  }
}
