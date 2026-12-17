import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Tones and variants: a dismissible delay warning, a success, and an inline error.
class AlertVariantsDemo extends StatefulWidget {
  const AlertVariantsDemo({super.key});

  @override
  State<AlertVariantsDemo> createState() => _AlertVariantsDemoState();
}

class _AlertVariantsDemoState extends State<AlertVariantsDemo> {
  bool showDelay = true;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3',
        children: [
          if (showDelay)
            AeroAlert(
              tone: AeroAlertTone.warning,
              icon: const Icon(Icons.schedule_rounded),
              title: 'Flight AE 212 is delayed',
              description: 'New departure 19:05. Your connection is still protected.',
              onDismiss: () => setState(() => showDelay = false),
            )
          else
            AeroButton(
              'Show the delay again',
              variant: AeroButtonVariant.secondary,
              onPressed: () => setState(() => showDelay = true),
            ),
          const AeroAlert(
            tone: AeroAlertTone.success,
            variant: AeroAlertVariant.outline,
            icon: Icon(Icons.check_circle_rounded),
            title: 'Seat 14A confirmed',
          ),
          const AeroAlert(
            tone: AeroAlertTone.destructive,
            variant: AeroAlertVariant.inline,
            title: 'Card declined',
            description: 'Try another card or contact your bank.',
          ),
        ],
      ),
    );
  }
}
