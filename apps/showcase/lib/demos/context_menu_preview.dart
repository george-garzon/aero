import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Long-press a trip card: it lifts over a blurred backdrop with its menu.
class ContextMenuPreviewDemo extends StatefulWidget {
  const ContextMenuPreviewDemo({super.key});

  @override
  State<ContextMenuPreviewDemo> createState() => _ContextMenuPreviewDemoState();
}

class _ContextMenuPreviewDemoState extends State<ContextMenuPreviewDemo> {
  bool pinned = false;
  String last = 'Long-press the card, or right-click it.';

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3',
        children: [
          AeroContextMenu<String>(
            items: [
              AeroMenuItem(
                label: pinned ? 'Unpin' : 'Pin to top',
                value: 'pin',
                icon: const Icon(Icons.push_pin_outlined),
                onSelected: () => setState(() => pinned = !pinned),
              ),
              const AeroMenuItem(label: 'Share', value: 'share', icon: Icon(Icons.ios_share_rounded)),
              const AeroMenuDivider(),
              const AeroMenuItem(
                label: 'Delete',
                value: 'delete',
                destructive: true,
                icon: Icon(Icons.delete_outline_rounded),
              ),
            ],
            onSelected: (v) => setState(() => last = 'Chose "$v".'),
            child: AeroCard(
              child: AeroBox(
                className: 'gap-1',
                children: [
                  Row(
                    children: [
                      const Expanded(child: AeroText('Lisbon → Tokyo', className: 'text-lg font-semibold')),
                      if (pinned) const Icon(Icons.push_pin_rounded, size: 18),
                    ],
                  ),
                  const AeroText('12–26 March · 2 travellers', className: 'text-sm text-muted'),
                ],
              ),
            ),
          ),
          AeroText(last, className: 'text-sm text-muted'),
        ],
      ),
    );
  }
}
