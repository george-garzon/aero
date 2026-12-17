import 'package:flutter/widgets.dart';

import '../screens/travel/travel_dashboard.dart';
import 'area_chart_axes.dart';
import 'area_chart_default.dart';
import 'area_chart_gradient.dart';
import 'area_chart_icons.dart';
import 'area_chart_interactive.dart';
import 'area_chart_legend.dart';
import 'area_chart_linear.dart';
import 'area_chart_stacked.dart';
import 'area_chart_stacked_expanded.dart';
import 'area_chart_step.dart';
import 'badge_variants.dart';
import 'bottom_sheet_basic.dart';
import 'button_states.dart';
import 'button_variants.dart';
import 'card_basic.dart';
import 'checkbox_extras.dart';
import 'dialog_confirm.dart';
import 'glass_map.dart';
import 'glass_surfaces.dart';
import 'input_form.dart';
import 'nav_bar_floating.dart';
import 'skeleton_loading.dart';
import 'style_utilities.dart';
import 'switch_settings.dart';
import 'tabs_basic.dart';
import 'toast_feedback.dart';

/// A demo the gallery shows and the docs embed by id (`?demo=<id>&embed=1`).
class Demo {
  const Demo(this.id, this.title, this.description, this.builder, {this.fullBleed = false});

  final String id;
  final String title;
  final String description;
  final WidgetBuilder builder;

  /// Fills the whole preview instead of sitting centered on the stage.
  final bool fullBleed;
}

/// Ids are a contract with the docs site and registry/registry.json.
final List<Demo> demos = [
  Demo('button-variants', 'Button', 'Every variant, plus an icon button.', (_) => const ButtonVariantsDemo()),
  Demo('button-states', 'Button states', 'Sizes, disabled, and loading that keeps its width.', (_) => const ButtonStatesDemo()),
  Demo('card-basic', 'Card', 'A pressable trip card and a stat card.', (_) => const CardBasicDemo()),
  Demo('tabs-basic', 'Tabs', 'A draggable segmented control driving an animated number.', (_) => const TabsBasicDemo()),
  Demo('bottom-sheet-basic', 'Bottom sheet', 'Two detents, fling to dismiss, Escape to close.', (_) => const BottomSheetBasicDemo()),
  Demo('glass-surfaces', 'Glass', 'Glass buttons, badge, search and card over a busy backdrop, and the three materials.',
      (_) => const GlassSurfacesDemo()),
  Demo('glass-map', 'Glass over a map', 'Glass tabs, a glass button and a glass bottom sheet over a map.',
      (_) => const GlassMapDemo()),
  Demo('badge-variants', 'Badge', 'Every tone, and a status badge in a flight row.', (_) => const BadgeVariantsDemo()),
  Demo('switch-settings', 'Switch', 'A settings group; the knob turns to glass while held.', (_) => const SwitchSettingsDemo()),
  Demo('checkbox-extras', 'Checkbox', 'Labelled rows that each toggle as one target, driving a total.', (_) => const CheckboxExtrasDemo()),
  Demo('input-form', 'Input', 'Search, an email field that validates on submit, and a password.', (_) => const InputFormDemo()),
  Demo('skeleton-loading', 'Skeleton', 'Placeholders shaped like the content that replaces them.', (_) => const SkeletonLoadingDemo()),
  Demo('dialog-confirm', 'Dialog', 'A confirmation before cancelling a trip.', (_) => const DialogConfirmDemo()),
  Demo('toast-feedback', 'Toast', 'A success toast with Undo, and a warning.', (_) => const ToastFeedbackDemo()),
  Demo('nav-bar-floating', 'Navigation bar', 'A floating glass bar over scrolling content.', (_) => const NavBarFloatingDemo(),
      fullBleed: true),
  Demo('area-chart-interactive', 'Area chart', 'Daily visitors, stacked with gradients; the range picker morphs the areas.',
      (_) => const AreaChartInteractiveDemo()),
  Demo('area-chart-default', 'Area chart: default', 'One series on a natural curve.', (_) => const AreaChartDefaultDemo()),
  Demo('area-chart-linear', 'Area chart: linear', 'Straight segments between points.', (_) => const AreaChartLinearDemo()),
  Demo('area-chart-step', 'Area chart: step', 'Steps halfway between points, with an icon.', (_) => const AreaChartStepDemo()),
  Demo('area-chart-legend', 'Area chart: legend', 'Two stacked series and a legend.', (_) => const AreaChartLegendDemo()),
  Demo('area-chart-stacked', 'Area chart: stacked', 'One series stacked on another.', (_) => const AreaChartStackedDemo()),
  Demo('area-chart-stacked-expanded', 'Area chart: stacked expanded', 'Three series as shares of a whole.',
      (_) => const AreaChartStackedExpandedDemo()),
  Demo('area-chart-icons', 'Area chart: icons', 'Icons in place of swatches in the legend and tooltip.', (_) => const AreaChartIconsDemo()),
  Demo('area-chart-gradient', 'Area chart: gradient', 'Stacked areas with a fading gradient fill.', (_) => const AreaChartGradientDemo()),
  Demo('area-chart-axes', 'Area chart: axes', 'A vertical axis with three ticks.', (_) => const AreaChartAxesDemo()),
  Demo('style-utilities', 'Styling', 'Utility classes and the typed API, side by side.', (_) => const StyleUtilitiesDemo()),
  Demo('travel-dashboard', 'Travel dashboard', 'Map, route, countdown, itinerary and fares in a draggable sheet.',
      (_) => const TravelDashboard(), fullBleed: true),
];

Demo? demoById(String? id) {
  for (final d in demos) {
    if (d.id == id) return d;
  }
  return null;
}
