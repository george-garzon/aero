import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A searchable country picker and a short cabin list, each in a sheet.
class SelectCountryDemo extends StatefulWidget {
  const SelectCountryDemo({super.key});

  @override
  State<SelectCountryDemo> createState() => _SelectCountryDemoState();
}

class _SelectCountryDemoState extends State<SelectCountryDemo> {
  String? country = 'pt';
  String? cabin;

  static const countries = [
    AeroSelectOption(value: 'ar', label: 'Argentina', description: 'South America'),
    AeroSelectOption(value: 'au', label: 'Australia', description: 'Oceania'),
    AeroSelectOption(value: 'ca', label: 'Canada', description: 'North America'),
    AeroSelectOption(value: 'ge', label: 'Georgia', description: 'Caucasus'),
    AeroSelectOption(value: 'is', label: 'Iceland', description: 'Europe'),
    AeroSelectOption(value: 'jp', label: 'Japan', description: 'Asia'),
    AeroSelectOption(value: 'ma', label: 'Morocco', description: 'Africa'),
    AeroSelectOption(value: 'mx', label: 'Mexico', description: 'North America'),
    AeroSelectOption(value: 'pt', label: 'Portugal', description: 'Europe'),
    AeroSelectOption(value: 'vn', label: 'Vietnam', description: 'Asia'),
  ];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-stretch',
        children: [
          AeroSelect<String>(
            label: 'Passport country',
            value: country,
            searchable: true,
            options: countries,
            helper: 'As printed on your passport.',
            onChanged: (v) => setState(() => country = v),
          ),
          AeroSelect<String>(
            label: 'Cabin',
            value: cabin,
            placeholder: 'Any cabin',
            variant: AeroInputVariant.filled,
            error: cabin == 'first' ? 'No first class on this route.' : null,
            options: const [
              AeroSelectOption(value: 'economy', label: 'Economy'),
              AeroSelectOption(value: 'premium', label: 'Premium economy'),
              AeroSelectOption(value: 'business', label: 'Business'),
              AeroSelectOption(value: 'first', label: 'First'),
            ],
            onChanged: (v) => setState(() => cabin = v),
          ),
        ],
      ),
    );
  }
}
