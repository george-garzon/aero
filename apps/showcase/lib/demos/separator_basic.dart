import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// Hairlines: full width, labelled, inset, and vertical between stats.
class SeparatorBasicDemo extends StatelessWidget {
  const SeparatorBasicDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-5',
        children: [
          AeroButton('Continue with email', expand: true, onPressed: () {}),
          const AeroSeparator(label: 'or'),
          AeroButton('Sign in with a passkey', variant: AeroButtonVariant.outline, expand: true, onPressed: () {}),
          const AeroBox(
            className: 'bg-surface rounded-2xl py-1',
            children: [
              _Line('Boarding', '07:15'),
              AeroSeparator(inset: 16),
              _Line('Gate', 'B12'),
              AeroSeparator(inset: 16),
              _Line('Seat', '14A'),
            ],
          ),
          const IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _Stat('17h 40m', 'Duration')),
                AeroSeparator(axis: Axis.vertical),
                Expanded(child: _Stat('1', 'Stop')),
                AeroSeparator(axis: Axis.vertical),
                Expanded(child: _Stat('6,904 mi', 'Distance')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'row gap-3 px-4 py-3',
      children: [
        AeroBox(className: 'flex-1', child: AeroText(label, className: 'text-muted')),
        AeroText(value, className: 'font-semibold tabular-nums'),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AeroBox(
      className: 'items-center gap-0.5 py-1',
      children: [
        AeroText(value, className: 'text-lg font-bold tabular-nums'),
        AeroText(label, className: 'text-xs text-muted'),
      ],
    );
  }
}
