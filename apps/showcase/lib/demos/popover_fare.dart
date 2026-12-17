import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A popover with a fare breakdown, opened from the button that triggers it.
class PopoverFareDemo extends StatelessWidget {
  const PopoverFareDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3 items-center',
        children: [
          const AeroText('Lisbon to Tokyo · €684', className: 'text-lg font-semibold tabular-nums'),
          Builder(
            builder: (trigger) => AeroButton(
              'Fare details',
              variant: AeroButtonVariant.secondary,
              onPressed: () => showAeroPopover<void>(
                context: trigger,
                semanticLabel: 'Fare details',
                builder: (context) => const _FareBreakdown(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FareBreakdown extends StatelessWidget {
  const _FareBreakdown();

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String amount, {bool total = false}) => Row(
      children: [
        Expanded(child: AeroText(label, className: total ? 'font-semibold' : 'text-muted')),
        AeroText(amount, className: total ? 'font-semibold tabular-nums' : 'tabular-nums'),
      ],
    );
    return AeroBox(
      className: 'gap-2',
      children: [
        row('Base fare', '€512'),
        row('Taxes and fees', '€142'),
        row('Seat 14A', '€30'),
        const SizedBox(
          height: 1,
          width: double.infinity,
          child: AeroBox(className: 'bg-border'),
        ),
        row('Total', '€684', total: true),
      ],
    );
  }
}
