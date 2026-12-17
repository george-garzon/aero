import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A passenger picker. Hold + or − to step faster; the total follows.
class StepperPassengersDemo extends StatefulWidget {
  const StepperPassengersDemo({super.key});

  @override
  State<StepperPassengersDemo> createState() => _StepperPassengersDemoState();
}

class _StepperPassengersDemoState extends State<StepperPassengersDemo> {
  double adults = 2;
  double children = 0;
  double infants = 0;
  double nights = 3;

  @override
  Widget build(BuildContext context) {
    final travellers = (adults + children + infants).round();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-stretch',
        children: [
          AeroCard(
            variant: AeroCardVariant.outlined,
            className: 'p-0',
            child: AeroBox(
              className: 'items-stretch',
              children: [
                _Row(
                  title: 'Adults',
                  subtitle: '12 years and over',
                  child: AeroStepper(
                    value: adults,
                    min: 1,
                    max: 9,
                    semanticLabel: 'Adults',
                    onChanged: (v) => setState(() {
                      adults = v;
                      infants = infants.clamp(0, v);
                    }),
                  ),
                ),
                const AeroBox(className: 'h-px w-full bg-border ms-4'),
                _Row(
                  title: 'Children',
                  subtitle: '2 to 11 years',
                  child: AeroStepper(
                    value: children,
                    max: 8,
                    semanticLabel: 'Children',
                    onChanged: (v) => setState(() => children = v),
                  ),
                ),
                const AeroBox(className: 'h-px w-full bg-border ms-4'),
                _Row(
                  title: 'Infants',
                  subtitle: 'One per adult, on a lap',
                  child: AeroStepper(
                    value: infants,
                    max: adults,
                    semanticLabel: 'Infants',
                    onChanged: (v) => setState(() => infants = v),
                  ),
                ),
              ],
            ),
          ),
          AeroBox(
            className: 'row items-center justify-between gap-3 px-1',
            children: [
              AeroText(
                '$travellers ${travellers == 1 ? 'traveller' : 'travellers'}',
                className: 'flex-1 text-muted',
              ),
              AeroStepper(
                value: nights,
                min: 1,
                max: 30,
                variant: AeroStepperVariant.filled,
                size: AeroStepperSize.sm,
                format: (v) => '${v.round()} ${v == 1 ? 'night' : 'nights'}',
                semanticLabel: 'Nights',
                onChanged: (v) => setState(() => nights = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'row items-center gap-3 ps-4 pe-2 py-2',
      children: [
        AeroBox(
          className: 'flex-1 gap-0.5',
          children: [
            AeroText(title, className: 'font-medium'),
            AeroText(subtitle, className: 'text-sm text-muted'),
          ],
        ),
        child,
      ],
    );
  }
}
