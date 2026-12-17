import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A text area that grows with its text, with a live character count.
class InputNotesDemo extends StatelessWidget {
  const InputNotesDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: const AeroBox(
        className: 'gap-4',
        children: [
          AeroInput(
            label: 'Note for the host',
            placeholder: 'Arrival time, allergies, anything they should know.',
            helper: 'Shared when you book.',
            minLines: 3,
            maxLines: 8,
            maxLength: 280,
            showCounter: true,
            textCapitalization: TextCapitalization.sentences,
          ),
          AeroInput(label: 'Trip name', placeholder: 'Autumn in Kyoto', maxLength: 40, showCounter: true),
        ],
      ),
    );
  }
}
