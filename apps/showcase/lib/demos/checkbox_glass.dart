import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Hold a box: it rises under a glass cap, and the check stays sharp.
class CheckboxGlassDemo extends StatefulWidget {
  const CheckboxGlassDemo({super.key});

  @override
  State<CheckboxGlassDemo> createState() => _CheckboxGlassDemoState();
}

class _CheckboxGlassDemoState extends State<CheckboxGlassDemo> {
  bool window = true;
  bool meal = false;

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
          child: AeroCard(
            variant: AeroCardVariant.glass,
            child: AeroBox(
              className: 'gap-1 items-stretch',
              children: [
                AeroCheckbox(value: window, label: 'Window seat', onChanged: (v) => setState(() => window = v)),
                AeroCheckbox(value: meal, label: 'Vegetarian meal', onChanged: (v) => setState(() => meal = v)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
