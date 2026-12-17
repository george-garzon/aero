import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Toasts confirm an action without interrupting; swipe one up to dismiss it.
class ToastFeedbackDemo extends StatefulWidget {
  const ToastFeedbackDemo({super.key});

  @override
  State<ToastFeedbackDemo> createState() => _ToastFeedbackDemoState();
}

class _ToastFeedbackDemoState extends State<ToastFeedbackDemo> {
  String seat = '21F';

  void saveSeat() {
    final previous = seat;
    setState(() => seat = '14A');
    showAeroToast(
      context,
      'Seat 14A saved',
      description: 'Window, row 14.',
      icon: const Icon(Icons.check_circle_rounded),
      tone: AeroToastTone.success,
      actionLabel: 'Undo',
      onAction: () => setState(() => seat = previous),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-center',
        children: [
          AeroText('Your seat: $seat', className: 'text-lg font-semibold tabular-nums'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              AeroButton('Save seat 14A', onPressed: saveSeat),
              AeroButton(
                'Go offline',
                variant: AeroButtonVariant.secondary,
                onPressed: () => showAeroToast(
                  context,
                  'You are offline',
                  description: 'Changes sync when you reconnect.',
                  icon: const Icon(Icons.wifi_off_rounded),
                  tone: AeroToastTone.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
