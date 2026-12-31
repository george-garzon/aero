import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A glass field that opens its list on a glass sheet.
class SelectGlassDemo extends StatefulWidget {
  const SelectGlassDemo({super.key});

  @override
  State<SelectGlassDemo> createState() => _SelectGlassDemoState();
}

class _SelectGlassDemoState extends State<SelectGlassDemo> {
  String? city = 'lisbon';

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
          child: AeroSelect<String>(
            value: city,
            onChanged: (v) => setState(() => city = v),
            variant: AeroInputVariant.glass,
            glassSheet: true,
            semanticLabel: 'City',
            sheetTitle: 'City',
            options: const [
              AeroSelectOption(value: 'lisbon', label: 'Lisbon', description: 'Portugal'),
              AeroSelectOption(value: 'kyoto', label: 'Kyoto', description: 'Japan'),
              AeroSelectOption(value: 'oaxaca', label: 'Oaxaca', description: 'Mexico'),
            ],
          ),
        ),
      ),
    );
  }
}
