import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Where [LogbookApp] opens.
enum LogbookScreen { home, train, progress, plan, session }

/// A tracker app in the logbook preset: goals and streaks, a workout log with
/// a running timer, a journal with charts, and a season plan.
///
/// All data is fictional and nothing is saved.
class LogbookApp extends StatefulWidget {
  const LogbookApp({super.key, this.initial = LogbookScreen.home});

  final LogbookScreen initial;

  @override
  State<LogbookApp> createState() => _LogbookAppState();
}

final _today = DateTime(2026, 12, 15);

class _LogbookAppState extends State<LogbookApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final _session = AeroSessionController(initial: const Duration(minutes: 18, seconds: 22));
  late LogbookScreen _tab = widget.initial == LogbookScreen.session ? LogbookScreen.train : widget.initial;
  bool _active = true;

  @override
  void dispose() {
    _session.dispose();
    _rebuild.dispose();
    super.dispose();
  }

  void _openSession() {
    if (!_active) {
      _session.reset();
      _session.start();
      setState(() => _active = true);
    }
    _navigator.currentState!.push(_sessionRoute());
  }

  PageRoute<void> _sessionRoute() => PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => _SessionScreen(session: _session, onDiscard: _discard),
        transitionsBuilder: (context, a, _, child) {
          if (aeroReduceMotion(context)) return FadeTransition(opacity: a, child: child);
          return SlideTransition(
            position: Tween(begin: const Offset(0, 1), end: Offset.zero)
                .animate(CurvedAnimation(parent: a, curve: Curves.easeOutQuint, reverseCurve: Curves.easeInCubic)),
            child: child,
          );
        },
      );

  void _discard() {
    _session.pause();
    setState(() => _active = false);
  }

  void _add(BuildContext context) {
    showAeroSheet<void>(
      context: context,
      useRootNavigator: false,
      semanticLabel: 'Add to today',
      builder: (_) => const _LogSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final outer = AeroTheme.of(context);
    return AeroTheme(
      data: AeroPreset.logbook(platform: outer.platform)
          .resolve(outer.brightness)
          .copyWith(typography: outer.typography, reduceMotion: outer.reduceMotion),
      // Its own navigator, so sheets and the workout screen stay in this theme.
      child: Navigator(
        key: _navigator,
        onGenerateInitialRoutes: (_, _) => [
          PageRouteBuilder<void>(pageBuilder: (context, _, _) => ListenableBuilder(listenable: _rebuild, builder: (context, _) => _shell(context))),
          if (widget.initial == LogbookScreen.session) _sessionRoute(),
        ],
      ),
    );
  }

  // The first route is built once by the navigator; this repaints it when the
  // tab or the session changes.
  final _rebuild = ValueNotifier(0);

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _rebuild.value++;
  }

  Widget _shell(BuildContext context) {
    final bar = AeroNavBar.heightOf(context);
    final bottom = bar + (_active ? AeroSessionBar.barHeight + 24 : 16);
    return AeroBox(
      className: 'bg-background',
      child: Stack(
        fit: StackFit.expand,
        children: [
          switch (_tab) {
            LogbookScreen.train => _Train(key: const ValueKey('train'), bottom: bottom, onStart: _openSession),
            LogbookScreen.progress => _Progress(key: const ValueKey('progress'), bottom: bottom),
            LogbookScreen.plan => _Plan(key: const ValueKey('plan'), bottom: bottom),
            _ => _Home(key: const ValueKey('home'), bottom: bottom, onResume: _openSession),
          },
          if (_active)
            Positioned(
              left: 16,
              right: 16,
              bottom: bar,
              child: AeroSessionBar(
                title: 'Upper body',
                controller: _session,
                leading: const AeroIconTile(icon: Icon(Icons.fitness_center_rounded), size: AeroIconTileSize.sm),
                onPressed: _openSession,
                onDiscard: _discard,
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AeroNavBar<LogbookScreen>(
              value: _tab,
              onChanged: (t) => setState(() => _tab = t),
              tone: AeroNavBarTone.neutral,
              semanticLabel: 'Main',
              trailingAction: AeroNavAction(
                icon: const Icon(Icons.add_rounded),
                semanticLabel: 'Log something',
                onPressed: () => _add(context),
              ),
              items: const [
                AeroNavItem(value: LogbookScreen.home, icon: Icon(Icons.home_rounded), label: 'Home'),
                AeroNavItem(value: LogbookScreen.train, icon: Icon(Icons.fitness_center_rounded), label: 'Train'),
                AeroNavItem(value: LogbookScreen.progress, icon: Icon(Icons.bar_chart_rounded), label: 'Progress'),
                AeroNavItem(value: LogbookScreen.plan, icon: Icon(Icons.event_note_rounded), label: 'Plans'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared pieces ───────────────────────────────────────────────────────────

/// A scrolling page with the title, a line under it and one round button.
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.subtitle, required this.bottom, required this.children, this.icon = Icons.settings_outlined, this.iconLabel = 'Settings'});

  final String title;
  final String subtitle;
  final double bottom;
  final List<Widget> children;
  final IconData icon;
  final String iconLabel;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, bottom),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: AeroText(title, className: 'text-xl font-bold')),
                  AeroText(subtitle, className: 'text-xs text-muted'),
                ],
              ),
            ),
            _RoundButton(icon: icon, label: iconLabel, onPressed: () {}),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AeroIconButton(
        icon: Icon(icon),
        semanticLabel: label,
        onPressed: onPressed,
        className: 'rounded-full bg-surface shadow-md text-accent',
      );
}

class _Goal extends StatelessWidget {
  const _Goal(this.title, this.detail, this.icon, this.hue, this.color, this.value);

  final String title;
  final String detail;
  final IconData icon;
  final AeroIconTileHue hue;
  final AeroColor color;
  final double value;

  @override
  Widget build(BuildContext context) => AeroListTile(
        title: title,
        subtitle: detail,
        leading: AeroIconTile(icon: Icon(icon), hue: hue),
        trailing: AeroProgressRing(value: value, size: AeroProgressSize.sm, color: color, semanticLabel: title),
        chevron: true,
        onPressed: () {},
      );
}

// ── Home ────────────────────────────────────────────────────────────────────

class _Tiles extends StatelessWidget {
  const _Tiles();

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(
              child: AeroStat(
                label: 'Streak',
                value: 7,
                unit: 'weeks',
                numberSize: AeroStatNumberSize.xl,
                icon: Icon(Icons.local_fire_department_rounded),
                iconColor: AeroColor.destructive,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        AeroIconTile(icon: Icon(Icons.calendar_today_rounded), size: AeroIconTileSize.sm),
                        SizedBox(width: 8),
                        Expanded(child: AeroText('This week', className: 'text-sm font-medium text-muted', maxLines: 1)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        AeroText('2', className: 'text-4xl font-black'),
                        SizedBox(width: 6),
                        Expanded(child: AeroText('workouts', className: 'text-sm font-semibold text-muted', maxLines: 1)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const AeroDayDots(done: [false, true, true, false, false, false, false], today: 2),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _Home extends StatelessWidget {
  const _Home({super.key, required this.bottom, required this.onResume});

  final double bottom;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Logbook',
      subtitle: 'Tuesday, December 15',
      bottom: bottom,
      children: [
        AeroSectionHeader(title: 'Training', actionLabel: 'Resume', onAction: onResume),
        const _Tiles(),
        const SizedBox(height: 20),
        const AeroSectionHeader(title: 'Today', detail: '1 of 4'),
        const AeroListSection(
          children: [
            _Goal('9,000 steps', '6,240 of 9,000', Icons.directions_walk_rounded, AeroIconTileHue.green, AeroColor.success, 0.69),
            _Goal('Burn 450 kcal', '320 of 450 kcal', Icons.local_fire_department_rounded, AeroIconTileHue.red, AeroColor.destructive, 0.71),
            _Goal('Read 30 pages', '30 of 30 pages', Icons.menu_book_rounded, AeroIconTileHue.accent, AeroColor.accent, 1),
            _Goal('Asleep by eleven', 'Tonight', Icons.bedtime_rounded, AeroIconTileHue.violet, AeroColor.accent, 0),
          ],
        ),
        const SizedBox(height: 20),
        const AeroSectionHeader(title: 'Muscle balance · 7 days'),
        const AeroCard(
          child: Column(
            children: [
              _Balance('Chest', 0.7, '7 sets'),
              SizedBox(height: 14),
              _Balance('Quads', 0.7, '7 sets'),
              SizedBox(height: 14),
              _Balance('Hamstrings', 0.6, '6 sets'),
            ],
          ),
        ),
      ],
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance(this.label, this.value, this.detail);

  final String label;
  final double value;
  final String detail;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: AeroText(label, className: 'text-sm font-semibold')),
              AeroText(detail, className: 'text-xs text-muted'),
            ],
          ),
          const SizedBox(height: 6),
          AeroProgress(value: value, size: AeroProgressSize.sm, semanticLabel: label),
        ],
      );
}

// ── Train ───────────────────────────────────────────────────────────────────

class _Train extends StatelessWidget {
  const _Train({super.key, required this.bottom, required this.onStart});

  final double bottom;
  final VoidCallback onStart;

  static const _routines = [
    ('Upper body', 'Bench press, overhead press, incline press', AeroIconTileHue.amber),
    ('Back and arms', 'Pull up, bent over row, lat pulldown', AeroIconTileHue.teal),
    ('Lower body', 'Squat, Romanian deadlift, leg press', AeroIconTileHue.violet),
  ];

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Train',
      subtitle: 'Tuesday, December 15',
      bottom: bottom,
      children: [
        const _Tiles(),
        const SizedBox(height: 20),
        AeroSectionHeader(
          title: 'My routines',
          variant: AeroSectionHeaderVariant.prominent,
          actionLabel: 'New',
          actionIcon: const Icon(Icons.add_rounded),
          onAction: () {},
        ),
        AeroListSection(
          children: [
            for (final (name, detail, hue) in _routines)
              AeroListTile(
                title: name,
                subtitle: detail,
                leading: AeroIconTile(icon: const Icon(Icons.fitness_center_rounded), hue: hue, size: AeroIconTileSize.lg),
                trailing: AeroIconButton(
                  icon: const Icon(Icons.play_arrow_rounded),
                  semanticLabel: 'Start $name',
                  variant: AeroButtonVariant.primary,
                  className: 'rounded-full',
                  onPressed: onStart,
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        AeroSectionHeader(title: 'Recent workouts', variant: AeroSectionHeaderVariant.prominent, actionLabel: 'See all', onAction: () {}),
        AeroListSection(
          children: [
            AeroListTile(title: 'Lower body', subtitle: 'Yesterday · 51 min · 17 sets', chevron: true, onPressed: () {}),
            AeroListTile(title: 'Back and arms', subtitle: 'Saturday · 47 min · 15 sets', chevron: true, onPressed: () {}),
          ],
        ),
      ],
    );
  }
}

// ── Progress ────────────────────────────────────────────────────────────────

class _Hour {
  const _Hour(this.label, this.usual, this.today);
  final String label;
  final int usual;
  final int? today;
}

final _hours = [
  for (final (h, (usual, today)) in const <(int, int?)>[
    (0, 0), (0, 0), (0, 0), (0, 0), (0, 0), (0, 0), (100, 60), (900, 500),
    (2100, 1400), (2600, 1700), (2900, 1900), (3200, 2100), (3800, 2600), (5000, 3300), (5500, 3500), (5800, 3700),
    (6200, 4100), (7600, 4910), (8800, 5700), (9500, 6240), (10000, null), (10200, null), (10400, null), (10400, null),
  ].indexed)
    _Hour('${h % 12 == 0 ? 12 : h % 12} ${h < 12 ? 'AM' : 'PM'}', usual, today),
];

const _week = [('Wed', 6900), ('Thu', 11200), ('Fri', 8600), ('Sat', 11500), ('Sun', 8900), ('Mon', 11800), ('Tue', 6240)];

class _Progress extends StatefulWidget {
  const _Progress({super.key, required this.bottom});

  final double bottom;

  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress> {
  DateTime day = _today;
  String view = 'pace';

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'Progress',
      subtitle: 'Journal and training',
      bottom: widget.bottom,
      children: [
        AeroCard(
          className: 'px-2 py-3',
          child: AeroWeekStrip(
            value: day,
            today: _today,
            lastDate: _today,
            hasEntry: (d) => d.day % 5 != 0 || d.day == 15,
            onChanged: (d) => setState(() => day = d),
          ),
        ),
        const SizedBox(height: 12),
        const AeroStat(
          label: 'Steps',
          value: 6240,
          unit: 'steps',
          goal: 9000,
          goalDetail: '3,260 behind usual',
          numberSize: AeroStatNumberSize.lg,
          icon: Icon(Icons.directions_walk_rounded),
          iconColor: AeroColor.success,
        ),
        const SizedBox(height: 20),
        const AeroSectionHeader(title: 'Today'),
        AeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AeroTabs<String>(
                value: view,
                size: AeroTabsSize.sm,
                semanticLabel: 'Chart',
                className: 'rounded-full',
                onChanged: (v) => setState(() => view = v),
                tabs: const [AeroTab(value: 'pace', label: 'Pace'), AeroTab(value: 'week', label: 'Last 7 days')],
              ),
              const SizedBox(height: 16),
              if (view == 'pace') _pace() else _bars(),
              const SizedBox(height: 12),
              AeroText(
                view == 'pace' ? 'Most active at 5 PM: 810 steps in the hour.' : 'Goal reached on 3 of the last 7 days.',
                className: 'text-sm text-muted',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const AeroSectionHeader(title: 'Summary'),
        const AeroCard(
          child: AeroText('A steady Tuesday: 6,240 steps by seven, thirty pages before breakfast, and seven and a half hours of sleep.'),
        ),
      ],
    );
  }

  Widget _pace() => AeroAreaChart<_Hour>(
        key: const ValueKey('pace'),
        data: _hours,
        x: (h) => h.label,
        height: 200,
        semanticLabel: 'Steps today',
        strokeWidth: 2.5,
        fillOpacity: 0.14,
        padding: const EdgeInsets.only(top: 8),
        xAxis: const AeroChartXAxis(tickInterval: 6, labelAlign: AeroChartLabelAlign.start, grid: true),
        yAxis: const AeroChartYAxis(tickCount: 4, side: AeroChartAxisSide.trailing),
        referenceLines: [AeroChartReferenceLine(value: 9000, label: 'Goal', color: AeroColor.success.withOpacity(0.5))],
        series: [
          AeroChartSeries(label: 'Usual day', value: (h) => h.usual, color: AeroColor.muted, dashed: true, filled: false, strokeWidth: 1.5),
          AeroChartSeries(label: 'Today', value: (h) => h.today, color: AeroColor.success, endDot: true),
        ],
      );

  Widget _bars() => AeroBarChart<(String, int)>(
        key: const ValueKey('week'),
        data: _week,
        x: (d) => d.$1,
        height: 200,
        semanticLabel: 'Steps in the last 7 days',
        groupGap: 0.4,
        padding: const EdgeInsets.only(top: 8),
        yAxis: const AeroChartYAxis(tickCount: 4, side: AeroChartAxisSide.trailing),
        referenceLines: const [AeroChartReferenceLine(value: 9000, label: 'Goal', dashed: true)],
        series: [
          AeroChartSeries(
            label: 'Steps',
            value: (d) => d.$2,
            color: AeroColor.success,
            colorBy: (v) => v >= 9000 ? AeroColor.success : AeroColor.success.withOpacity(0.25),
          ),
        ],
      );
}

// ── Plan ────────────────────────────────────────────────────────────────────

class _Plan extends StatefulWidget {
  const _Plan({super.key, required this.bottom});

  final double bottom;

  @override
  State<_Plan> createState() => _PlanState();
}

class _PlanState extends State<_Plan> {
  DateTime? selected;

  static double? _goals(DateTime d) {
    final n = (d.day * 7 + d.month * 3 + d.weekday * 5) % 10;
    return n == 0 ? 0.3 : (n > 7 ? 1 : 0.6);
  }

  @override
  Widget build(BuildContext context) {
    final met = selected == null || selected!.isAfter(_today) ? null : (_goals(selected!)! * 5).round();
    return _Page(
      title: 'Winter base',
      subtitle: 'Day 42 of 92',
      icon: Icons.more_horiz_rounded,
      iconLabel: 'More',
      bottom: widget.bottom,
      children: [
        const AeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AeroText('Train three times a week, sleep before eleven, and start spring already fit.'),
              SizedBox(height: 12),
              AeroProgress(value: 42 / 92, size: AeroProgressSize.sm, semanticLabel: 'Plan'),
              SizedBox(height: 14),
              AeroSeparator(),
              SizedBox(height: 14),
              AeroStatRow(items: [
                AeroStatRowItem(value: '34', label: 'good days'),
                AeroStatRowItem(value: '6', label: 'streak'),
                AeroStatRowItem(value: '−3.1 kg', label: 'weight'),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const AeroSectionHeader(title: 'Days', detail: 'Nov 4 to Feb 3'),
        AeroCard(
          child: AeroActivityGrid(
            start: DateTime(2026, 11, 4),
            end: DateTime(2027, 2, 3),
            today: _today,
            value: _goals,
            selected: selected,
            semanticLabel: 'Goals met',
            onDaySelected: (d) => setState(() => selected = d),
          ),
        ),
        const SizedBox(height: 10),
        AeroBox(
          className: 'px-4',
          child: AeroText(
            met == null ? 'Stronger squares met more goals. Tap a day for its count.' : '${selected!.month}/${selected!.day}: $met of 5 goals met.',
            className: 'text-xs text-muted',
          ),
        ),
        const SizedBox(height: 20),
        const AeroSectionHeader(title: 'Past plans'),
        AeroListSection(
          children: [
            AeroListTile(
              title: 'Summer base',
              subtitle: 'Four more good days by day 42',
              leading: const AeroIconTile(icon: Icon(Icons.wb_sunny_rounded), hue: AeroIconTileHue.yellow),
              chevron: true,
              onPressed: () {},
            ),
          ],
        ),
      ],
    );
  }
}

// ── Session ─────────────────────────────────────────────────────────────────

class _SessionScreen extends StatefulWidget {
  const _SessionScreen({required this.session, required this.onDiscard});

  final AeroSessionController session;
  final VoidCallback onDiscard;

  @override
  State<_SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<_SessionScreen> {
  int _nextId = 100;
  final _names = ['Bench press', 'Overhead press'];
  final _tags = [('Chest', '2:30'), ('Front delts', '2:00')];
  late final _sets = [
    for (final (kg, reps, count, done) in const [(50, 10 - 2, 4, 2), (25, 10, 3, 0)])
      [
        for (var i = 0; i < count; i++) AeroEntryRow(id: '$kg-$i', previous: '$kg kg × $reps', values: [kg, reps], done: i < done),
      ],
  ];

  Iterable<AeroEntryRow> get _done => _sets.expand((s) => s).where((r) => r.done);

  void _addSet(int e) => setState(() {
        final last = _sets[e].isEmpty ? null : _sets[e].last;
        _sets[e] = [..._sets[e], AeroEntryRow(id: _nextId++, previous: last?.previous, values: last?.values ?? const [null, null])];
      });

  void _leave({bool discard = false}) {
    if (discard) widget.onDiscard();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final volume = _done.fold<num>(0, (sum, r) => sum + (r.values[0] ?? 0) * (r.values[1] ?? 0));
    return AeroBox(
      className: 'bg-background',
      child: Stack(
        fit: StackFit.expand,
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 8, 14, AeroToolbar.heightOf(context) + 16),
            children: [
              Row(
                children: [
                  _RoundButton(icon: Icons.keyboard_arrow_down_rounded, label: 'Minimise', onPressed: _leave),
                  const Expanded(child: AeroText('Upper body', className: 'text-base font-semibold text-center')),
                  _RoundButton(icon: Icons.check_rounded, label: 'Finish', onPressed: () => _leave(discard: true)),
                ],
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AeroText('Duration', className: 'text-xs text-muted'),
                          AeroSessionTime(controller: widget.session, className: 'text-base font-semibold text-accent'),
                        ],
                      ),
                    ),
                    _Figure('Volume', '${volume.round()} kg', CrossAxisAlignment.center),
                    Expanded(child: _Figure('Sets', '${_done.length}', CrossAxisAlignment.end)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (var e = 0; e < _sets.length; e++) ...[
                AeroCard(
                  className: 'p-3',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const AeroIconTile(icon: Icon(Icons.fitness_center_rounded)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AeroText(_names[e], className: 'font-semibold'),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [AeroBadge(_tags[e].$1), AeroBadge('Rest ${_tags[e].$2}')],
                                ),
                              ],
                            ),
                          ),
                          AeroIconButton(
                            icon: const Icon(Icons.more_horiz_rounded),
                            semanticLabel: '${_names[e]} options',
                            variant: AeroButtonVariant.ghost,
                            onPressed: () {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AeroEntryTable(
                        semanticLabel: '${_names[e]} sets',
                        columns: const [AeroEntryColumn(label: 'kg', decimals: 1, min: 0), AeroEntryColumn(label: 'Reps', min: 0)],
                        rows: _sets[e],
                        onChanged: (i, row) => setState(() => _sets[e] = [..._sets[e]]..[i] = row),
                        onAdd: () => _addSet(e),
                        onRemove: (i) => setState(() => _sets[e] = [..._sets[e]]..removeAt(i)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) => AeroToolbar(
                semanticLabel: 'Workout',
                actions: [
                  AeroToolbarAction(
                    icon: const Icon(Icons.swap_vert_rounded),
                    label: 'Reorder exercises',
                    onPressed: () => setState(() {
                      for (final l in [_sets, _names, _tags]) {
                        l.insert(0, l.removeLast() as dynamic);
                      }
                    }),
                  ),
                  AeroToolbarAction(
                    icon: const Icon(Icons.pause_rounded),
                    activeIcon: const Icon(Icons.play_arrow_rounded),
                    toggled: !widget.session.isRunning,
                    label: 'Pause',
                    onPressed: widget.session.toggle,
                  ),
                  AeroToolbarAction(icon: const Icon(Icons.add_rounded), label: 'Add set', tone: AeroToolbarTone.accent, onPressed: () => _addSet(0)),
                  AeroToolbarAction(
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: 'Discard workout',
                    tone: AeroToolbarTone.destructive,
                    onPressed: () => _leave(discard: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, this.align);

  final String label;
  final String value;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: align,
        children: [
          AeroText(label, className: 'text-xs text-muted'),
          AeroText(value, className: 'text-base font-semibold'),
        ],
      );
}

// ── Log sheet ───────────────────────────────────────────────────────────────

class _LogSheet extends StatelessWidget {
  const _LogSheet();

  static const _kinds = [
    ('Weight', 'Morning reading', Icons.monitor_weight_outlined, AeroIconTileHue.accent),
    ('Meal', 'Breakfast, lunch or a snack', Icons.restaurant_rounded, AeroIconTileHue.amber),
    ('Photo', 'Front, side or back', Icons.photo_camera_outlined, AeroIconTileHue.teal),
    ('Sleep', 'Hours and quality', Icons.bedtime_outlined, AeroIconTileHue.violet),
    ('Note', 'A line about the day', Icons.sticky_note_2_outlined, AeroIconTileHue.yellow),
  ];

  @override
  Widget build(BuildContext context) {
    void close() => Navigator.of(context).pop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _RoundButton(icon: Icons.close_rounded, label: 'Close', onPressed: close),
              const Expanded(child: AeroText('Add to today', className: 'font-semibold text-center')),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 16),
          AeroListSection(
            children: [
              for (final (title, detail, icon, hue) in _kinds)
                AeroListTile(title: title, subtitle: detail, leading: AeroIconTile(icon: Icon(icon), hue: hue), chevron: true, onPressed: close),
            ],
          ),
        ],
      ),
    );
  }
}
