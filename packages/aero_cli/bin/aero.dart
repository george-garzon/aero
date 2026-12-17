import 'dart:io';

import 'package:aero_cli/aero_cli.dart';

Future<void> main(List<String> args) async {
  exitCode = await runAero(args);
}
