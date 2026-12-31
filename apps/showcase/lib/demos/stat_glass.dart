import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A glass stat over a photo. Tap it to see the number count.
class StatGlassDemo extends StatefulWidget {
  const StatGlassDemo({super.key});

  @override
  State<StatGlassDemo> createState() => _StatGlassDemoState();
}

class _StatGlassDemoState extends State<StatGlassDemo> {
  bool later = false;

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
          child: AeroStat(
            label: 'Distance',
            value: later ? 12.8 : 8.4,
            fractionDigits: 1,
            unit: 'km',
            delta: later ? 18 : 6,
            deltaLabel: 'vs last week',
            variant: AeroStatVariant.glass,
            icon: const Icon(Icons.directions_run_rounded),
            onPressed: () => setState(() => later = !later),
          ),
        ),
      ),
    );
  }
}
