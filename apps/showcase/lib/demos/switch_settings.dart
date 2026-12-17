import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A settings group. Drag a knob to see it turn to glass while held.
class SwitchSettingsDemo extends StatefulWidget {
  const SwitchSettingsDemo({super.key});

  @override
  State<SwitchSettingsDemo> createState() => _SwitchSettingsDemoState();
}

class _SwitchSettingsDemoState extends State<SwitchSettingsDemo> {
  bool gateAlerts = true;
  bool priceDrops = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        variant: AeroCardVariant.outlined,
        className: 'p-0',
        child: AeroBox(
          children: [
            _Row(
              title: 'Gate changes',
              subtitle: 'Alert me when my gate moves.',
              child: AeroSwitch(value: gateAlerts, onChanged: (v) => setState(() => gateAlerts = v), semanticLabel: 'Gate changes'),
            ),
            const AeroBox(className: 'h-px w-full bg-border ms-4'),
            _Row(
              title: 'Price drops',
              subtitle: 'For trips I am watching.',
              child: AeroSwitch(value: priceDrops, onChanged: (v) => setState(() => priceDrops = v), semanticLabel: 'Price drops'),
            ),
            const AeroBox(className: 'h-px w-full bg-border ms-4'),
            const _Row(
              title: 'Boarding pass on lock screen',
              subtitle: 'Needs a confirmed seat.',
              child: AeroSwitch(value: false, onChanged: null, semanticLabel: 'Boarding pass on lock screen'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'row items-center gap-3 ps-4 pe-2 py-2',
      children: [
        AeroBox(
          className: 'flex-1 gap-0.5',
          children: [
            AeroText(title, className: 'font-medium'),
            AeroText(subtitle, className: 'text-sm text-muted'),
          ],
        ),
        child,
      ],
    );
  }
}
