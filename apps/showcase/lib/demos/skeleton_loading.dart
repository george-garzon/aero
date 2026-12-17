import 'dart:async';

import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// Placeholders with the same shape as the content that replaces them.
class SkeletonLoadingDemo extends StatefulWidget {
  const SkeletonLoadingDemo({super.key});

  @override
  State<SkeletonLoadingDemo> createState() => _SkeletonLoadingDemoState();
}

class _SkeletonLoadingDemoState extends State<SkeletonLoadingDemo> {
  bool loading = true;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    reload();
  }

  void reload() {
    setState(() => loading = true);
    timer?.cancel();
    // Stands in for a network request.
    timer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => loading = false);
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4',
        children: [
          AeroCard(
            variant: AeroCardVariant.outlined,
            child: Semantics(
              label: loading ? 'Loading trip' : null,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: loading ? const _Placeholder() : const _Trip(),
              ),
            ),
          ),
          AeroButton('Reload', variant: AeroButtonVariant.secondary, onPressed: loading ? null : reload),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return const AeroBox(
      className: 'gap-4',
      children: [
        AeroBox(
          className: 'row items-center gap-3',
          children: [
            AeroSkeleton.circle(size: 44),
            Expanded(
              child: AeroBox(className: 'gap-2', children: [
                AeroSkeleton(width: 140, height: 14),
                AeroSkeleton(width: 90, height: 12),
              ]),
            ),
          ],
        ),
        AeroSkeletonText(lines: 2),
      ],
    );
  }
}

class _Trip extends StatelessWidget {
  const _Trip();

  @override
  Widget build(BuildContext context) {
    return const AeroBox(
      className: 'gap-4',
      children: [
        AeroBox(
          className: 'row items-center gap-3',
          children: [
            AeroBox(
              className: 'size-11 rounded-full bg-accent/10 text-accent center',
              child: Icon(Icons.flight_takeoff_rounded),
            ),
            Expanded(
              child: AeroBox(className: 'gap-0.5', children: [
                AeroText('Lisbon → Kyoto', className: 'font-semibold'),
                AeroText('12 days to go', className: 'text-sm text-muted'),
              ]),
            ),
          ],
        ),
        AeroText('Two legs via Doha. Seat 14A, one checked bag, lounge access during the layover.',
            className: 'text-sm text-muted'),
      ],
    );
  }
}
