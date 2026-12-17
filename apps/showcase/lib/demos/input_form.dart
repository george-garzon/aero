import 'package:aero_kit/aero_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// A sign-in form that validates on submit (with a password you can reveal),
/// and a search field.
class InputFormDemo extends StatefulWidget {
  const InputFormDemo({super.key});

  @override
  State<InputFormDemo> createState() => _InputFormDemoState();
}

class _InputFormDemoState extends State<InputFormDemo> {
  final email = TextEditingController();
  String? emailError;

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  void submit() {
    final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim());
    setState(() => emailError = ok ? null : 'Enter an email like you@example.com');
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: AutofillGroup(
        child: AeroBox(
          className: 'gap-4',
          children: [
            const AeroInput.search(placeholder: 'Search destinations'),
            AeroInput(
              controller: email,
              label: 'Email',
              placeholder: 'you@example.com',
              helper: 'We send your boarding pass here.',
              error: emailError,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              clearable: true,
              onChanged: (_) {
                if (emailError != null) setState(() => emailError = null);
              },
            ),
            AeroInput(
              label: 'Password',
              obscureText: true,
              revealable: true,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => submit(),
            ),
            AeroButton('Sign in', expand: true, onPressed: submit),
          ],
        ),
      ),
    );
  }
}
