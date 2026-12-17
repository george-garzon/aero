// AeroTimeline.
//
// Installed by `aero add timeline`. Yours to edit.

import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../core/motion.dart';
import '../core/primitives.dart';
import '../core/style.dart';
import '../core/theme.dart';
import '../core/tokens.dart';

/// Where an entry sits relative to now.
enum AeroTimelineState {
  /// Happened. A filled dot with a check.
  done,

  /// Happening now. A ring that pulses.
  current,

  /// Not yet. A hollow dot, muted text.
  upcoming,
}

/// One step of an [AeroTimeline].
@immutable
class AeroTimelineEntry {
  const AeroTimelineEntry({
    required this.title,
    this.subtitle,
    this.time,
    this.icon,
    this.state = AeroTimelineState.upcoming,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;

  /// Shown at the trailing edge: "08:15", "Tue".
  final String? time;

  /// Drawn inside a larger dot instead of the check or ring.
  final Widget? icon;
  final AeroTimelineState state;

  /// Read instead of the generated description.
  final String? semanticLabel;
}

/// A vertical sequence of events: a flight's status, an order, a journey.
///
/// ```dart
/// AeroTimeline(entries: const [
///   AeroTimelineEntry(title: 'Checked in', time: '06:10', state: AeroTimelineState.done),
///   AeroTimelineEntry(title: 'Boarding', subtitle: 'Gate B12', time: '07:40', state: AeroTimelineState.current),
///   AeroTimelineEntry(title: 'Departure', time: '08:15'),
/// ])
/// ```
///
/// The connector is drawn in the border color, and filled with the accent
/// up to the current entry (or the last done one). The fill grows in on a
/// spring when first shown and when progress changes, retargeting if it
/// changes again mid-way. The current dot pulses softly. Under reduced
/// motion the fill snaps and nothing pulses.
///
/// Screen readers get a list: each entry reads as "Step 2 of 5, Boarding,
/// Gate B12, 07:40, current".
class AeroTimeline extends StatefulWidget {
  const AeroTimeline({super.key, required this.entries, this.className, this.style, this.semanticLabel});

  final List<AeroTimelineEntry> entries;

  /// Utility classes over the defaults (no padding, no background).
  final String? className;
  final AeroStyle? style;

  /// Names the list ("Flight TP 1234 status").
  final String? semanticLabel;

  /// The entry the accent connector reaches: the current one, else the last
  /// done one, else 0.
  static int progressIndex(List<AeroTimelineEntry> entries) {
    final current = entries.indexWhere((e) => e.state == AeroTimelineState.current);
    if (current >= 0) return current;
    return math.max(0, entries.lastIndexWhere((e) => e.state == AeroTimelineState.done));
  }

  @override
  State<AeroTimeline> createState() => _AeroTimelineState();
}

class _AeroTimelineState extends State<AeroTimeline> with TickerProviderStateMixin {
  late final AnimationController _progress = AnimationController.unbounded(vsync: this, value: 0);
  AnimationController? _pulse;
  bool _started = false;

  bool get _hasCurrent => widget.entries.any((e) => e.state == AeroTimelineState.current);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _moveTo(AeroTimeline.progressIndex(widget.entries).toDouble());
    }
    _syncPulse();
  }

  @override
  void didUpdateWidget(AeroTimeline old) {
    super.didUpdateWidget(old);
    final target = AeroTimeline.progressIndex(widget.entries).toDouble();
    if (target != AeroTimeline.progressIndex(old.entries)) _moveTo(target);
    _syncPulse();
  }

  void _moveTo(double target) {
    if (aeroReduceMotion(context)) {
      _progress.value = target;
      return;
    }
    _progress.springTo(target, AeroTheme.of(context).motion.smooth, velocity: _progress.velocity);
  }

  void _syncPulse() {
    final want = _hasCurrent && !aeroReduceMotion(context);
    if (want && _pulse == null) {
      _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    } else if (!want && _pulse != null) {
      _pulse!.dispose();
      _pulse = null;
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _pulse?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final s = resolveAeroStyle(context, className: widget.className, style: widget.style);
    final rows = <Widget>[
      for (var i = 0; i < entries.length; i++)
        _TimelineRow(
          entry: entries[i],
          next: i + 1 < entries.length ? entries[i + 1] : null,
          index: i,
          count: entries.length,
          progress: _progress,
          pulse: _pulse,
        ),
    ];
    return Semantics(
      container: true,
      role: SemanticsRole.list,
      label: widget.semanticLabel,
      child: buildAeroBox(
        context,
        s,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.next,
    required this.index,
    required this.count,
    required this.progress,
    required this.pulse,
  });

  final AeroTimelineEntry entry;
  final AeroTimelineEntry? next;
  final int index;
  final int count;
  final Animation<double> progress;
  final Animation<double>? pulse;

  static const double rail = 32;

  /// The dot's center sits this far below the top of its row.
  static const double dotCenter = 12;

  String _describe() {
    final parts = <String>[
      'Step ${index + 1} of $count',
      entry.title,
      if (entry.subtitle != null) entry.subtitle!,
      if (entry.time != null) entry.time!,
      switch (entry.state) {
        AeroTimelineState.done => 'done',
        AeroTimelineState.current => 'current',
        AeroTimelineState.upcoming => 'upcoming',
      },
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final typo = theme.typography;
    final upcoming = entry.state == AeroTimelineState.upcoming;
    final current = entry.state == AeroTimelineState.current;
    final last = index == count - 1;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Keep the dot level with the title's first line as text grows.
    final center = math.max(
      dotCenter,
      typo.metrics(AeroTextSize.base).fontSize * typo.metrics(AeroTextSize.base).height * scale / 2,
    );
    final big = entry.icon != null;

    final content = Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.title,
                  style: typo
                      .textStyle(color: upcoming ? theme.colors.muted : theme.colors.foreground)
                      .copyWith(fontWeight: current ? typo.strongWeight : FontWeight.w500),
                ),
                if (entry.subtitle != null)
                  Text(
                    entry.subtitle!,
                    style: typo.textStyle(color: theme.colors.muted, size: AeroTextSize.sm),
                  ),
              ],
            ),
          ),
          if (entry.time != null) ...[
            const SizedBox(width: 12),
            Padding(
              padding: EdgeInsets.only(
                top: (typo.metrics(AeroTextSize.base).fontSize - typo.metrics(AeroTextSize.sm).fontSize) * scale / 2,
              ),
              child: Text(
                entry.time!,
                style: typo
                    .textStyle(color: current ? theme.colors.accent : theme.colors.muted, size: AeroTextSize.sm)
                    .copyWith(
                      fontWeight: current ? FontWeight.w600 : null,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
        ],
      ),
    );

    final colors = theme.colors;
    final dotSize = big ? 28.0 : (current ? 16.0 : 14.0);
    final Widget dot = switch (entry.state) {
      AeroTimelineState.done => Container(
        width: dotSize,
        height: dotSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
        child: big
            ? IconTheme.merge(
                data: IconThemeData(color: colors.onAccent, size: 16),
                child: entry.icon!,
              )
            : CustomPaint(size: const Size.square(8), painter: _CheckPainter(colors.onAccent)),
      ),
      AeroTimelineState.current => Container(
        width: dotSize,
        height: dotSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: big ? colors.accent : null,
          shape: BoxShape.circle,
          border: big ? null : Border.all(color: colors.accent, width: 2),
        ),
        child: big
            ? IconTheme.merge(
                data: IconThemeData(color: colors.onAccent, size: 16),
                child: entry.icon!,
              )
            : Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: colors.accent, shape: BoxShape.circle),
              ),
      ),
      AeroTimelineState.upcoming => Container(
        width: dotSize,
        height: dotSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: big ? colors.subtle : null,
          shape: BoxShape.circle,
          border: big ? null : Border.all(color: colors.border, width: 2),
        ),
        child: big
            ? IconTheme.merge(
                data: IconThemeData(color: colors.muted, size: 16),
                child: entry.icon!,
              )
            : null,
      ),
    };

    return Semantics(
      container: true,
      role: SemanticsRole.listItem,
      label: entry.semanticLabel ?? _describe(),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: rail + 12),
            child: content,
          ),
          // Connector to the next entry: from below this dot to above the next
          // one. It is painted past this row's bottom edge, into the next row.
          if (!last)
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: rail,
              child: CustomPaint(
                painter: _ConnectorPainter(
                  progress: progress,
                  index: index,
                  center: center,
                  gap: dotSize / 2 + 4,
                  nextGap: next != null && next!.icon != null ? 18 : 12,
                  track: colors.border,
                  fill: colors.accent,
                ),
              ),
            ),
          PositionedDirectional(
            start: 0,
            top: center - 14,
            width: rail,
            height: 28,
            child: Center(
              child: current ? _Pulse(animation: pulse, color: colors.accent, child: dot) : dot,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectorPainter extends CustomPainter {
  _ConnectorPainter({
    required this.progress,
    required this.index,
    required this.center,
    required this.gap,
    required this.nextGap,
    required this.track,
    required this.fill,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final int index;
  final double center;
  final double gap;
  final double nextGap;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    // The next row's dot center is `center` below this row's bottom edge.
    final top = center + gap;
    // Stop short of the next dot (at most 14 px in radius, with an icon).
    final bottom = size.height + center - nextGap;
    if (bottom <= top) return;
    final paint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, top), Offset(x, bottom), paint..color = track);
    final f = (progress.value - index).clamp(0.0, 1.0);
    if (f > 0) {
      canvas.drawLine(Offset(x, top), Offset(x, top + (bottom - top) * f), paint..color = fill);
    }
  }

  @override
  bool shouldRepaint(_ConnectorPainter old) =>
      old.progress != progress ||
      old.index != index ||
      old.center != center ||
      old.gap != gap ||
      old.nextGap != nextGap ||
      old.track != track ||
      old.fill != fill;
}

class _Pulse extends StatelessWidget {
  const _Pulse({required this.animation, required this.color, required this.child});

  final Animation<double>? animation;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final a = animation;
    if (a == null) return child;
    return CustomPaint(painter: _PulsePainter(a, color), child: child);
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeOutCubic.transform(animation.value);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      size.center(Offset.zero),
      r + r * 0.9 * t,
      Paint()..color = color.withValues(alpha: color.a * 0.32 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.animation != animation || old.color != color;
}

class _CheckPainter extends CustomPainter {
  _CheckPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.05, h * 0.55)
      ..lineTo(w * 0.38, h * 0.85)
      ..lineTo(w * 0.95, h * 0.15);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.color != color;
}
