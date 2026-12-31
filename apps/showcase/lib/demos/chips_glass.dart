import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Glass chips over a photo or a map.
class ChipsGlassDemo extends StatefulWidget {
  const ChipsGlassDemo({super.key});

  @override
  State<ChipsGlassDemo> createState() => _ChipsGlassDemoState();
}

class _ChipsGlassDemoState extends State<ChipsGlassDemo> {
  Set<String> places = {'cafe'};

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: DecoratedBox(
        // Any photo or map: glass needs something behind it.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          image: const DecorationImage(image: AssetImage('assets/photos/half-dome.webp'), fit: BoxFit.cover),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          child: AeroChipGroup<String>(
            value: places,
            onChanged: (v) => setState(() => places = v),
            variant: AeroChipVariant.glass,
            semanticLabel: 'Places',
            options: const [
              AeroChipOption(value: 'cafe', label: 'Cafés', icon: Icon(Icons.local_cafe_outlined)),
              AeroChipOption(value: 'park', label: 'Parks', icon: Icon(Icons.park_outlined)),
              AeroChipOption(value: 'museum', label: 'Museums', icon: Icon(Icons.museum_outlined)),
              AeroChipOption(value: 'beach', label: 'Beaches', icon: Icon(Icons.beach_access_outlined)),
            ],
          ),
        ),
      ),
    );
  }
}
