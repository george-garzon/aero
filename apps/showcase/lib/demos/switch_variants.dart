import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Switches with their own label rows, a small size, and a loading state
/// while a change is saved.
class SwitchVariantsDemo extends StatefulWidget {
  const SwitchVariantsDemo({super.key});

  @override
  State<SwitchVariantsDemo> createState() => _SwitchVariantsDemoState();
}

class _SwitchVariantsDemoState extends State<SwitchVariantsDemo> {
  bool wifi = true;
  bool sync = false;
  bool syncing = false;
  bool compact = true;

  Future<void> setSync(bool on) async {
    setState(() => syncing = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200)); // Simulated: saved to nowhere.
    if (mounted) {
      setState(() {
        sync = on;
        syncing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        className: 'py-1',
        child: AeroBox(
          children: [
            AeroSwitch(
              value: wifi,
              onChanged: (v) => setState(() => wifi = v),
              label: 'Wi-Fi calling',
              description: 'Uses Wi-Fi when the signal is weak.',
            ),
            const AeroBox(className: 'h-px w-full bg-border'),
            AeroSwitch(
              value: sync,
              loading: syncing,
              onChanged: setSync,
              label: 'Sync trips to calendar',
              description: syncing ? 'Saving…' : 'Adds flights and stays.',
            ),
            const AeroBox(className: 'h-px w-full bg-border'),
            AeroSwitch(
              value: compact,
              size: AeroSwitchSize.sm,
              onChanged: (v) => setState(() => compact = v),
              label: 'Compact list',
            ),
          ],
        ),
      ),
    );
  }
}
