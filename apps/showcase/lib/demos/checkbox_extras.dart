import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Trip extras: each row is one target; "All extras" is mixed while only some
/// are picked; the total counts to its new value.
class CheckboxExtrasDemo extends StatefulWidget {
  const CheckboxExtrasDemo({super.key});

  @override
  State<CheckboxExtrasDemo> createState() => _CheckboxExtrasDemoState();
}

class _CheckboxExtrasDemoState extends State<CheckboxExtrasDemo> {
  static const extras = [
    ('Checked bag', '23 kg, added to every leg.', 45),
    ('Travel insurance', 'Cancellation and lost luggage.', 29),
    ('Lounge access', 'Doha, during the layover.', 38),
  ];
  final picked = <int>{0};

  @override
  Widget build(BuildContext context) {
    final total = 812 + picked.fold<int>(0, (sum, i) => sum + extras[i].$3);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-2',
        children: [
          AeroCheckbox(
            tristate: true,
            value: picked.isEmpty ? false : (picked.length == extras.length ? true : null),
            label: 'All extras',
            onChanged: (all) => setState(() => all ? picked.addAll([for (var i = 0; i < extras.length; i++) i]) : picked.clear()),
          ),
          const AeroBox(className: 'h-px w-full bg-border'),
          for (var i = 0; i < extras.length; i++)
            AeroCheckbox(
              value: picked.contains(i),
              label: '${extras[i].$1} · €${extras[i].$3}',
              description: extras[i].$2,
              onChanged: (v) => setState(() => v ? picked.add(i) : picked.remove(i)),
            ),
          const AeroBox(className: 'h-px w-full bg-border mt-1'),
          AeroBox(
            className: 'row items-baseline justify-between pt-2',
            children: [
              const AeroText('Total', className: 'text-muted'),
              AeroAnimatedNumber(
                value: total,
                format: (v) => '€${AeroAnimatedNumber.groupDigits(v)}',
                style: AeroStyle.parse('text-2xl font-bold').textStyle(AeroTheme.of(context)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
