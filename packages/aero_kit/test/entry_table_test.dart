import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show TextField;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _columns = [
  AeroEntryColumn(label: 'kg', decimals: 1, min: 0, max: 500),
  AeroEntryColumn(label: 'Reps', min: 0, max: 100),
];

List<AeroEntryRow> _rows() => const [
      AeroEntryRow(id: 'a', previous: '50 kg × 8', values: [50, 8], done: true),
      AeroEntryRow(id: 'b', previous: '50 kg × 8', values: [50, 8], done: true),
      AeroEntryRow(id: 'c', previous: '50 kg × 8', values: [50, 8]),
      AeroEntryRow(id: 'd', previous: '50 kg × 8', values: [50, 8]),
    ];

/// Owns the rows, as an app would.
class _Host extends StatefulWidget {
  const _Host({
    super.key,
    this.columns = _columns,
    required this.rows,
    this.accept = true,
    this.readOnly = false,
  });

  final List<AeroEntryColumn> columns;
  final List<AeroEntryRow> rows;
  final bool accept;
  final bool readOnly;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late List<AeroEntryRow> rows = [...widget.rows];
  final List<AeroEntryRow> log = [];
  int adds = 0;

  void set(List<AeroEntryRow> next) => setState(() => rows = next);

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 358,
        child: AeroCard(
          className: 'p-3',
          child: AeroEntryTable(
            semanticLabel: 'Sets',
            columns: widget.columns,
            rows: rows,
            onChanged: widget.readOnly
                ? null
                : (i, row) {
                    log.add(row);
                    if (widget.accept) set([...rows]..[i] = row);
                  },
            onAdd: () => setState(() => adds++),
            onRemove: (i) => set([...rows]..removeAt(i)),
          ),
        ),
      );
}

void main() {
  final key = GlobalKey<_HostState>();
  _HostState host() => key.currentState!;
  AeroThemeData logbook([Brightness b = Brightness.light]) =>
      AeroThemeData.logbook(brightness: b, platform: TargetPlatform.iOS);

  Widget app({List<AeroEntryColumn> columns = _columns, bool accept = true, bool reduce = false, bool readOnly = false}) =>
      harness(
        _Host(key: key, columns: columns, rows: _rows(), accept: accept, readOnly: readOnly),
        theme: logbook(),
        systemReduceMotion: reduce,
      );

  Finder field(int row, int column) => find.byType(TextField).at(row * 2 + column);
  TextEditingController text(WidgetTester t, int row, int column) => t.widget<TextField>(field(row, column)).controller!;
  Finder check(String label) => find.byWidgetPredicate((w) => w is AeroPressable && w.semanticLabel == label);
  Future<void> tapField(WidgetTester t, int row, int column) async {
    await t.tapAt(t.getCenter(field(row, column)));
    await t.pump();
  }

  testWidgets('tapping a field selects its number; next walks the cells and commits', (tester) async {
    await tester.pumpWidget(app());
    await tapField(tester, 2, 0);
    expect(text(tester, 2, 0).selection, const TextSelection(baseOffset: 0, extentOffset: 2));

    tester.testTextInput.enterText('52,5');
    expect(host().log, isEmpty, reason: 'not on every keystroke');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(host().rows[2].values, [52.5, 8]);
    expect(text(tester, 2, 0).text, '52.5');
    expect(tester.widget<TextField>(field(2, 1)).focusNode!.hasFocus, isTrue);
    expect(text(tester, 2, 1).selection.extentOffset, 1);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(tester.widget<TextField>(field(3, 0)).focusNode!.hasFocus, isTrue, reason: 'skips the check');
    await tapField(tester, 3, 1);
    expect(tester.widget<TextField>(field(3, 1)).textInputAction, TextInputAction.done);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(tester.widget<TextField>(field(3, 1)).focusNode!.hasFocus, isFalse);
    expect(host().log, hasLength(1), reason: 'unchanged numbers are not reported');
  });

  testWidgets('commits on blur, clamps, clears and rejects what is not a number', (tester) async {
    await tester.pumpWidget(app());
    Future<void> type(int column, String s) async {
      await tapField(tester, 2, column);
      tester.testTextInput.enterText(s);
      await tester.pump();
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await tester.pump();
    }

    await type(0, '900');
    expect(host().rows[2].values.first, 500);
    expect(text(tester, 2, 0).text, '500');
    await type(0, '');
    expect(host().rows[2].values.first, isNull);
    await type(0, '.');
    expect(host().rows[2].values.first, isNull);
    expect(text(tester, 2, 0).text, '');
    await type(0, '1.234,5 kg');
    expect(host().rows[2].values.first, 500);
    await type(0, '٤٢٫٥');
    expect(host().rows[2].values.first, 42.5);
    await type(1, '1,2');
    expect(host().rows[2].values.last, isA<int>());
  });

  testWidgets('checking a row keeps the number still being typed', (tester) async {
    await tester.pumpWidget(app());
    await tapField(tester, 2, 0);
    tester.testTextInput.enterText('60');
    // No pump: the blur and the check land in the same frame.
    await tester.tap(check('Set 3'));
    await tester.pumpAndSettle();
    expect(host().rows[2], const AeroEntryRow(id: 'c', previous: '50 kg × 8', values: [60, 8], done: true));
  });

  testWidgets('outside changes update cells, but not the one being edited', (tester) async {
    await tester.pumpWidget(app());
    await tapField(tester, 2, 0);
    host().set([for (final r in _rows()) r.copyWith(values: const [70, 9])]);
    await tester.pump();
    expect(text(tester, 2, 0).text, '50');
    expect(text(tester, 2, 1).text, '9');
    expect(text(tester, 3, 0).text, '70');
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pump();
    await tester.pump();
    expect(text(tester, 2, 0).text, '70', reason: 'an untouched field takes the new value');
    expect(host().log, isEmpty);
  });

  testWidgets('an empty field keeps its state when it gains focus', (tester) async {
    await tester.pumpWidget(app());
    host().set([for (final r in _rows()) r.copyWith(values: const [null, null])]);
    await tester.pump();
    final before = tester.state(field(2, 0));
    await tapField(tester, 2, 0);
    expect(tester.state(field(2, 0)), same(before));
  });

  testWidgets('a refused change falls back to the parent value', (tester) async {
    await tester.pumpWidget(app(accept: false));
    await tapField(tester, 2, 0);
    tester.testTextInput.enterText('60');
    FocusManager.instance.primaryFocus!.unfocus();
    await tester.pump();
    await tester.pump();
    expect(host().log.single.values, [60, 8]);
    expect(text(tester, 2, 0).text, '50');
  });

  Color checkColor(WidgetTester tester, String label) => (tester
          .widgetList<DecoratedBox>(find.descendant(of: check(label), matching: find.byType(DecoratedBox)))
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.color != null))
      .color!;

  testWidgets('the check springs, can be turned back midway, and lands exactly', (tester) async {
    await tester.pumpWidget(app());
    final c = logbook().colors;
    await tester.tap(check('Set 3'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 40));
    final mid = checkColor(tester, 'Set 3');
    expect(mid, isNot(c.subtle));
    expect(mid, isNot(c.success));
    await tester.tap(check('Set 3'));
    await tester.pumpAndSettle();
    expect(host().rows[2].done, isFalse);
    expect(checkColor(tester, 'Set 3'), c.subtle);
  });

  testWidgets('reduced motion checks and removes without animating', (tester) async {
    await tester.pumpWidget(app(reduce: true));
    await tester.tap(check('Set 3'));
    await tester.pump();
    expect(checkColor(tester, 'Set 3'), logbook().colors.success);
    await tester.drag(find.text('4'), const Offset(-70, 0));
    await tester.pump();
    expect(tester.getSize(check('Remove, Set 4')).width, 82);
  });

  testWidgets('swiping reveals remove; a tap elsewhere closes; a long swipe removes', (tester) async {
    await tester.pumpWidget(app());
    final remove = check('Remove, Set 3');
    // From a number field, too: fields only take drags while being edited.
    await tester.dragFrom(tester.getCenter(field(2, 0)), const Offset(-100, 0));
    await tester.pumpAndSettle();
    expect(remove, findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(remove, findsNothing);

    await tester.drag(find.text('3'), const Offset(-100, 0));
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(host().rows.map((r) => r.id), ['a', 'b', 'd']);

    await tester.dragFrom(tester.getCenter(field(0, 1)), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(host().rows.map((r) => r.id), ['b', 'd']);
  });

  testWidgets('swipes toward the start edge in RTL', (tester) async {
    await tester.pumpWidget(harness(
      Directionality(textDirection: TextDirection.rtl, child: _Host(key: key, rows: _rows())),
      theme: logbook(),
    ));
    expect(tester.getCenter(check('Set 1')).dx, lessThan(tester.getCenter(find.text('1')).dx));
    await tester.drag(find.text('3'), const Offset(100, 0));
    await tester.pumpAndSettle();
    expect(check('Remove, Set 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard: tab reaches fields and checks, space checks, delete removes', (tester) async {
    await tester.pumpWidget(app());
    await tapField(tester, 2, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(host().rows[2].done, isTrue);
    // The ring is drawn around the 40 px button.
    final ring = find.descendant(
      of: check('Set 3'),
      matching: find.byWidgetPredicate((w) =>
          w is DecoratedBox && w.position == DecorationPosition.foreground && (w.decoration as BoxDecoration).border != null),
    );
    expect(tester.getSize(ring), const Size(40, 40));
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(host().rows.map((r) => r.id), ['a', 'b', 'd']);
  });

  testWidgets('semantics: labelled fields, checked state, remove action', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app());
    expect(
      tester.getSemantics(field(1, 0)),
      isSemantics(label: 'Set 2, kg', value: '50', isTextField: true, isEnabled: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(check('Set 2')),
      isSemantics(label: 'Set 2', isButton: true, hasCheckedState: true, isChecked: true, hasTapAction: true),
    );
    expect(tester.getSemantics(check('Set 3')), isSemantics(hasCheckedState: true, isChecked: false));
    expect(find.bySemanticsLabel('Set 2, Previous: 50 kg × 8'), findsOneWidget);
    final node = tester.getSemantics(find.bySemanticsLabel('Set 2, Previous: 50 kg × 8'));
    final id = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Remove'));
    expect(node.getSemanticsData().customSemanticsActionIds, contains(id));
    tester.binding.performSemanticsAction(SemanticsActionEvent(
      type: SemanticsAction.customAction,
      viewId: tester.view.viewId,
      nodeId: node.id,
      arguments: id,
    ));
    await tester.pumpAndSettle();
    expect(host().rows.map((r) => r.id), ['a', 'c', 'd']);
    handle.dispose();
  });

  testWidgets('hit areas meet the touch target on both platforms', (tester) async {
    final handle = tester.ensureSemantics();
    for (final p in [TargetPlatform.iOS, TargetPlatform.android]) {
      await tester.pumpWidget(harness(_Host(rows: _rows()), theme: AeroThemeData.logbook(platform: p)));
      await tester.pumpAndSettle();
      final min = p == TargetPlatform.iOS ? 44.0 : 48.0;
      for (final f in [field(2, 0), check('Set 3'), check('Add set')]) {
        final size = tester.getSize(f);
        expect(size.width, greaterThanOrEqualTo(min));
        expect(size.height, greaterThanOrEqualTo(min));
      }
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    await tester.pumpWidget(const SizedBox());
    handle.dispose();
  });

  testWidgets('add bar and read-only', (tester) async {
    await tester.pumpWidget(app(readOnly: true));
    await tester.tap(check('Add set'));
    await tester.pumpAndSettle();
    expect(host().adds, 1);
    await tapField(tester, 2, 0);
    expect(tester.widget<TextField>(field(2, 0)).focusNode!.hasFocus, isFalse);
    expect(tester.widget<AeroPressable>(check('Set 3')).enabled, isFalse);
  });

  testWidgets('fits one to three columns, all presets, up to 1.5× text', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const three = [..._columns, AeroEntryColumn(label: 'Rest', unit: 'min', decimals: 1)];
    final themes = [
      logbook(),
      logbook(Brightness.dark),
      AeroThemeData.minimal(platform: TargetPlatform.android),
      AeroThemeData.native(platform: TargetPlatform.iOS),
    ];
    for (final theme in themes) {
      for (final scale in [1.0, 1.5]) {
        for (var n = 1; n <= 3; n++) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          final rows = [
            for (final r in _rows()) r.copyWith(values: [102.5, 12, 2.5].sublist(0, n)),
          ];
          await tester.pumpWidget(harness(
            _Host(key: ValueKey((theme.name, scale, n, theme.brightness)), columns: three.sublist(0, n), rows: rows),
            theme: theme,
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '${theme.name} ×$scale, $n columns');
        }
      }
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('className and style reach the container', (tester) async {
    await tester.pumpWidget(harness(
      SizedBox(
        width: 358,
        child: AeroEntryTable(
          columns: _columns,
          rows: _rows(),
          onChanged: (_, _) {},
          className: 'p-8',
          style: const AeroStyle(padding: AeroInsets.all(10)),
        ),
      ),
    ));
    final table = tester.getTopRight(find.byType(AeroEntryTable));
    expect(table.dx - tester.getTopRight(check('Set 1')).dx, 12);
  });
}
