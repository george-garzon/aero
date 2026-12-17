import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A confirmation before an action that cannot be undone.
class DialogConfirmDemo extends StatefulWidget {
  const DialogConfirmDemo({super.key});

  @override
  State<DialogConfirmDemo> createState() => _DialogConfirmDemoState();
}

class _DialogConfirmDemoState extends State<DialogConfirmDemo> {
  String status = 'Trip booked';

  Future<void> confirmCancel() async {
    final cancel = await showAeroDialog<bool>(
      context: context,
      title: 'Cancel this trip?',
      message: 'Your seats are released and the fare is refunded in 5–7 days.',
      actions: const [
        AeroDialogAction('Keep trip', value: false),
        AeroDialogAction('Cancel trip', value: true, variant: AeroButtonVariant.destructive),
      ],
    );
    if (cancel == true && mounted) setState(() => status = 'Trip cancelled');
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-center',
        children: [
          AeroText(status, className: 'text-lg font-semibold'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              AeroButton('Cancel trip', variant: AeroButtonVariant.destructive, onPressed: confirmCancel),
              AeroButton('Rebook', variant: AeroButtonVariant.secondary, onPressed: () => setState(() => status = 'Trip booked')),
            ],
          ),
        ],
      ),
    );
  }
}
