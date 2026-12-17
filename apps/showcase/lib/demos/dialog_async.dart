import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Alert tones, and an action that keeps the dialog open while it runs.
/// The second attempt to delete fails, to show the error and the shake.
class DialogAsyncDemo extends StatefulWidget {
  const DialogAsyncDemo({super.key});

  @override
  State<DialogAsyncDemo> createState() => _DialogAsyncDemoState();
}

class _DialogAsyncDemoState extends State<DialogAsyncDemo> {
  int attempts = 0;
  String status = 'Trip to Kyoto';

  Future<void> deleteTrip() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400)); // Simulated: nothing is deleted.
    attempts++;
    if (attempts.isEven) throw StateError('offline');
  }

  Future<void> confirmDelete() async {
    final deleted = await showAeroDialog<bool>(
      context: context,
      tone: AeroDialogTone.destructive,
      title: 'Delete this trip?',
      message: 'Bookings stay with the airline; your notes and plans are removed.',
      actions: [
        const AeroDialogAction('Keep', value: false),
        AeroDialogAction(
          'Delete',
          value: true,
          variant: AeroButtonVariant.destructive,
          errorMessage: 'Could not reach the server. Try again.',
          onPressed: deleteTrip,
        ),
      ],
    );
    if (deleted == true) setState(() => status = 'Trip deleted');
  }

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-3 items-center',
      children: [
        AeroText(status, className: 'text-sm text-muted'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            AeroButton(
              'Booked',
              variant: AeroButtonVariant.secondary,
              onPressed: () => showAeroDialog<void>(
                context: context,
                tone: AeroDialogTone.success,
                title: 'You are going to Kyoto',
                message: 'Confirmation TP-4KQ7 is in your inbox.',
                actions: const [AeroDialogAction('Done', variant: AeroButtonVariant.primary)],
              ),
            ),
            AeroButton(
              'Heads up',
              variant: AeroButtonVariant.secondary,
              onPressed: () => showAeroDialog<void>(
                context: context,
                tone: AeroDialogTone.warning,
                title: 'Short layover',
                message: 'You have 45 minutes in Doha. Keep your boarding pass handy.',
                actions: const [AeroDialogAction('Got it')],
              ),
            ),
            AeroButton('Delete trip', variant: AeroButtonVariant.outline, tone: AeroButtonTone.destructive, onPressed: confirmDelete),
          ],
        ),
      ],
    );
  }
}
