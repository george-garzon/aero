import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A bar, a ring, checkout steps and a storage meter, driven by one button.
class ProgressVariantsDemo extends StatefulWidget {
  const ProgressVariantsDemo({super.key});

  @override
  State<ProgressVariantsDemo> createState() => _ProgressVariantsDemoState();
}

class _ProgressVariantsDemoState extends State<ProgressVariantsDemo> {
  int step = 1;

  double get upload => step / 4;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4',
        children: [
          const AeroText('Uploading photos', className: 'text-sm font-medium'),
          AeroProgress(value: upload, semanticLabel: 'Uploading photos'),
          Row(
            spacing: 16,
            children: [
              AeroProgressRing(
                value: upload,
                semanticLabel: 'Upload',
                child: AeroText('${(upload * 100).round()}%', className: 'text-xs font-semibold tabular-nums'),
              ),
              const AeroProgressRing(semanticLabel: 'Syncing', size: AeroProgressSize.sm),
              Expanded(
                child: AeroSegmentedProgress(count: 4, value: step, semanticLabel: 'Checkout'),
              ),
            ],
          ),
          AeroMeter(
            value: 2.0 + step * 1.8,
            max: 10,
            semanticLabel: 'Storage used',
            valueLabel: '${(2.0 + step * 1.8).toStringAsFixed(1)} of 10 GB',
          ),
          AeroButton(
            step < 4 ? 'Next step' : 'Start over',
            variant: AeroButtonVariant.secondary,
            onPressed: () => setState(() => step = step < 4 ? step + 1 : 0),
          ),
        ],
      ),
    );
  }
}
