import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A sheet with two detents. Drag it up, flick it down, or press Escape.
class BottomSheetBasicDemo extends StatefulWidget {
  const BottomSheetBasicDemo({super.key});

  @override
  State<BottomSheetBasicDemo> createState() => _BottomSheetBasicDemoState();
}

class _BottomSheetBasicDemoState extends State<BottomSheetBasicDemo> {
  String? seat;

  Future<void> pickSeat() async {
    final picked = await showAeroSheet<String>(
      context: context,
      detents: const [AeroSheetDetent.medium, AeroSheetDetent.large],
      semanticLabel: 'Choose a seat',
      builder: (context) => const SeatList(),
    );
    if (picked != null) setState(() => seat = picked);
  }

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-3 items-center',
      children: [
        AeroText(seat == null ? 'No seat chosen' : 'Seat $seat', className: 'text-sm text-muted'),
        AeroButton('Choose seat', onPressed: pickSeat),
      ],
    );
  }
}

class SeatList extends StatelessWidget {
  const SeatList({super.key});

  static const seats = ['12A', '12F', '14A', '14C', '17D', '21A', '21F', '23C', '26A', '28F'];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        const AeroText('Choose a seat', className: 'text-xl font-semibold pb-1'),
        const AeroText('Window seats are on the A and F side.', className: 'text-sm text-muted pb-4'),
        for (final s in seats)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AeroCard(
              variant: AeroCardVariant.filled,
              className: 'py-3 rounded-xl',
              onPressed: () => Navigator.of(context).pop(s),
              child: AeroBox(
                className: 'row justify-between items-center',
                children: [
                  AeroText('Seat $s', className: 'font-medium'),
                  AeroText(s.endsWith('A') || s.endsWith('F') ? 'Window' : 'Aisle', className: 'text-sm text-muted'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
