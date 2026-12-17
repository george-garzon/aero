import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Baggage questions on a card. One answer is open at a time; tap again
/// mid-flight and it reverses from where it is.
class AccordionFaqDemo extends StatefulWidget {
  const AccordionFaqDemo({super.key});

  @override
  State<AccordionFaqDemo> createState() => _AccordionFaqDemoState();
}

class _AccordionFaqDemoState extends State<AccordionFaqDemo> {
  Set<String> open = {'bags'};

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroAccordion<String>(
        value: open,
        onChanged: (v) => setState(() => open = v),
        className: 'bg-surface rounded-2xl px-4',
        items: const [
          AeroAccordionItem(
            value: 'bags',
            title: 'How many bags can I bring?',
            child: Text('One cabin bag up to 10 kg and one personal item that fits under the seat.'),
          ),
          AeroAccordionItem(
            value: 'seat',
            title: 'Can I change my seat?',
            subtitle: 'Free on flexible fares',
            child: Text('Yes, until check-in closes 45 minutes before departure.'),
          ),
          AeroAccordionItem(
            value: 'pets',
            title: 'Can my pet fly with me?',
            child: Text('Cats and small dogs up to 8 kg, in a soft carrier, on most routes.'),
          ),
          AeroAccordionItem(
            value: 'wifi',
            title: 'Is there Wi-Fi on board?',
            subtitle: 'Coming soon',
            enabled: false,
            child: Text('Not yet.'),
          ),
        ],
      ),
    );
  }
}
