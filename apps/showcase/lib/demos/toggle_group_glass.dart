import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Glass toggles over a map: which layers to draw.
class ToggleGroupGlassDemo extends StatefulWidget {
  const ToggleGroupGlassDemo({super.key});

  @override
  State<ToggleGroupGlassDemo> createState() => _ToggleGroupGlassDemoState();
}

class _ToggleGroupGlassDemoState extends State<ToggleGroupGlassDemo> {
  Set<String> layers = {'transit'};

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: DecoratedBox(
        // Any photo or map: glass needs something behind it.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          image: const DecorationImage(image: AssetImage('assets/photos/moraine-lake.webp'), fit: BoxFit.cover),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            heightFactor: 1.6,
            child: AeroToggleGroup<String>(
              value: layers,
              onChanged: (v) => setState(() => layers = v),
              multiple: true,
              variant: AeroToggleGroupVariant.glass,
              semanticLabel: 'Map layers',
              items: const [
                AeroToggleItem(value: 'transit', semanticLabel: 'Transit', icon: Icons.directions_transit),
                AeroToggleItem(value: 'bike', semanticLabel: 'Cycling', icon: Icons.directions_bike),
                AeroToggleItem(value: 'terrain', semanticLabel: 'Terrain', icon: Icons.terrain),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
