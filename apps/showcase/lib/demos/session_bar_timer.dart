import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';

/// A reading session in progress. The header and the floating bar share one
/// controller, so pausing in the bar also holds the time above.
class SessionBarTimerDemo extends StatefulWidget {
  const SessionBarTimerDemo({super.key});

  @override
  State<SessionBarTimerDemo> createState() => _SessionBarTimerDemoState();
}

class _SessionBarTimerDemoState extends State<SessionBarTimerDemo> {
  final session = AeroSessionController(initial: const Duration(minutes: 18, seconds: 41));
  bool active = true;
  int opened = 0;

  @override
  void dispose() {
    session.dispose();
    super.dispose();
  }

  void discard() {
    session.pause();
    setState(() => active = false);
  }

  void startAgain() {
    session
      ..reset()
      ..start();
    setState(() => active = true);
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AeroBox(
        className: 'gap-3 items-stretch',
        children: [
          AeroCard(
            child: AeroBox(
              className: 'gap-1',
              children: [
                const AeroText('Time reading', className: 'text-sm text-muted'),
                AeroSessionTime(controller: session, className: 'text-3xl font-bold text-accent'),
                AeroText(
                  !active
                      ? 'Session discarded'
                      : opened == 0
                          ? 'Tap the bar to open the session'
                          : 'Opened $opened ${opened == 1 ? 'time' : 'times'}',
                  className: 'text-sm text-muted',
                ),
              ],
            ),
          ),
          if (active)
            AeroSessionBar(
              title: 'Evening reading',
              controller: session,
              leading: const AeroBox(
                className: 'bg-accent/10 w-[30px] h-[30px] center',
                child: Icon(Icons.menu_book_rounded, size: 18),
              ),
              onPressed: () => setState(() => opened++),
              onDiscard: discard,
            )
          else
            AeroButton('Start a new session', variant: AeroButtonVariant.secondary, onPressed: startAgain),
        ],
      ),
    );
  }
}
