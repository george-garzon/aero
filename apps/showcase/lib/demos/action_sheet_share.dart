import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A share sheet with a destructive choice and a separate Cancel.
class ActionSheetShareDemo extends StatefulWidget {
  const ActionSheetShareDemo({super.key});

  @override
  State<ActionSheetShareDemo> createState() => _ActionSheetShareDemoState();
}

class _ActionSheetShareDemoState extends State<ActionSheetShareDemo> {
  String result = 'Not shared yet';

  Future<void> share() async {
    final choice = await showAeroActionSheet<String>(
      context: context,
      title: 'Share itinerary',
      message: 'Lisbon → Tokyo · 12–26 March',
      actions: const [
        AeroDialogAction('Copy link', value: 'Link copied'),
        AeroDialogAction('Send to travel companion', value: 'Sent to Ana'),
        AeroDialogAction('Stop sharing', value: 'Sharing stopped', variant: AeroButtonVariant.destructive),
      ],
      cancel: const AeroDialogAction('Cancel'),
    );
    if (choice != null) setState(() => result = choice);
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3 items-center',
        children: [
          AeroButton('Share itinerary', onPressed: share),
          AeroText(result, className: 'text-sm text-muted'),
        ],
      ),
    );
  }
}
