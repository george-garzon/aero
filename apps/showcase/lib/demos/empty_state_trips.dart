import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// No trips yet, with a way forward; toggle to the failed-load variant.
class EmptyStateTripsDemo extends StatefulWidget {
  const EmptyStateTripsDemo({super.key});

  @override
  State<EmptyStateTripsDemo> createState() => _EmptyStateTripsDemoState();
}

class _EmptyStateTripsDemoState extends State<EmptyStateTripsDemo> {
  bool failed = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: failed
          ? AeroEmptyState(
              key: const ValueKey('error'),
              variant: AeroEmptyStateVariant.error,
              icon: const Icon(Icons.cloud_off_rounded),
              title: 'Couldn’t load trips',
              description: 'Check your connection and try again.',
              action: AeroButton('Try again', onPressed: () => setState(() => failed = false)),
            )
          : AeroEmptyState(
              key: const ValueKey('empty'),
              variant: AeroEmptyStateVariant.card,
              icon: const Icon(Icons.luggage_rounded),
              title: 'No trips yet',
              description: 'Trips you book or import appear here.',
              action: AeroButton('Plan a trip', onPressed: () {}),
              secondaryAction: AeroButton(
                'Show the error state',
                variant: AeroButtonVariant.ghost,
                onPressed: () => setState(() => failed = true),
              ),
            ),
    );
  }
}
