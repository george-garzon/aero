import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A glass stepper over a photo or a map.
class StepperGlassDemo extends StatefulWidget {
  const StepperGlassDemo({super.key});

  @override
  State<StepperGlassDemo> createState() => _StepperGlassDemoState();
}

class _StepperGlassDemoState extends State<StepperGlassDemo> {
  double guests = 2;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: DecoratedBox(
        // Any photo or map: glass needs something behind it.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          image: const DecorationImage(image: AssetImage('assets/photos/coast.webp'), fit: BoxFit.cover),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            heightFactor: 1.6,
            child: AeroStepper(
              value: guests,
              min: 1,
              max: 9,
              variant: AeroStepperVariant.glass,
              semanticLabel: 'Guests',
              onChanged: (v) => setState(() => guests = v),
            ),
          ),
        ),
      ),
    );
  }
}
