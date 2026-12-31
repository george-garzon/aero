import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A strength session: edit a number, check a set off, add one, or swipe a
/// row toward its start to remove it.
class EntryTableSetsDemo extends StatefulWidget {
  const EntryTableSetsDemo({super.key});

  @override
  State<EntryTableSetsDemo> createState() => _EntryTableSetsDemoState();
}

class _EntryTableSetsDemoState extends State<EntryTableSetsDemo> {
  int nextId = 5;
  List<AeroEntryRow> rows = const [
    AeroEntryRow(id: 1, previous: '40 kg × 10', values: [42.5, 10], done: true),
    AeroEntryRow(id: 2, previous: '40 kg × 10', values: [42.5, 10], done: true),
    AeroEntryRow(id: 3, previous: '40 kg × 8', values: [42.5, 8]),
    AeroEntryRow(id: 4, previous: '40 kg × 8', values: [42.5, 8]),
  ];

  void add() {
    // A new set starts from the last one's numbers.
    final values = rows.isEmpty ? const <num?>[null, null] : rows.last.values;
    setState(() => rows = [...rows, AeroEntryRow(id: nextId++, values: values)]);
  }

  @override
  Widget build(BuildContext context) {
    final done = rows.where((r) => r.done).length;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroCard(
        className: 'p-3',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AeroBox(
              className: 'px-2 pt-1 pb-2',
              children: [
                const AeroText('Goblet squat', className: 'text-lg font-semibold'),
                AeroText('$done of ${rows.length} sets done', className: 'text-sm text-muted'),
              ],
            ),
            AeroEntryTable(
              semanticLabel: 'Goblet squat sets',
              columns: const [
                AeroEntryColumn(label: 'kg', decimals: 1, min: 0, max: 500),
                AeroEntryColumn(label: 'Reps', min: 0, max: 100),
              ],
              rows: rows,
              onChanged: (i, row) => setState(() => rows = [...rows]..[i] = row),
              onAdd: add,
              onRemove: (i) => setState(() => rows = [...rows]..removeAt(i)),
            ),
          ],
        ),
      ),
    );
  }
}
