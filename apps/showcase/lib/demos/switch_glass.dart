import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Hold a knob, or drag it: it swells into a clear lens over its track.
class SwitchGlassDemo extends StatefulWidget {
  const SwitchGlassDemo({super.key});

  @override
  State<SwitchGlassDemo> createState() => _SwitchGlassDemoState();
}

class _SwitchGlassDemoState extends State<SwitchGlassDemo> {
  bool wifi = true;
  bool roaming = false;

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
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: AeroCard(
            variant: AeroCardVariant.glass,
            child: AeroBox(
              className: 'gap-1 items-stretch',
              children: [
                AeroSwitch(value: wifi, label: 'Wi-Fi calling', onChanged: (v) => setState(() => wifi = v)),
                AeroSwitch(value: roaming, label: 'Data roaming', onChanged: (v) => setState(() => roaming = v)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
