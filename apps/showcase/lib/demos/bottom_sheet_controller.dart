import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A filter sheet with a pinned header and footer, driven by a controller:
/// "More" expands it, "Apply" closes it with a value.
class BottomSheetControllerDemo extends StatefulWidget {
  const BottomSheetControllerDemo({super.key});

  @override
  State<BottomSheetControllerDemo> createState() => _BottomSheetControllerDemoState();
}

class _BottomSheetControllerDemoState extends State<BottomSheetControllerDemo> {
  final sheet = AeroSheetController();
  Set<String> applied = {};

  @override
  void dispose() {
    sheet.dispose();
    super.dispose();
  }

  Future<void> openFilters() async {
    final picked = {...applied};
    final result = await showAeroSheet<Set<String>>(
      context: context,
      controller: sheet,
      semanticLabel: 'Filters',
      detents: const [AeroSheetDetent.medium, AeroSheetDetent.large],
      header: (context) => AeroBox(
        className: 'row items-center justify-between px-5 pb-2',
        children: [
          const AeroText('Filters', className: 'text-xl font-semibold'),
          ListenableBuilder(
            listenable: sheet,
            builder: (context, _) => AeroButton(
              sheet.detent == 0 ? 'More' : 'Less',
              variant: AeroButtonVariant.ghost,
              size: AeroButtonSize.sm,
              onPressed: sheet.detent == 0 ? sheet.expand : sheet.collapse,
            ),
          ),
        ],
      ),
      footer: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: AeroButton('Apply', expand: true, onPressed: () => AeroSheetController.of(context).close(picked)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          children: [
            for (final f in _filters)
              AeroCheckbox(
                value: picked.contains(f),
                label: f,
                onChanged: (v) => setSheet(() => v ? picked.add(f) : picked.remove(f)),
              ),
          ],
        ),
      ),
    );
    if (result != null) setState(() => applied = result);
  }

  static const _filters = [
    'Direct flights only', 'Window seat', 'Checked bag included', 'Free cancellation', 'Lounge access',
    'Wi-Fi on board', 'Morning departure', 'Evening arrival', 'Extra legroom', 'Refundable fare',
  ];

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'gap-3 items-center',
      children: [
        AeroText(applied.isEmpty ? 'No filters' : '${applied.length} filters applied', className: 'text-sm text-muted'),
        AeroButton('Filters', onPressed: openFilters),
      ],
    );
  }
}
