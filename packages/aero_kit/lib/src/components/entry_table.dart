// AeroEntryTable: numbered rows of number fields, each checked off when done.
//
// Installed by `aero add entry-table`. Yours to edit.
//
// The cells are Flutter TextFields, so selection, the text context menu and
// input methods behave as the platform expects. Needs an `AeroApp` (or
// `MaterialApp`) above it for text-editing localizations.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show InputBorder, InputDecoration, Material, MaterialType, TextField;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// One numeric column of an [AeroEntryTable].
@immutable
class AeroEntryColumn {
  const AeroEntryColumn({required this.label, this.decimals = 0, this.unit, this.min, this.max})
      : assert(decimals >= 0, 'decimals cannot be negative'),
        assert(min == null || max == null || min <= max, 'min must not be above max');

  /// Shown over the column and read with each of its fields.
  final String label;

  /// How many digits may follow the decimal point. 0 takes whole numbers only.
  final int decimals;

  /// Shown after [label] in a lighter weight, and read with it.
  final String? unit;

  /// Typed numbers are raised to this. A minus sign can only be typed when
  /// [min] is below zero.
  final num? min;

  /// Typed numbers are lowered to this.
  final num? max;

  String get _spoken => unit == null ? label : '$label, $unit';

  @override
  bool operator ==(Object other) =>
      other is AeroEntryColumn &&
      other.label == label &&
      other.decimals == decimals &&
      other.unit == unit &&
      other.min == min &&
      other.max == max;

  @override
  int get hashCode => Object.hash(label, decimals, unit, min, max);
}

/// One row of an [AeroEntryTable]. Immutable: change it with [copyWith].
@immutable
class AeroEntryRow {
  const AeroEntryRow({required this.id, this.previous, required this.values, this.done = false});

  /// Identifies the row when others are added or removed. Unique in the table.
  final Object id;

  /// What was entered last time ("50 kg × 8"), shown for reference.
  final String? previous;

  /// One number per column; `null` for an empty cell.
  final List<num?> values;
  final bool done;

  AeroEntryRow copyWith({Object? id, String? previous, List<num?>? values, bool? done}) => AeroEntryRow(
        id: id ?? this.id,
        previous: previous ?? this.previous,
        values: values ?? this.values,
        done: done ?? this.done,
      );

  num? _at(int column) => column < values.length ? values[column] : null;

  @override
  bool operator ==(Object other) =>
      other is AeroEntryRow &&
      other.id == id &&
      other.previous == previous &&
      other.done == done &&
      listEquals(other.values, values);

  @override
  int get hashCode => Object.hash(id, previous, done, Object.hashAll(values));
}

/// A log of numbered rows: what you did last time, a number field per column,
/// and a check that turns the row into one quiet band when it is done.
///
/// ```dart
/// AeroEntryTable(
///   columns: const [
///     AeroEntryColumn(label: 'kg', decimals: 1, min: 0),
///     AeroEntryColumn(label: 'Reps', min: 0, max: 100),
///   ],
///   rows: rows,
///   onChanged: (i, row) => setState(() => rows[i] = row),
///   onAdd: () => setState(() => rows.add(AeroEntryRow(id: nextId++, values: const [null, null]))),
///   onRemove: (i) => setState(() => rows.removeAt(i)),
/// )
/// ```
///
/// The parent owns [rows]; the table only reports changes. It draws no card
/// of its own: put it in an `AeroCard`. One to three columns fit a phone.
///
/// **Editing.** Focusing a field selects its number. A number is reported
/// when it is submitted or the field loses focus, not on every keystroke;
/// the keyboard's next key moves on to the next cell. Both `52.5` and `52,5`
/// are understood. New values from the parent show at once, except in the
/// field being edited.
///
/// **Removing.** With [onRemove], swiping a row toward its start reveals a
/// remove button, and swiping most of the way removes it. Keyboards remove a
/// row with Delete while its check has focus; screen readers have a custom
/// action.
///
/// **Space.** When the columns leave too little room, the previous column
/// shrinks and then hides; screen readers still hear it.
///
/// **Reduced motion.** Rows change state and settle at once, without springs.
class AeroEntryTable extends StatefulWidget {
  const AeroEntryTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.onChanged,
    this.onAdd,
    this.addLabel = 'Add set',
    this.indexLabel = 'Set',
    this.previousLabel = 'Previous',
    this.onRemove,
    this.removeLabel = 'Remove',
    this.haptic = AeroHaptic.light,
    this.semanticLabel,
    this.className,
    this.style,
  }) : assert(columns.length > 0, 'an entry table needs at least one column');

  final List<AeroEntryColumn> columns;
  final List<AeroEntryRow> rows;

  /// Called with the changed row when a number is committed or its check is
  /// pressed. `null` makes the table read-only.
  final void Function(int index, AeroEntryRow row)? onChanged;

  /// Shows the add bar under the rows.
  final VoidCallback? onAdd;
  final String addLabel;

  /// Heads the row numbers, and names rows for screen readers ("Set 2").
  final String indexLabel;

  /// Heads the previous column, which shows only if a row has a
  /// [AeroEntryRow.previous].
  final String previousLabel;

  /// Lets rows be removed. Remove the row at the index you are given.
  final ValueChanged<int>? onRemove;

  /// Text of the button a swipe reveals, and name of the screen-reader action.
  final String removeLabel;

  /// Played when a row is checked or unchecked.
  final AeroHaptic haptic;

  /// Names the whole table for screen readers.
  final String? semanticLabel;

  /// Utility classes for the table's container: padding, margin, background…
  final String? className;

  /// A typed style for the container, applied after [className].
  final AeroStyle? style;

  @override
  State<AeroEntryTable> createState() => _AeroEntryTableState();
}

class _AeroEntryTableState extends State<AeroEntryTable> {
  /// The mounted cells, by row id and column.
  final Map<(Object, int), _NumberCellState> _cells = {};

  /// Rows reported but not yet handed back by the parent, so two changes in
  /// one frame (a blur, then a check) build on each other.
  final Map<Object, AeroEntryRow> _pending = {};

  int _indexOf(Object id) => widget.rows.indexWhere((r) => r.id == id);

  void _update(Object id, AeroEntryRow Function(AeroEntryRow row) change) {
    final index = _indexOf(id);
    if (index < 0 || widget.onChanged == null) return;
    final row = change(_pending[id] ?? widget.rows[index]);
    _pending[id] = row;
    WidgetsBinding.instance.addPostFrameCallback((_) => _pending.remove(id));
    WidgetsBinding.instance.scheduleFrame();
    widget.onChanged!(index, row);
  }

  void _setValue(Object id, int column, num? value) => _update(id, (row) {
        final values = List<num?>.generate(math.max(widget.columns.length, row.values.length), row._at);
        values[column] = value;
        return row.copyWith(values: List.unmodifiable(values));
      });

  void _toggle(Object id) {
    // A number still being typed belongs to the row being checked.
    for (var c = 0; c < widget.columns.length; c++) {
      _cells[(id, c)]?.commit();
    }
    _update(id, (row) => row.copyWith(done: !row.done));
  }

  void _remove(Object id) {
    final index = _indexOf(id);
    if (index >= 0) widget.onRemove?.call(index);
  }

  bool _isLast(Object id, int column) =>
      column == widget.columns.length - 1 && widget.rows.isNotEmpty && widget.rows.last.id == id;

  void _next(Object id, int column) {
    final last = column == widget.columns.length - 1;
    final row = _indexOf(id) + (last ? 1 : 0);
    final next = row < widget.rows.length ? _cells[(widget.rows[row].id, last ? 0 : column + 1)] : null;
    if (next != null) {
      next.focus.requestFocus();
    } else {
      _cells[(id, column)]?.focus.unfocus();
    }
  }

  @override
  void didUpdateWidget(AeroEntryTable old) {
    super.didUpdateWidget(old);
    _pending.clear();
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.rows.map((r) => r.id).toSet().length == widget.rows.length,
      'AeroEntryTable rows need unique ids',
    );
    Widget table = LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0;
      final m = _Metrics.of(context, widget, width);
      return SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _Header(table: widget, metrics: m),
            for (final (i, row) in widget.rows.indexed)
              Padding(
                key: ValueKey(row.id),
                padding: EdgeInsets.only(top: i == 0 ? 0 : 3),
                child: _EntryRow(table: this, row: row, number: i + 1, metrics: m),
              ),
            if (widget.onAdd != null) ...[
              const SizedBox(height: 8),
              _AddBar(label: widget.addLabel, onPressed: widget.onAdd!, metrics: m),
            ],
          ],
        ),
      );
    });
    if (widget.className != null || widget.style != null) {
      table = buildAeroBox(
        context,
        resolveAeroStyle(context, className: widget.className, style: widget.style),
        child: table,
      );
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.semanticLabel,
      child: table,
    );
  }
}

// ── Layout ────────────────────────────────────────────────────────────────

/// Space around the 40 px fields inside their hit areas.
const double _gap = 4;

/// Column widths and text styles, shared by the header and every row.
class _Metrics {
  const _Metrics({
    required this.index,
    required this.previous,
    required this.cell,
    required this.check,
    required this.row,
    required this.numberStyle,
    required this.valueStyle,
    required this.previousStyle,
    required this.headerStyle,
    required this.valueLine,
  });

  static const double start = 4;
  static const double end = 2;

  final double index;

  /// Width of the previous column, or `null` when it is hidden.
  final double? previous;
  final double cell;
  final double check;
  final double row;
  final TextStyle numberStyle;
  final TextStyle valueStyle;
  final TextStyle previousStyle;
  final TextStyle headerStyle;

  /// Height of one line of [valueStyle], text scaling included.
  final double valueLine;

  static _Metrics of(BuildContext context, AeroEntryTable table, double width) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final type = theme.typography;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    const figures = [FontFeature.tabularFigures()];

    final number = type
        .textStyle(color: c.muted, size: AeroTextSize.sm)
        .copyWith(fontWeight: FontWeight.w600, fontFeatures: figures);
    var previous = type.textStyle(color: c.muted, size: AeroTextSize.sm).copyWith(fontFeatures: figures);
    final header = type.textStyle(color: c.muted, size: AeroTextSize.xs).copyWith(fontWeight: FontWeight.w600);
    var value = type
        .textStyle(color: c.foreground)
        .copyWith(fontSize: type.metrics(AeroTextSize.base).fontSize + 1, height: 1.25, fontWeight: FontWeight.w600, fontFeatures: figures);

    final painter = TextPainter(textDirection: direction, textScaler: scaler, maxLines: 1);
    double measure(Iterable<String> texts, TextStyle style) {
      var widest = 0.0;
      for (final t in texts) {
        painter
          ..text = TextSpan(text: t, style: style)
          ..layout();
        widest = math.max(widest, painter.width);
      }
      return widest.ceilToDouble();
    }

    final index = math
        .max(measure([table.indexLabel], header), measure(['${table.rows.length}'], number))
        .clamp(26.0, 64.0) +
        6;
    final check = math.max(48.0, theme.minTouchTarget);
    final n = table.columns.length;
    final room = math.max(0.0, width - start - end - index - check);

    final widestValue = measure([
      for (final row in table.rows)
        for (var i = 0; i < n; i++) _format(row._at(i), table.columns[i].decimals),
    ], value);
    final widestHeader = measure([
      for (final col in table.columns) [col.label, ?col.unit].join(' '),
    ], header);
    final roomy = math.max(62.0, math.max(widestValue + 20, math.min(widestHeader, 90) + 4) + 2 * _gap);
    final tight = math.max(56.0, widestValue + 12 + 2 * _gap);

    var cell = roomy;
    double? previousWidth;
    final previousTexts = [for (final row in table.rows) ?row.previous];
    if (previousTexts.isNotEmpty) {
      const lead = 8.0;
      final need = measure(previousTexts, previous) + lead;
      // Long notes may end in an ellipsis, but only once a useful part shows.
      final least = math.min(need * 0.8, 72 * scaler.scale(14) / 14);
      if (room - n * cell < need) cell = math.min(roomy, math.max(tight, (room - need) / n));
      final left = room - n * cell;
      if (left >= least) {
        previousWidth = left;
        final fit = ((left - lead) / math.max(1, need - lead)).clamp(0.8, 1.0);
        previous = previous.copyWith(fontSize: previous.fontSize! * fit);
      }
    }
    if (previousWidth == null) {
      cell = math.min(room / n, math.max(roomy, 96));
      // The last resort, for three columns of large text: smaller numbers.
      final fit = ((cell - 2 * _gap - 11) / math.max(1, widestValue)).clamp(0.6, 1.0);
      value = value.copyWith(fontSize: value.fontSize! * fit);
    }

    painter
      ..text = TextSpan(text: '0', style: value)
      ..layout();
    final line = painter.height;
    painter.dispose();
    return _Metrics(
      index: index,
      previous: previousWidth,
      cell: cell,
      check: check,
      row: math.max(math.max(40, line + 10) + 2 * _gap, theme.minTouchTarget),
      numberStyle: number,
      valueStyle: value,
      previousStyle: previous,
      headerStyle: header,
      valueLine: line,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.table, required this.metrics});

  final AeroEntryTable table;
  final _Metrics metrics;

  @override
  Widget build(BuildContext context) {
    final m = metrics;
    Widget label(InlineSpan text, {AlignmentGeometry alignment = Alignment.center}) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: Text.rich(text, style: m.headerStyle, maxLines: 1),
        );
    // Every field is labelled with its row and column, so the header would
    // only be read twice.
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _Metrics.start, end: _Metrics.end, top: 4, bottom: 5),
        child: Row(
          children: [
            SizedBox(width: m.index, child: label(TextSpan(text: table.indexLabel))),
            if (m.previous == null)
              const Spacer()
            else
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4, end: 4),
                  child: label(TextSpan(text: table.previousLabel), alignment: AlignmentDirectional.centerStart),
                ),
              ),
            for (final column in table.columns)
              SizedBox(
                width: m.cell,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: label(TextSpan(text: column.label, children: [
                    if (column.unit != null)
                      TextSpan(text: ' ${column.unit}', style: const TextStyle(fontWeight: FontWeight.w400)),
                  ])),
                ),
              ),
            SizedBox(
              width: m.check,
              child: Center(
                child: CustomPaint(
                  size: const Size.square(12),
                  painter: _CheckPainter(color: m.headerStyle.color!, stroke: 1.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Row ───────────────────────────────────────────────────────────────────

class _EntryRow extends StatefulWidget {
  const _EntryRow({required this.table, required this.row, required this.number, required this.metrics});

  final _AeroEntryTableState table;
  final AeroEntryRow row;
  final int number;
  final _Metrics metrics;

  @override
  State<_EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends State<_EntryRow> with TickerProviderStateMixin {
  /// 0 open, 1 done.
  late final AnimationController _done =
      AnimationController.unbounded(vsync: this, value: widget.row.done ? 1 : 0);

  /// How far the row is swiped toward its start edge.
  late final AnimationController _swipe = AnimationController.unbounded(vsync: this, value: 0);

  bool _dragging = false;
  bool _armed = false;
  double _width = 0;

  AeroEntryTable get _table => widget.table.widget;
  bool get _removable => _table.onRemove != null;
  double get _dir => Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  @override
  void didUpdateWidget(_EntryRow old) {
    super.didUpdateWidget(old);
    if (old.row.done != widget.row.done) _spring(_done, widget.row.done ? 1 : 0, bouncy: true);
    if (!_removable && _swipe.value != 0) _settle(0);
  }

  @override
  void dispose() {
    _done.dispose();
    _swipe.dispose();
    super.dispose();
  }

  void _spring(AnimationController controller, double target, {double? velocity, bool bouncy = false}) {
    if (aeroReduceMotion(context)) {
      controller.value = target;
      return;
    }
    final motion = AeroTheme.of(context).motion;
    controller
        .springTo(target, bouncy ? motion.bouncy : motion.snappy, velocity: velocity ?? controller.velocity)
        .then((_) {
      if (mounted && !controller.isAnimating && !_dragging) controller.value = target;
    });
  }

  // Swipe to remove.

  double get _extent => math.max(88, AeroTheme.of(context).minTouchTarget + 8);

  void _settle(double target, {double? velocity}) {
    _armed = false;
    _spring(_swipe, target, velocity: velocity);
  }

  void _onDragStart(DragStartDetails d) {
    _swipe.stop();
    _dragging = true;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    _swipe.value = (_swipe.value - d.delta.dx * _dir).clamp(0.0, math.max(_extent, _width));
    final armed = _swipe.value > math.max(_extent * 1.4, _width * 0.6);
    if (armed && !_armed) aeroHaptic(context, AeroHaptic.medium);
    _armed = armed;
  }

  void _onDragEnd(DragEndDetails d) {
    if (!_dragging) return;
    _dragging = false;
    final velocity = -d.velocity.pixelsPerSecond.dx * _dir;
    if (_armed) {
      _remove();
      return;
    }
    final open = _swipe.value + velocity * 0.1 > _extent / 2;
    _settle(open ? _extent : 0, velocity: velocity);
  }

  void _remove() {
    // If the parent keeps the row, it slides back.
    _settle(0);
    widget.table._remove(widget.row.id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final m = widget.metrics;
    final row = widget.row;
    final name = '${_table.indexLabel} ${widget.number}';
    final radius = BorderRadius.circular(theme.radii.md + 2);
    final actions = _removable
        ? <CustomSemanticsAction, VoidCallback>{CustomSemanticsAction(label: _table.removeLabel): _remove}
        : null;

    Widget content = Row(
      children: [
        Expanded(
          child: Semantics(
            container: true,
            label: [name, if (row.previous != null) '${_table.previousLabel}: ${row.previous}'].join(', '),
            customSemanticsActions: actions,
            excludeSemantics: true,
            child: Row(
              children: [
                SizedBox(
                  width: m.index,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text('${widget.number}', style: m.numberStyle)),
                ),
                Expanded(
                  child: m.previous == null || row.previous == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(row.previous!, style: m.previousStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                ),
              ],
            ),
          ),
        ),
        for (final (i, column) in _table.columns.indexed)
          _NumberCell(
            key: ValueKey(i),
            table: widget.table,
            id: row.id,
            index: i,
            column: column,
            value: row._at(i),
            label: '$name, ${column._spoken}',
            done: _done,
            metrics: m,
          ),
        _CheckButton(
          label: name,
          checked: row.done,
          done: _done,
          actions: actions,
          metrics: m,
          haptic: _table.haptic,
          onPressed: _table.onChanged == null ? null : () => widget.table._toggle(row.id),
          onDelete: _removable ? _remove : null,
        ),
      ],
    );
    content = AnimatedBuilder(
      animation: _done,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _Metrics.start, end: _Metrics.end),
        child: content,
      ),
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: c.subtle.withValues(alpha: 0.6 * _done.value.clamp(0.0, 1.0)),
          borderRadius: radius,
        ),
        child: child,
      ),
    );
    content = SizedBox(height: m.row, child: content);
    // Rows keep their tree when onRemove comes and goes, so fields keep focus.
    return LayoutBuilder(builder: (context, constraints) {
      _width = constraints.maxWidth;
      return GestureDetector(
        excludeFromSemantics: true,
        onHorizontalDragStart: _removable ? _onDragStart : null,
        onHorizontalDragUpdate: _removable ? _onDragUpdate : null,
        onHorizontalDragEnd: _removable ? _onDragEnd : null,
        onHorizontalDragCancel: _removable ? () => _onDragEnd(DragEndDetails()) : null,
        child: AnimatedBuilder(
          animation: _swipe,
          child: content,
          builder: (context, child) {
            final x = math.max(0.0, _swipe.value);
            final open = x > 0.5;
            return TapRegion(
              onTapOutside: open ? (_) => _settle(0) : null,
              child: ClipRect(
                clipBehavior: open ? Clip.hardEdge : Clip.none,
                child: Stack(
                  children: [
                    Transform.translate(offset: Offset(-x * _dir, 0), child: child),
                    if (open)
                      // A tap on the open row closes it.
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTap: () => _settle(0),
                        ),
                      ),
                    if (open)
                      PositionedDirectional(
                        end: 0,
                        top: 0,
                        bottom: 0,
                        width: x,
                        child: _RemoveButton(label: _table.removeLabel, row: name, radius: radius, onPressed: _remove),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.label, required this.row, required this.radius, required this.onPressed});

  final String label;
  final String row;
  final BorderRadius radius;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 6),
      child: AeroPressable(
        onPressed: onPressed,
        semanticLabel: '$label, $row',
        focusRadius: radius,
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(color: c.destructive, borderRadius: radius),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: theme.typography
                        .textStyle(color: c.onDestructive, size: AeroTextSize.sm)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Number cell ───────────────────────────────────────────────────────────

class _NumberCell extends StatefulWidget {
  const _NumberCell({
    super.key,
    required this.table,
    required this.id,
    required this.index,
    required this.column,
    required this.value,
    required this.label,
    required this.done,
    required this.metrics,
  });

  final _AeroEntryTableState table;
  final Object id;
  final int index;
  final AeroEntryColumn column;
  final num? value;
  final String label;
  final Animation<double> done;
  final _Metrics metrics;

  @override
  State<_NumberCell> createState() => _NumberCellState();
}

class _NumberCellState extends State<_NumberCell> {
  late final TextEditingController _text;
  late final FocusNode focus = FocusNode(debugLabel: 'AeroEntryTable cell')..addListener(_onFocus);

  /// The text before the user edited it. Same text: nothing to commit.
  late String _clean;
  bool _wasFocused = false;

  String get _shown => _format(widget.value, widget.column.decimals);
  bool get _enabled => widget.table.widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _clean = _shown;
    _text = TextEditingController(text: _clean);
    widget.table._cells[(widget.id, widget.index)] = this;
  }

  @override
  void didUpdateWidget(_NumberCell old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id || old.index != widget.index) {
      _unregister(old);
      widget.table._cells[(widget.id, widget.index)] = this;
    }
    if (!focus.hasFocus) _sync();
  }

  @override
  void dispose() {
    _unregister(widget);
    focus.dispose();
    _text.dispose();
    super.dispose();
  }

  void _unregister(_NumberCell w) {
    final key = (w.id, w.index);
    if (w.table._cells[key] == this) w.table._cells.remove(key);
  }

  /// Shows the parent's value.
  void _sync() {
    _clean = _shown;
    if (_text.text != _clean) _text.text = _clean;
  }

  void _onFocus() {
    final focused = focus.hasFocus;
    if (focused == _wasFocused || !mounted) return;
    setState(() => _wasFocused = focused);
    if (focused) {
      _text.selection = TextSelection(baseOffset: 0, extentOffset: _text.text.length);
      return;
    }
    commit();
    // Settle on the parent's value, even if it kept the old one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !focus.hasFocus) _sync();
    });
  }

  /// Reports the typed number if it changed.
  void commit() {
    if (_text.text == _clean) return;
    final column = widget.column;
    num? value;
    if (_text.text.trim().isNotEmpty) {
      value = _parse(_text.text, column.decimals);
      if (value == null) {
        // Not a number (a lone "-"): keep what was there.
        _sync();
        return;
      }
      if (column.min != null && value < column.min!) value = column.min!;
      if (column.max != null && value > column.max!) value = column.max!;
    }
    _clean = _format(value, column.decimals);
    if (_text.text != _clean) {
      _text.value = TextEditingValue(text: _clean, selection: TextSelection.collapsed(offset: _clean.length));
    }
    if (value != widget.value) widget.table._setValue(widget.id, widget.index, value);
  }

  void _submit() {
    commit();
    widget.table._next(widget.id, widget.index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final m = widget.metrics;
    final focused = _wasFocused;
    final radius = BorderRadius.circular(theme.radii.md);

    final field = MergeSemantics(
      child: Semantics(
        label: widget.label,
        child: Material(
          type: MaterialType.transparency,
          child: TextField(
            controller: _text,
            focusNode: focus,
            enabled: _enabled,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.column.decimals > 0,
              signed: (widget.column.min ?? 0) < 0,
            ),
            textInputAction:
                widget.table._isLast(widget.id, widget.index) ? TextInputAction.done : TextInputAction.next,
            inputFormatters: [_NumberFormatter(widget.column)],
            autocorrect: false,
            enableSuggestions: false,
            textAlign: TextAlign.center,
            onEditingComplete: _submit,
            onTapOutside: (_) => focus.unfocus(),
            style: m.valueStyle,
            cursorColor: c.accent,
            cursorWidth: 2,
            cursorRadius: const Radius.circular(1),
            // Keeps the field clear of the keyboard.
            scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              // Fills the cell, so the whole of it takes taps.
              contentPadding: EdgeInsets.symmetric(
                horizontal: _gap + 4,
                vertical: math.max(0, (m.row - m.valueLine) / 2),
              ),
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      width: m.cell,
      height: m.row,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.all(_gap),
            child: AnimatedBuilder(
              animation: widget.done,
              builder: (context, _) => DecoratedBox(
                decoration: BoxDecoration(
                  color: focused
                      ? c.surface
                      : c.subtle.withValues(alpha: c.subtle.a * (1 - widget.done.value.clamp(0.0, 1.0))),
                  borderRadius: radius,
                  border: focused ? Border.all(color: c.accent, width: 2) : null,
                ),
              ),
            ),
          ),
          // Always in the tree, so the field after it keeps its state.
          ExcludeSemantics(
            child: Center(
              child: Text(!focused && _text.text.isEmpty ? '–' : '', style: m.valueStyle.copyWith(color: c.muted)),
            ),
          ),
          field,
          // Until it is being edited, a tap selects the whole number and a
          // sideways drag is left to the row's swipe.
          if (!focused && _enabled)
            TextFieldTapRegion(
              child: MouseRegion(
                cursor: SystemMouseCursors.text,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: focus.requestFocus,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// `52.50` → `52.5`, `50.0` → `50`, `null` → nothing.
String _format(num? value, int decimals) {
  if (value == null || !value.isFinite) return '';
  var s = value.toStringAsFixed(math.min(decimals, 20));
  if (s.contains('.')) s = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return s == '-0' ? '0' : s;
}

/// Western digits and a plain minus, from Arabic-Indic and Persian input too.
String _normalize(String text) => String.fromCharCodes(text.runes.map((r) => switch (r) {
      >= 0x0660 && <= 0x0669 => r - 0x0660 + 0x30,
      >= 0x06F0 && <= 0x06F9 => r - 0x06F0 + 0x30,
      0x066B => 0x2E, // Arabic decimal separator
      0x2212 => 0x2D, // minus sign
      _ => r,
    }));

/// Reads `52.5`, `52,5`, `1,250.5` and `1.250,5`. `null` if there is no number.
num? _parse(String text, int decimals) {
  var s = _normalize(text).replaceAll(RegExp(r'[^0-9.,\-]'), '');
  final at = math.max(s.lastIndexOf('.'), s.lastIndexOf(','));
  if (at >= 0) {
    final mark = s[at];
    final both = s.contains('.') && s.contains(',');
    // One kind of separator groups thousands if it repeats, or if it sets off
    // three digits the column could not hold as decimals.
    final grouping = !both && (mark.allMatches(s).length > 1 || (s.length - at == 4 && decimals < 3));
    final whole = (grouping ? s : s.substring(0, at)).replaceAll(RegExp('[.,]'), '');
    s = grouping ? whole : '$whole.${s.substring(at + 1)}';
  }
  final value = double.tryParse(s);
  if (value == null || !value.isFinite) return null;
  return decimals == 0 ? value.round() : double.parse(value.toStringAsFixed(math.min(decimals, 20)));
}

/// Lets through what can become a number of the column; cleans up pastes.
class _NumberFormatter extends TextInputFormatter {
  _NumberFormatter(AeroEntryColumn column)
      : decimals = column.decimals,
        _allowed = RegExp(
          '^${(column.min ?? 0) < 0 ? '-?' : ''}\\d{0,9}${column.decimals > 0 ? '([.,]\\d{0,${column.decimals}})?' : ''}\$',
        );

  final int decimals;
  final RegExp _allowed;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final text = _normalize(newValue.text);
    if (_allowed.hasMatch(text)) return newValue.copyWith(text: text);
    if (text.length - oldValue.text.length > 1 || newValue.text.length > 1 && oldValue.text.isEmpty) {
      final pasted = _format(_parse(text, decimals), decimals);
      if (pasted.isNotEmpty && _allowed.hasMatch(pasted)) {
        return TextEditingValue(text: pasted, selection: TextSelection.collapsed(offset: pasted.length));
      }
    }
    return oldValue;
  }
}

// ── Check and add ─────────────────────────────────────────────────────────

/// Draws a focus ring around [child] rather than around its larger hit area.
class _FocusRing extends StatelessWidget {
  const _FocusRing({required this.radius, required this.child});

  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final focused = AeroInteraction.of(context).contains(AeroState.focused);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: radius,
        border: focused
            ? Border.all(color: AeroTheme.of(context).colors.accent, width: 2, strokeAlign: BorderSide.strokeAlignOutside)
            : null,
      ),
      child: child,
    );
  }
}

class _CheckButton extends StatelessWidget {
  const _CheckButton({
    required this.label,
    required this.checked,
    required this.done,
    required this.actions,
    required this.metrics,
    required this.haptic,
    required this.onPressed,
    required this.onDelete,
  });

  final String label;
  final bool checked;
  final Animation<double> done;
  final Map<CustomSemanticsAction, VoidCallback>? actions;
  final _Metrics metrics;
  final AeroHaptic haptic;
  final VoidCallback? onPressed;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final radius = BorderRadius.circular(theme.radii.md);
    // Matches the card where that is clear enough for a glyph (3:1).
    final onSuccess = AeroThemeData.contrastRatio(c.surface, c.success) >= 3 ? c.surface : AeroThemeData.onColor(c.success);
    return CallbackShortcuts(
      bindings: {
        if (onDelete != null) ...{
          const SingleActivator(LogicalKeyboardKey.delete): onDelete!,
          const SingleActivator(LogicalKeyboardKey.backspace): onDelete!,
        },
      },
      child: AeroPressable(
        onPressed: onPressed,
        semanticLabel: label,
        checked: checked,
        haptic: haptic,
        scale: 0.9,
        showFocusRing: false,
        child: Semantics(
          customSemanticsActions: actions,
          child: SizedBox(
            width: metrics.check,
            height: metrics.row,
            child: Padding(
              padding: const EdgeInsets.all(_gap),
              child: _FocusRing(
                radius: radius,
                child: AnimatedBuilder(
                  animation: done,
                  builder: (context, _) {
                    final t = done.value.clamp(0.0, 1.0);
                    return DecoratedBox(
                      decoration: BoxDecoration(color: Color.lerp(c.subtle, c.success, t), borderRadius: radius),
                      child: Center(
                        child: Transform.scale(
                          // Unclamped, so the check overshoots with its spring.
                          scale: lerpDouble(0.92, 1, done.value)!,
                          child: CustomPaint(
                            size: const Size.square(20),
                            painter: _CheckPainter(
                              color: Color.lerp(c.muted, onSuccess, t)!,
                              stroke: 2.6,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddBar extends StatelessWidget {
  const _AddBar({required this.label, required this.onPressed, required this.metrics});

  final String label;
  final VoidCallback onPressed;
  final _Metrics metrics;

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final c = theme.colors;
    final radius = BorderRadius.circular(theme.radii.md);
    return AeroPressable(
      onPressed: onPressed,
      semanticLabel: label,
      showFocusRing: false,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: _gap),
          child: _FocusRing(
            radius: radius,
            child: Container(
              constraints: BoxConstraints(minHeight: math.max(40, theme.minTouchTarget - 2 * _gap)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: c.subtle, borderRadius: radius),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  CustomPaint(size: const Size.square(13), painter: _PlusPainter(c.muted)),
                  Flexible(
                    child: Text(label, style: metrics.numberStyle, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({required this.color, required this.stroke});

  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.17, h * 0.54)
        ..lineTo(w * 0.39, h * 0.76)
        ..lineTo(w * 0.83, h * 0.26),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color || old.stroke != stroke;
}

class _PlusPainter extends CustomPainter {
  _PlusPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    canvas.drawLine(Offset(w / 2, 1), Offset(w / 2, h - 1), p);
    canvas.drawLine(Offset(1, h / 2), Offset(w - 1, h / 2), p);
  }

  @override
  bool shouldRepaint(_PlusPainter old) => old.color != color;
}
