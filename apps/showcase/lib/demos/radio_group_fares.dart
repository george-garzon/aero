import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Fare classes as cards with prices, and a plain list for seat preference.
class RadioGroupFaresDemo extends StatefulWidget {
  const RadioGroupFaresDemo({super.key});

  @override
  State<RadioGroupFaresDemo> createState() => _RadioGroupFaresDemoState();
}

class _RadioGroupFaresDemoState extends State<RadioGroupFaresDemo> {
  String fare = 'economy';
  String? seat;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-5 items-stretch',
        children: [
          AeroRadioGroup<String>(
            value: fare,
            onChanged: (v) => setState(() => fare = v),
            variant: AeroRadioVariant.card,
            semanticLabel: 'Fare class',
            options: const [
              AeroRadioOption(
                value: 'economy',
                label: 'Economy',
                description: 'Carry-on and a seat.',
                trailing: Text('€412'),
              ),
              AeroRadioOption(
                value: 'flex',
                label: 'Economy Flex',
                description: 'Free changes, checked bag.',
                trailing: Text('€486'),
              ),
              AeroRadioOption(
                value: 'business',
                label: 'Business',
                description: 'Sold out on this flight.',
                trailing: Text('€1,240'),
                enabled: false,
              ),
            ],
          ),
          AeroBox(
            className: 'gap-1 items-stretch',
            children: [
              const AeroText('Seat preference', className: 'text-sm font-medium text-muted'),
              AeroRadioGroup<String>(
                value: seat,
                onChanged: (v) => setState(() => seat = v),
                semanticLabel: 'Seat preference',
                options: const [
                  AeroRadioOption(value: 'window', label: 'Window'),
                  AeroRadioOption(value: 'aisle', label: 'Aisle'),
                  AeroRadioOption(value: 'any', label: 'No preference'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
