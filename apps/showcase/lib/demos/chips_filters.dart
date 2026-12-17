import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart' show TextCapitalization;
import 'package:flutter/widgets.dart';

/// Filter chips on one scrolling line, a single-choice group, and a tag
/// field for the cities on a trip.
class ChipsFiltersDemo extends StatefulWidget {
  const ChipsFiltersDemo({super.key});

  @override
  State<ChipsFiltersDemo> createState() => _ChipsFiltersDemoState();
}

class _ChipsFiltersDemoState extends State<ChipsFiltersDemo> {
  Set<String> filters = {'nonstop'};
  Set<String> time = {'any'};
  List<String> cities = ['Lisbon', 'Porto'];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-5 items-stretch',
        children: [
          AeroChipGroup<String>(
            value: filters,
            onChanged: (v) => setState(() => filters = v),
            layout: AeroChipLayout.scroll,
            semanticLabel: 'Filters',
            options: const [
              AeroChipOption(value: 'nonstop', label: 'Nonstop'),
              AeroChipOption(value: 'bags', label: 'Bag included'),
              AeroChipOption(value: 'wifi', label: 'Wi-Fi'),
              AeroChipOption(value: 'refund', label: 'Refundable'),
              AeroChipOption(value: 'red-eye', label: 'No red-eyes'),
            ],
          ),
          AeroBox(
            className: 'gap-2',
            children: [
              const AeroText('Departure', className: 'text-sm font-medium text-muted'),
              AeroChipGroup<String>(
                value: time,
                onChanged: (v) => setState(() => time = v),
                multiple: false,
                variant: AeroChipVariant.soft,
                semanticLabel: 'Departure',
                options: const [
                  AeroChipOption(value: 'any', label: 'Any time'),
                  AeroChipOption(value: 'am', label: 'Morning'),
                  AeroChipOption(value: 'pm', label: 'Afternoon'),
                  AeroChipOption(value: 'eve', label: 'Evening'),
                ],
              ),
            ],
          ),
          AeroTagInput(
            label: 'Cities',
            tags: cities,
            placeholder: 'Add a city',
            helper: 'Press Enter or type a comma to add.',
            maxTags: 6,
            textCapitalization: TextCapitalization.words,
            onChanged: (v) => setState(() => cities = v),
          ),
        ],
      ),
    );
  }
}
