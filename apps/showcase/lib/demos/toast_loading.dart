import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A loading toast that turns into success or an error when its request
/// finishes. Every third save fails, to show the error.
class ToastLoadingDemo extends StatefulWidget {
  const ToastLoadingDemo({super.key});

  @override
  State<ToastLoadingDemo> createState() => _ToastLoadingDemoState();
}

class _ToastLoadingDemoState extends State<ToastLoadingDemo> {
  int saves = 0;

  Future<String> saveTrip() async {
    await Future<void>.delayed(const Duration(milliseconds: 1600)); // Simulated request.
    saves++;
    if (saves % 3 == 0) throw StateError('offline');
    return 'Kyoto';
  }

  @override
  Widget build(BuildContext context) {
    return AeroButton(
      'Save trip',
      onPressed: () => showAeroLoadingToast<String>(
        context,
        saveTrip(),
        loading: 'Saving trip…',
        success: (city) => 'Trip to $city saved',
        successDescription: (_) => 'Synced to your other devices.',
        error: (_) => 'Could not save the trip',
        errorDescription: (_) => 'Check your connection and try again.',
      ),
    );
  }
}
