import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Icon-only buttons with tooltips: long-press on touch, hover or Tab on desktop.
class TooltipToolbarDemo extends StatelessWidget {
  const TooltipToolbarDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-center',
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              AeroTooltip(
                message: 'Add to trip',
                child: AeroIconButton(icon: const Icon(Icons.add_rounded), semanticLabel: 'Add', onPressed: () {}),
              ),
              AeroTooltip(
                message: 'Save for later',
                child: AeroIconButton(
                  icon: const Icon(Icons.bookmark_border_rounded),
                  semanticLabel: 'Save',
                  onPressed: () {},
                ),
              ),
              AeroTooltip(
                message: 'Share itinerary',
                glass: true,
                placement: AeroPlacement.below,
                child: AeroIconButton(
                  icon: const Icon(Icons.ios_share_rounded),
                  semanticLabel: 'Share',
                  onPressed: () {},
                ),
              ),
            ],
          ),
          const AeroText('Long-press, hover or Tab to a button.', className: 'text-sm text-muted text-center'),
        ],
      ),
    );
  }
}
