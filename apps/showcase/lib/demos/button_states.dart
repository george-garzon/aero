import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Sizes from extra-small up, disabled, and a loading state that keeps the
/// button's width.
class ButtonStatesDemo extends StatefulWidget {
  const ButtonStatesDemo({super.key});

  @override
  State<ButtonStatesDemo> createState() => _ButtonStatesDemoState();
}

class _ButtonStatesDemoState extends State<ButtonStatesDemo> {
  bool paying = false;

  Future<void> pay() async {
    setState(() => paying = true);
    await Future<void>.delayed(const Duration(seconds: 2)); // Simulated: nothing is charged.
    if (mounted) setState(() => paying = false);
  }

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-4 items-center',
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AeroButton('XS', size: AeroButtonSize.xs, onPressed: () {}),
            AeroButton('Small', size: AeroButtonSize.sm, onPressed: () {}),
            AeroButton('Medium', onPressed: () {}),
            AeroButton('Large', size: AeroButtonSize.lg, onPressed: () {}),
          ],
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            const AeroButton('Sold out', onPressed: null),
            AeroButton(paying ? 'Paying…' : 'Pay \$486', loading: paying, onPressed: pay),
          ],
        ),
      ],
    );
  }
}
