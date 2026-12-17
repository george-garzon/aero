// AeroApp: an app shell that wires an Aero preset into Flutter's app widget.
//
// Part of the Aero core. Copied into your project by `aero init`; yours to edit.

import 'package:flutter/material.dart';

import 'theme.dart';

/// An app shell with an Aero theme.
///
/// It is a `MaterialApp` underneath, so navigation, localization and any
/// Material widgets you still use keep working; their `ThemeData` is derived
/// from the Aero colors so they don't clash. Aero components themselves draw
/// no Material visuals.
///
/// Already have a `MaterialApp` or `CupertinoApp`? Skip this and wrap your
/// tree in [AeroTheme] (or `AeroTheme.preset`) instead.
class AeroApp extends StatelessWidget {
  const AeroApp({
    super.key,
    this.home,
    this.routes = const {},
    this.initialRoute,
    this.onGenerateRoute,
    this.navigatorKey,
    this.navigatorObservers = const [],
    this.preset,
    this.theme,
    this.darkTheme,
    this.themeMode = AeroThemeMode.system,
    this.title = '',
    this.builder,
    this.debugShowCheckedModeBanner = false,
    this.scrollBehavior,
    this.paintBackground = true,
  });

  final Widget? home;
  final Map<String, WidgetBuilder> routes;
  final String? initialRoute;
  final RouteFactory? onGenerateRoute;
  final GlobalKey<NavigatorState>? navigatorKey;
  final List<NavigatorObserver> navigatorObservers;

  /// Light and dark themes in one. Ignored when [theme] is given.
  final AeroPreset? preset;

  /// An explicit light theme; [darkTheme] defaults to it.
  final AeroThemeData? theme;
  final AeroThemeData? darkTheme;
  final AeroThemeMode themeMode;
  final String title;
  final TransitionBuilder? builder;
  final bool debugShowCheckedModeBanner;
  final ScrollBehavior? scrollBehavior;

  /// Paint the theme's background color behind every page. Turn off to let
  /// what is behind the app show through (an embedded preview, an overlay).
  final bool paintBackground;

  AeroThemeData _resolve(Brightness platform) {
    final b = switch (themeMode) {
      AeroThemeMode.light => Brightness.light,
      AeroThemeMode.dark => Brightness.dark,
      AeroThemeMode.system => platform,
    };
    if (theme != null) {
      return b == Brightness.dark ? (darkTheme ?? theme!) : theme!;
    }
    return (preset ?? AeroPreset.minimal()).resolve(b);
  }

  /// A Material theme that matches [aero], for Material widgets in the tree.
  static ThemeData materialBridge(AeroThemeData aero) {
    final c = aero.colors;
    return ThemeData(
      brightness: aero.brightness,
      platform: aero.platform,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      fontFamily: aero.typography.fontFamily,
      colorScheme: ColorScheme(
        brightness: aero.brightness,
        primary: c.accent,
        onPrimary: c.onAccent,
        secondary: c.accent,
        onSecondary: c.onAccent,
        error: c.destructive,
        onError: c.onDestructive,
        surface: c.surface,
        onSurface: c.foreground,
        outline: c.border,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = _resolve(Brightness.light);
    final dark = _resolve(Brightness.dark);
    return MaterialApp(
      title: title,
      home: home,
      routes: routes,
      initialRoute: initialRoute,
      onGenerateRoute: onGenerateRoute,
      navigatorKey: navigatorKey,
      navigatorObservers: navigatorObservers,
      debugShowCheckedModeBanner: debugShowCheckedModeBanner,
      scrollBehavior: scrollBehavior,
      theme: materialBridge(light),
      darkTheme: materialBridge(dark),
      themeMode: switch (themeMode) {
        AeroThemeMode.system => ThemeMode.system,
        AeroThemeMode.light => ThemeMode.light,
        AeroThemeMode.dark => ThemeMode.dark,
      },
      builder: (context, child) {
        final data = _resolve(MediaQuery.platformBrightnessOf(context));
        Widget out = AeroTheme(
          data: data,
          // Reads the animated theme, so the page color follows a theme change.
          child: !paintBackground
              ? (child ?? const SizedBox.shrink())
              : Builder(
                  builder: (context) => ColoredBox(
                    color: AeroTheme.of(context).colors.background,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
        );
        if (builder != null) out = builder!(context, out);
        return out;
      },
    );
  }
}
