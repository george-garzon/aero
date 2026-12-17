import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A single-choice view switcher (drag across it to scrub) and icon toggles
/// for amenities, where chosen neighbours melt into one pill.
class ToggleGroupViewsDemo extends StatefulWidget {
  const ToggleGroupViewsDemo({super.key});

  @override
  State<ToggleGroupViewsDemo> createState() => _ToggleGroupViewsDemoState();
}

class _ToggleGroupViewsDemoState extends State<ToggleGroupViewsDemo> {
  String view = 'list';
  Set<String> amenities = {'wifi', 'power'};
  String sort = 'price';

  static const names = {'wifi': 'Wi-Fi', 'power': 'Power', 'meal': 'Meals', 'screen': 'Screens'};

  @override
  Widget build(BuildContext context) {
    final picked = [for (final k in names.keys) if (amenities.contains(k)) names[k]!];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-6 items-stretch',
        children: [
          AeroToggleGroup<String>(
            value: {view},
            onChanged: (v) => setState(() => view = v.first),
            expand: true,
            semanticLabel: 'View',
            items: const [
              AeroToggleItem(value: 'list', label: 'List', icon: Icons.view_agenda_outlined),
              AeroToggleItem(value: 'grid', label: 'Grid', icon: Icons.grid_view),
              AeroToggleItem(value: 'map', label: 'Map', icon: Icons.map_outlined),
            ],
          ),
          AeroBox(
            className: 'gap-2',
            children: [
              const AeroText('On board', className: 'text-sm font-medium text-muted'),
              AeroToggleGroup<String>(
                value: amenities,
                onChanged: (v) => setState(() => amenities = v),
                multiple: true,
                variant: AeroToggleGroupVariant.outline,
                semanticLabel: 'On board',
                items: const [
                  AeroToggleItem(value: 'wifi', icon: Icons.wifi, semanticLabel: 'Wi-Fi'),
                  AeroToggleItem(value: 'power', icon: Icons.power_outlined, semanticLabel: 'Power'),
                  AeroToggleItem(value: 'meal', icon: Icons.restaurant, semanticLabel: 'Meals'),
                  AeroToggleItem(value: 'screen', icon: Icons.tv, semanticLabel: 'Screens'),
                ],
              ),
              AeroText(
                picked.isEmpty ? 'Any flight' : picked.join(' · '),
                className: 'text-sm text-muted',
              ),
            ],
          ),
          AeroBox(
            className: 'gap-2',
            children: [
              const AeroText('Sort by', className: 'text-sm font-medium text-muted'),
              AeroToggleGroup<String>(
                value: {sort},
                onChanged: (v) => setState(() => sort = v.first),
                size: AeroToggleGroupSize.sm,
                variant: AeroToggleGroupVariant.outline,
                className: 'rounded-full',
                semanticLabel: 'Sort by',
                items: const [
                  AeroToggleItem(value: 'price', label: 'Price'),
                  AeroToggleItem(value: 'time', label: 'Duration'),
                  AeroToggleItem(value: 'dep', label: 'Departure'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
