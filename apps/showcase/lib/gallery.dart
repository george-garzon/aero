import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons, Material, MaterialType, TextField, InputDecoration, InputBorder;
import 'package:flutter/widgets.dart';

import 'demos/demos.dart';
import 'screens/travel/travel_dashboard.dart';
import 'settings.dart';

/// The showcase home: theme switches, every demo, and a style playground.
class Gallery extends StatelessWidget {
  const Gallery({super.key, required this.settings});

  final ValueNotifier<ShowcaseSettings> settings;

  void _openTravel(BuildContext context) {
    Navigator.of(context).push(PageRouteBuilder<void>(
      pageBuilder: (context, _, _) => TravelDashboard(onBack: () => Navigator.of(context).pop()),
      transitionDuration: aeroReduceMotion(context) ? Duration.zero : AeroTheme.of(context).motion.slow,
      transitionsBuilder: (context, a, _, child) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
              .animate(CurvedAnimation(parent: a, curve: AeroTheme.of(context).motion.standard)),
          child: child,
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final shown = demos.where((d) => d.id != 'travel-dashboard');
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, media.padding.top + 24, 20, media.padding.bottom + 40),
          children: [
            const AeroBox(
              className: 'gap-1 pb-6',
              children: [
                AeroText('Aero', className: 'text-4xl font-bold tracking-tight'),
                AeroText('Flutter, refined. Every widget here is a shipped Aero component.', className: 'text-base text-muted'),
              ],
            ).animateIn(slide: 12),
            _SettingsPanel(settings: settings).animateIn(slide: 12, delay: const Duration(milliseconds: 60)),
            const SizedBox(height: 16),
            AeroCard(
              onPressed: () => _openTravel(context),
              semanticLabel: 'Open the travel dashboard screen',
              child: const AeroBox(
                className: 'row gap-3 items-center',
                children: [
                  AeroBox(className: 'size-12 rounded-xl bg-accent text-on-accent center', child: Icon(Icons.map_rounded)),
                  AeroBox(
                    className: 'flex-1 gap-0.5',
                    children: [
                      AeroText('Travel dashboard', className: 'text-lg font-semibold'),
                      AeroText('A full screen: map, draggable sheet, countdown and fares.', className: 'text-sm text-muted'),
                    ],
                  ),
                  Icon(Icons.chevron_right_rounded),
                ],
              ),
            ).animateIn(slide: 12, delay: const Duration(milliseconds: 120)),
            for (final d in shown) ...[
              const SizedBox(height: 28),
              AeroText(d.title, className: 'text-xl font-semibold'),
              AeroText(d.description, className: 'text-sm text-muted pb-3'),
              AeroBox(
                className: 'bg-surface dark:bg-elevated rounded-2xl p-6 border items-center',
                child: Center(child: d.builder(context)),
              ),
            ],
            const SizedBox(height: 28),
            const AeroText('Style playground', className: 'text-xl font-semibold'),
            const AeroText('Type utility classes. Unknown ones are reported with the closest match.', className: 'text-sm text-muted pb-3'),
            const _Playground(),
          ],
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.settings});

  final ValueNotifier<ShowcaseSettings> settings;

  @override
  Widget build(BuildContext context) {
    final s = settings.value;
    final platform = s.platform ?? AeroTheme.of(context).platform;
    Widget row(String label, Widget control) => AeroBox(
          className: 'gap-1.5 items-stretch',
          children: [AeroText(label, className: 'text-xs text-muted font-medium uppercase tracking-wide'), control],
        );
    return AeroCard(
      variant: AeroCardVariant.outlined,
      child: AeroBox(
        className: 'gap-4 items-stretch',
        children: [
          row(
            'Appearance',
            AeroTabs<AeroThemeMode>(
              value: s.mode,
              semanticLabel: 'Appearance',
              onChanged: (v) => settings.value = s.copyWith(mode: v),
              tabs: const [
                AeroTab(value: AeroThemeMode.system, label: 'System'),
                AeroTab(value: AeroThemeMode.light, label: 'Light'),
                AeroTab(value: AeroThemeMode.dark, label: 'Dark'),
              ],
            ),
          ),
          row(
            'Preset',
            AeroTabs<String>(
              value: s.preset,
              semanticLabel: 'Preset',
              onChanged: (v) => settings.value = s.copyWith(preset: v),
              tabs: const [
                AeroTab(value: 'minimal', label: 'Minimal'),
                AeroTab(value: 'native', label: 'Native'),
                AeroTab(value: 'logbook', label: 'Logbook'),
              ],
            ),
          ),
          row(
            'Platform styling',
            AeroTabs<TargetPlatform>(
              value: platform == TargetPlatform.android ? TargetPlatform.android : TargetPlatform.iOS,
              semanticLabel: 'Platform styling',
              onChanged: (v) => settings.value = s.copyWith(platform: v),
              tabs: const [
                AeroTab(value: TargetPlatform.iOS, label: 'iOS'),
                AeroTab(value: TargetPlatform.android, label: 'Android'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Playground extends StatefulWidget {
  const _Playground();

  @override
  State<_Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<_Playground> {
  final _controller = TextEditingController(text: 'bg-accent/10 rounded-3xl p-6 gap-2 dark:bg-elevated');
  // Diagnostics are shown below the field instead of reported as errors.
  late final void Function(AeroStyleDiagnostic) _previous = AeroStyle.onDiagnostic;

  @override
  void initState() {
    super.initState();
    AeroStyle.onDiagnostic = (_) {};
  }

  @override
  void dispose() {
    AeroStyle.onDiagnostic = _previous;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = AeroTheme.of(context);
    final result = AeroStyle.analyze(_controller.text);
    return AeroBox(
      className: 'gap-3 items-stretch',
      children: [
        AeroBox(
          className: 'bg-surface dark:bg-elevated border rounded-xl px-3',
          child: Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: _controller,
              onChanged: (_) => setState(() {}),
              autocorrect: false,
              style: TextStyle(fontFamily: 'monospace', fontSize: 14, color: theme.colors.foreground),
              decoration: const InputDecoration(border: InputBorder.none, hintText: 'p-4 bg-surface rounded-2xl'),
            ),
          ),
        ),
        for (final d in result.diagnostics)
          AeroText('⚠ ${d.token}: ${d.message}${d.suggestion != null ? ' Try "${d.suggestion}".' : ''}',
              className: 'text-sm text-warning'),
        AeroBox(
          className: 'items-center p-6',
          child: AeroBox(
            className: _controller.text,
            children: const [
              AeroText('Total distance', className: 'text-sm text-muted'),
              AeroText('12,482 mi', className: 'text-3xl font-bold tabular-nums'),
            ],
          ),
        ),
      ],
    );
  }
}
