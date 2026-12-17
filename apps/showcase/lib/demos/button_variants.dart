import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Every variant, from the main action down to the quietest.
class ButtonVariantsDemo extends StatelessWidget {
  const ButtonVariantsDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        AeroButton('Book flight', onPressed: () {}),
        AeroButton('Add to trip', variant: AeroButtonVariant.secondary, onPressed: () {}),
        AeroButton('Details', variant: AeroButtonVariant.outline, onPressed: () {}),
        AeroButton('Skip', variant: AeroButtonVariant.ghost, onPressed: () {}),
        AeroButton(
          'Cancel trip',
          variant: AeroButtonVariant.destructive,
          leading: const Icon(Icons.close_rounded),
          onPressed: () {},
        ),
        AeroIconButton(
          icon: const Icon(Icons.ios_share_rounded),
          semanticLabel: 'Share trip',
          onPressed: () {},
        ),
      ],
    );
  }
}
