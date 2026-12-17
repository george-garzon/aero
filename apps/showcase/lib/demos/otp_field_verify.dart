import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/widgets.dart';

/// A six-digit code in two groups. Any code but 246810 shakes with an error.
class OtpFieldVerifyDemo extends StatefulWidget {
  const OtpFieldVerifyDemo({super.key});

  @override
  State<OtpFieldVerifyDemo> createState() => _OtpFieldVerifyDemoState();
}

class _OtpFieldVerifyDemoState extends State<OtpFieldVerifyDemo> {
  String? error;
  bool verified = false;

  void verify(String code) {
    setState(() {
      verified = code == '246810';
      error = verified ? null : 'That code didn’t match. Try 246810.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-4 items-center',
        children: [
          const AeroBox(
            className: 'gap-1 items-center',
            children: [
              AeroText('Check your messages', className: 'text-lg font-semibold'),
              AeroText('We sent a code to +351 •••• 482.', className: 'text-sm text-muted text-center'),
            ],
          ),
          AeroOtpField(
            length: 6,
            groupSize: 3,
            error: error,
            helper: verified ? 'Verified. Welcome back.' : null,
            onChanged: (_) {
              if (error != null || verified) {
                setState(() {
                  error = null;
                  verified = false;
                });
              }
            },
            onCompleted: verify,
          ),
        ],
      ),
    );
  }
}
