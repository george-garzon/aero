import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// An actions menu from a "more" button, and a dropdown that sorts a list.
class MenuActionsDemo extends StatefulWidget {
  const MenuActionsDemo({super.key});

  @override
  State<MenuActionsDemo> createState() => _MenuActionsDemoState();
}

class _MenuActionsDemoState extends State<MenuActionsDemo> {
  String sort = 'price';
  String status = 'Trip to Tokyo';

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4',
        children: [
          Row(
            children: [
              Expanded(child: AeroText(status, className: 'text-lg font-semibold')),
              Builder(
                builder: (trigger) => AeroIconButton(
                  icon: const Icon(Icons.more_horiz_rounded),
                  semanticLabel: 'Trip actions',
                  onPressed: () async {
                    final choice = await showAeroMenu<String>(
                      context: trigger,
                      placement: AeroPlacement.below,
                      items: const [
                        AeroMenuItem(label: 'Share trip', value: 'Shared', icon: Icon(Icons.ios_share_rounded)),
                        AeroMenuItem(label: 'Duplicate', value: 'Duplicated', icon: Icon(Icons.copy_rounded)),
                        AeroMenuItem(label: 'Export PDF', value: 'Exported', enabled: false),
                        AeroMenuDivider(),
                        AeroMenuItem(
                          label: 'Cancel trip',
                          value: 'Cancelled',
                          destructive: true,
                          icon: Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    );
                    if (choice != null) setState(() => status = '$choice: Tokyo');
                  },
                ),
              ),
            ],
          ),
          AeroDropdown<String>(
            label: 'Sort by',
            value: sort,
            items: const [
              AeroMenuItem(label: 'Lowest price', value: 'price'),
              AeroMenuItem(label: 'Departure time', value: 'departure'),
              AeroMenuItem(label: 'Shortest trip', value: 'duration'),
            ],
            onChanged: (v) => setState(() => sort = v),
          ),
          AeroDropdown<String>(
            label: 'Cabin',
            variant: AeroDropdownVariant.button,
            value: null,
            placeholder: 'Any',
            items: const [
              AeroMenuItem(label: 'Economy', value: 'economy'),
              AeroMenuItem(label: 'Business', value: 'business'),
            ],
            onChanged: (_) {},
          ),
        ],
      ),
    );
  }
}
