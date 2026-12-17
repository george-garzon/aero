import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A full-screen dialog for a task that needs the whole screen. Save waits
/// for its (simulated) request, then closes with the new trip's name.
class DialogFullScreenDemo extends StatefulWidget {
  const DialogFullScreenDemo({super.key});

  @override
  State<DialogFullScreenDemo> createState() => _DialogFullScreenDemoState();
}

class _DialogFullScreenDemoState extends State<DialogFullScreenDemo> {
  String? trip;

  Future<void> newTrip() async {
    final name = TextEditingController();
    final created = await showAeroFullScreenDialog<String>(
      context: context,
      title: 'New trip',
      actionLabel: 'Save',
      onAction: () async {
        await Future<void>.delayed(const Duration(milliseconds: 900)); // Simulated: saved nowhere.
        return name.text.trim().isEmpty ? 'Untitled trip' : name.text.trim();
      },
      builder: (context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AeroInput(controller: name, label: 'Trip name', placeholder: 'Autumn in Kyoto', autofocus: true),
          const SizedBox(height: 16),
          const AeroInput(label: 'Notes', minLines: 4, maxLines: 10, placeholder: 'Ideas, links, reminders'),
        ],
      ),
    );
    name.dispose();
    if (created != null) setState(() => trip = created);
  }

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-3 items-center',
      children: [
        AeroText(trip == null ? 'No trips yet' : 'Created: $trip', className: 'text-sm text-muted'),
        AeroButton('New trip', onPressed: newTrip),
      ],
    );
  }
}
