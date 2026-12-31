import '../screens/logbook/logbook_app.dart';
import '../screens/travel/travel_dashboard.dart';
import 'accordion_expandable_card.dart';
import 'accordion_faq.dart';
import 'action_sheet_share.dart';
import 'activity_grid_habit.dart';
import 'alert_variants.dart';
import 'area_chart_axes.dart';
import 'area_chart_default.dart';
import 'area_chart_gradient.dart';
import 'area_chart_icons.dart';
import 'area_chart_interactive.dart';
import 'area_chart_legend.dart';
import 'area_chart_linear.dart';
import 'area_chart_pace.dart';
import 'area_chart_stacked.dart';
import 'area_chart_stacked_expanded.dart';
import 'area_chart_step.dart';
import 'avatar_people.dart';
import 'badge_variants.dart';
import 'bar_chart_goal.dart';
import 'bar_chart_horizontal.dart';
import 'bar_chart_interactive.dart';
import 'bottom_sheet_basic.dart';
import 'bottom_sheet_controller.dart';
import 'button_group.dart';
import 'button_states.dart';
import 'button_variants.dart';
import 'card_basic.dart';
import 'card_selectable.dart';
import 'carousel_featured.dart';
import 'checkbox_extras.dart';
import 'checkbox_glass.dart';
import 'chips_filters.dart';
import 'chips_glass.dart';
import 'context_menu_preview.dart';
import 'day_dots_streak.dart';
import 'dialog_async.dart';
import 'dialog_confirm.dart';
import 'dialog_full_screen.dart';
import 'empty_state_trips.dart';
import 'entry_table_sets.dart';
import 'glass_map.dart';
import 'glass_split.dart';
import 'glass_surfaces.dart';
import 'icon_tile_hues.dart';
import 'input_form.dart';
import 'input_notes.dart';
import 'line_chart_multiple.dart';
import 'list_settings.dart';
import 'menu_actions.dart';
import 'nav_bar_actions.dart';
import 'nav_bar_detached.dart';
import 'nav_bar_floating.dart';
import 'otp_field_verify.dart';
import 'package:flutter/widgets.dart';
import 'pie_chart_basic.dart';
import 'pie_chart_donut.dart';
import 'popover_fare.dart';
import 'progress_variants.dart';
import 'radio_group_fares.dart';
import 'rating_review.dart';
import 'refresh_inbox.dart';
import 'scaffold_tabs.dart';
import 'scroll_edge_lists.dart';
import 'section_header_variants.dart';
import 'select_country.dart';
import 'select_glass.dart';
import 'separator_basic.dart';
import 'session_bar_timer.dart';
import 'skeleton_loading.dart';
import 'slider_filters.dart';
import 'slider_glass.dart';
import 'sparkline_trends.dart';
import 'stat_glass.dart';
import 'stat_goal.dart';
import 'stat_tiles.dart';
import 'stepper_glass.dart';
import 'stepper_passengers.dart';
import 'style_utilities.dart';
import 'swipe_actions_inbox.dart';
import 'switch_glass.dart';
import 'switch_settings.dart';
import 'switch_variants.dart';
import 'tabs_basic.dart';
import 'tabs_underline.dart';
import 'timeline_flight.dart';
import 'toast_feedback.dart';
import 'toast_loading.dart';
import 'toggle_group_glass.dart';
import 'toggle_group_views.dart';
import 'toolbar_session.dart';
import 'tooltip_toolbar.dart';
import 'top_bar_large.dart';
import 'week_strip_journal.dart';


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
  Demo('glass-split', 'Glass: merge and part', 'A glass button that parts into three, like a drop.', (_) => const GlassSplitDemo()),
  Demo('switch-glass', 'Glass switch', 'The knob is a clear lens while held.', (_) => const SwitchGlassDemo()),
  Demo('checkbox-glass', 'Glass checkbox', 'The box rises under a glass cap while held.', (_) => const CheckboxGlassDemo()),
  Demo('slider-glass', 'Glass slider', 'The thumb is a clear lens while dragged.', (_) => const SliderGlassDemo()),
  Demo('chips-glass', 'Glass chips', 'Glass chips over a photo or a map.', (_) => const ChipsGlassDemo()),
  Demo('stepper-glass', 'Glass stepper', 'A glass stepper over a photo or a map.', (_) => const StepperGlassDemo()),
  Demo('toggle-group-glass', 'Glass toggle group', 'Glass toggles over a map.', (_) => const ToggleGroupGlassDemo()),
  Demo('select-glass', 'Glass select', 'A glass field and a glass sheet.', (_) => const SelectGlassDemo()),
  Demo('stat-glass', 'Glass stat', 'A glass stat over a photo.', (_) => const StatGlassDemo()),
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
  Demo('slider-filters', 'Slider', 'A price range, a stepped glass slider and a small continuous one.', (_) => const SliderFiltersDemo()),
  Demo('radio-group-fares', 'Radio group', 'Fare cards with prices and a plain seat list.', (_) => const RadioGroupFaresDemo()),
  Demo('stepper-passengers', 'Stepper', 'Passenger counts; hold to step faster.', (_) => const StepperPassengersDemo()),
  Demo('toggle-group-views', 'Toggle group', 'A sliding view switcher and joined amenity toggles.', (_) => const ToggleGroupViewsDemo()),
  Demo('select-country', 'Select', 'A searchable country sheet and a short cabin list.', (_) => const SelectCountryDemo()),
  Demo('otp-field-verify', 'OTP field', 'A six-digit code that shakes when wrong.', (_) => const OtpFieldVerifyDemo()),
  Demo('chips-filters', 'Chips', 'Scrolling filter chips, a single choice and a tag field.', (_) => const ChipsFiltersDemo()),
  Demo('rating-review', 'Rating', 'Half-star rating and a read-only average.', (_) => const RatingReviewDemo()),
  Demo('popover-fare', 'Popover', 'A fare breakdown anchored to its button.', (_) => const PopoverFareDemo()),
  Demo('menu-actions', 'Menu', 'An actions menu and two dropdowns.', (_) => const MenuActionsDemo()),
  Demo('tooltip-toolbar', 'Tooltip', 'Icon buttons with tooltips on long-press, hover or focus.', (_) => const TooltipToolbarDemo()),
  Demo('context-menu-preview', 'Context menu', 'Long-press a card: it lifts over a blurred backdrop.', (_) => const ContextMenuPreviewDemo()),
  Demo('action-sheet-share', 'Action sheet', 'Share choices with a destructive action and Cancel.', (_) => const ActionSheetShareDemo()),
  Demo('alert-variants', 'Alert', 'A dismissible warning, a success and an inline error.', (_) => const AlertVariantsDemo()),
  Demo('progress-variants', 'Progress', 'Bar, ring, steps and a meter.', (_) => const ProgressVariantsDemo()),
  Demo('empty-state-trips', 'Empty state', 'No trips yet, and the failed-load variant.', (_) => const EmptyStateTripsDemo()),
  Demo('list-settings', 'List', 'A grouped settings screen with icon chips, toggle rows, values and a destructive row.', (_) => const ListSettingsDemo()),
  Demo('swipe-actions-inbox', 'Swipe actions', 'Swipe a trip left to delete or mute, right to pin. A long swipe deletes.', (_) => const SwipeActionsInboxDemo()),
  Demo('accordion-faq', 'Accordion', 'Baggage questions on a card, one open at a time.', (_) => const AccordionFaqDemo()),
  Demo('accordion-expandable-card', 'Expandable card', 'Trip cards that open on a bouncy spring to show the itinerary.', (_) => const AccordionExpandableCardDemo()),
  Demo('separator-basic', 'Separator', 'Labelled, inset and vertical hairlines.', (_) => const SeparatorBasicDemo()),
  Demo('top-bar-large', 'Top bar', 'A large title collapses into a bar that turns to glass.', (_) => const TopBarLargeDemo(), fullBleed: true),
  Demo('scaffold-tabs', 'Scaffold', 'Top bar, list under glass, floating nav bar.', (_) => const ScaffoldTabsDemo(), fullBleed: true),
  Demo('carousel-featured', 'Carousel', 'Snapping slides with page dots and autoplay.', (_) => const CarouselFeaturedDemo()),
  Demo('refresh-inbox', 'Pull to refresh', 'Pull down, or press Refresh, to fetch messages.', (_) => const RefreshInboxDemo(), fullBleed: true),
  Demo('scroll-edge-lists', 'Scroll edge', 'Edges fade or blur only where there is more to scroll.', (_) => const ScrollEdgeListsDemo()),
  Demo('bar-chart-interactive', 'Bar chart', 'Grouped columns with a legend; tap a month to select it.', (_) => const BarChartInteractiveDemo()),
  Demo('bar-chart-horizontal', 'Bar chart: horizontal and negative', 'Horizontal bars with a value axis, and stacked revenue over refunds.', (_) => const BarChartHorizontalDemo()),
  Demo('line-chart-multiple', 'Line chart', 'Two lines with dots and a dashed target; the data swap morphs the lines.', (_) => const LineChartMultipleDemo()),
  Demo('pie-chart-donut', 'Pie chart: donut', 'A donut with the total in its hole; tap a slice and it pops out.', (_) => const PieChartDonutDemo()),
  Demo('pie-chart-basic', 'Pie chart', 'A pie with a tooltip showing each share and value.', (_) => const PieChartBasicDemo()),
  Demo('avatar-people', 'Avatar', 'Sizes, presence, a ring, a rounded place avatar and a +N group.', (_) => const AvatarPeopleDemo()),
  Demo('stat-tiles', 'Stat', 'Numbers that count up, with deltas, sparklines and a compact row.', (_) => const StatTilesDemo()),
  Demo('sparkline-trends', 'Sparkline', 'Line, area and bar sparklines beside their numbers.', (_) => const SparklineTrendsDemo()),
  Demo('timeline-flight', 'Timeline', "A flight's status; the connector grows to the current step.", (_) => const TimelineFlightDemo()),
  Demo('button-group', 'Button group', 'Joined groups, a destructive outline, xs size and tinted glass.', (_) => const ButtonGroupDemo()),
  Demo('card-selectable', 'Card: selectable', 'Fare cards picked from a set, and a card with a media header.', (_) => const CardSelectableDemo()),
  Demo('input-notes', 'Input: text area', 'A text area that grows with its text, with a character counter.', (_) => const InputNotesDemo()),
  Demo('switch-variants', 'Switch variants', 'Label rows, a small switch, and loading while a change saves.', (_) => const SwitchVariantsDemo()),
  Demo('nav-bar-actions', 'Navigation bar: actions', 'Badge counts, a centre action, and hide on scroll.', (_) => const NavBarActionsDemo(), fullBleed: true),
  Demo('tabs-underline', 'Tabs: underline', 'Underline tabs and a scrollable row of many tabs.', (_) => const TabsUnderlineDemo()),
  Demo('bottom-sheet-controller', 'Bottom sheet: controller', 'Pinned header and footer; a controller expands and closes it.', (_) => const BottomSheetControllerDemo()),
  Demo('dialog-async', 'Dialog: tones and async', 'Alert tones and an action that waits, fails and shakes.', (_) => const DialogAsyncDemo()),
  Demo('dialog-full-screen', 'Dialog: full screen', 'A full-screen form whose Save waits for its request.', (_) => const DialogFullScreenDemo()),
  Demo('toast-loading', 'Toast: loading', 'A loading toast that resolves to success or error.', (_) => const ToastLoadingDemo()),
  Demo('icon-tile-hues', 'Icon tile', 'Eight theme-derived hues in a list.', (_) => const IconTileHuesDemo()),
  Demo('section-header-variants', 'Section header', 'A quiet title with a detail, and a prominent one with a pill action.', (_) => const SectionHeaderVariantsDemo()),
  Demo('activity-grid-habit', 'Activity grid', 'A square per day; tap or scrub to read one.', (_) => const ActivityGridHabitDemo()),
  Demo('week-strip-journal', 'Week strip', 'Swipe between weeks and pick a day.', (_) => const WeekStripJournalDemo()),
  Demo('day-dots-streak', 'Day dots', 'A streak and a week of done days.', (_) => const DayDotsStreakDemo()),
  Demo('entry-table-sets', 'Entry table', 'Edit numbers, check sets off, add and remove rows.', (_) => const EntryTableSetsDemo()),
  Demo('session-bar-timer', 'Session bar', 'A running session with pause and discard.', (_) => const SessionBarTimerDemo()),
  Demo('toolbar-session', 'Toolbar', 'A floating bar of actions, one of them a toggle.', (_) => const ToolbarSessionDemo()),
  Demo('nav-bar-detached', 'Navigation bar: detached action', 'A grey selection pill and a separate round button that hide together on scroll.', (_) => const NavBarDetachedDemo(), fullBleed: true),
  Demo('stat-goal', 'Stat: goal', 'A unit, a goal bar, a heavy streak numeral and a row of figures.', (_) => const StatGoalDemo()),
  Demo('area-chart-pace', 'Area chart: pace', 'Today against a usual day and a goal; the line stops at the current hour.', (_) => const AreaChartPaceDemo()),
  Demo('bar-chart-goal', 'Bar chart: goal', 'Bars colored by whether they reached the goal.', (_) => const BarChartGoalDemo()),
  Demo('style-utilities', 'Styling', 'Utility classes and the typed API, side by side.', (_) => const StyleUtilitiesDemo()),
  Demo('travel-dashboard', 'Travel dashboard', 'Map, route, countdown, itinerary and fares in a draggable sheet.',
      (_) => const TravelDashboard(), fullBleed: true),
  Demo('logbook', 'Logbook', 'A tracker app: today, training, progress and a plan, in the logbook preset.', (_) => const LogbookApp(), fullBleed: true),
  Demo('logbook-home', 'Logbook: home', 'The logbook app opened on its home screen.', (_) => const LogbookApp(initial: LogbookScreen.home), fullBleed: true),
  Demo('logbook-session', 'Logbook: session', 'The logbook app opened on its session screen.', (_) => const LogbookApp(initial: LogbookScreen.session), fullBleed: true),
  Demo('logbook-progress', 'Logbook: progress', 'The logbook app opened on its progress screen.', (_) => const LogbookApp(initial: LogbookScreen.progress), fullBleed: true),
  Demo('logbook-plan', 'Logbook: plan', 'The logbook app opened on its plan screen.', (_) => const LogbookApp(initial: LogbookScreen.plan), fullBleed: true),
];

Demo? demoById(String? id) {
  for (final d in demos) {
    if (d.id == id) return d;
  }
  return null;
}
