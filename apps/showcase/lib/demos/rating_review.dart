import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Rate a stay in half stars (tap or drag across), above a read-only
/// average that fills to the exact fraction.
class RatingReviewDemo extends StatefulWidget {
  const RatingReviewDemo({super.key});

  @override
  State<RatingReviewDemo> createState() => _RatingReviewDemoState();
}

class _RatingReviewDemoState extends State<RatingReviewDemo> {
  double stars = 0;

  static const words = ['Tap to rate', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-6 items-center',
        children: [
          AeroBox(
            className: 'gap-2 items-center',
            children: [
              const AeroText('How was Casa do Rio?', className: 'text-lg font-semibold'),
              AeroRating(
                value: stars,
                allowHalf: true,
                size: 36,
                semanticLabel: 'Your rating',
                onChanged: (v) => setState(() => stars = v),
              ),
              AeroText(words[stars.ceil()], className: 'text-sm text-muted'),
            ],
          ),
          const AeroBox(className: 'h-px w-full bg-border'),
          const AeroBox(
            className: 'row items-center gap-3 w-full',
            children: [
              AeroText('4.3', className: 'text-3xl font-bold tabular-nums'),
              AeroBox(
                className: 'flex-1 gap-0.5',
                children: [
                  AeroRating(value: 4.3, size: 18, spacing: 2, semanticLabel: 'Average rating'),
                  AeroText('From 1,284 reviews', className: 'text-sm text-muted'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
