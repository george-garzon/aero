import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import 'diff.dart';
import 'installer.dart';
import 'project.dart';
import 'registry.dart';

const cliVersion = '0.1.0-dev.1';

/// Where the CLI reads and writes. Injected by tests.
class AeroIO {
  AeroIO({StringSink? out, StringSink? err, String? cwd, Map<String, String>? env})
      : out = out ?? stdout,
        err = err ?? stderr,
        cwd = cwd ?? Directory.current.path,
        env = env ?? Platform.environment;

  final StringSink out;
  final StringSink err;
  final String cwd;
  final Map<String, String> env;
}

/// Runs the `aero` command. Returns the exit code: 0 success, 1 failure, 64 usage.
Future<int> runAero(List<String> args, {AeroIO? io}) async {
  final ctx = io ?? AeroIO();
  final runner = CommandRunner<int>('aero', 'Install Aero components into a Flutter app as source you own.')
    ..argParser.addOption('registry', help: 'Path to a registry manifest or its directory. Defaults to the one in the Aero repository.')
    ..argParser.addOption('cwd', help: 'Run as if started in this directory.', hide: true)
    ..argParser.addFlag('version', negatable: false, help: 'Print the CLI version.')
    ..addCommand(_InitCommand(ctx))
    ..addCommand(_AddCommand(ctx))
    ..addCommand(_ListCommand(ctx))
    ..addCommand(_DiffCommand(ctx))
    ..addCommand(_DoctorCommand(ctx));
  try {
    final parsed = runner.parse(args);
    if (parsed['version'] == true) {
      ctx.out.writeln('aero $cliVersion');
      return 0;
    }
    return await runner.runCommand(parsed) ?? 0;
  } on UsageException catch (e) {
    ctx.err.writeln(e);
    return 64;
  } on RegistryException catch (e) {
    ctx.err.writeln('✗ $e');
    return 1;
  } on ProjectException catch (e) {
    ctx.err.writeln('✗ $e');
    return 1;
  }
}

abstract class _AeroCommand extends Command<int> {
  _AeroCommand(this.io);
  final AeroIO io;

  String get workingDir => (globalResults?['cwd'] as String?) ?? io.cwd;

  Future<Registry> loadRegistry([AeroProject? project]) async {
    final explicit = globalResults?['registry'] as String?;
    var location = explicit ?? io.env['AERO_REGISTRY'];
    if (location == null && project?.config.registry != null) {
      location = p.join(project!.root, project.config.registry);
    }
    location ??= await Registry.defaultManifest();
    return Registry.load(location);
  }

  AeroProject findProject() => AeroProject.find(workingDir);

  void printPlan(InstallPlan plan) {
    const labels = {
      PlanAction.create: 'create   ',
      PlanAction.unchanged: 'unchanged',
      PlanAction.update: 'update   ',
      PlanAction.modified: 'modified ',
      PlanAction.untracked: 'exists   ',
    };
    io.out.writeln('Items: ${plan.items.map((i) => i.id).join(', ')}');
    for (final f in plan.files) {
      io.out.writeln('  ${labels[f.action]}  ${f.projectPath}');
    }
  }

  /// Plans, reports, and applies an install. Shared by init and add.
  int install(AeroProject project, Registry registry, List<String> ids, {required bool dryRun, required bool overwrite}) {
    final plan = planInstall(project, registry, ids);
    printPlan(plan);
    if (plan.missingPackages.isNotEmpty) {
      io.out.writeln('These items import packages your app does not depend on yet:');
      io.out.writeln('  flutter pub add ${plan.missingPackages.join(' ')}');
    }
    if (plan.missingShaders.isNotEmpty) printShaderHelp(plan.missingShaders);
    final conflicts = plan.conflicts;
    if (conflicts.isNotEmpty) {
      io.out.writeln('');
      for (final c in conflicts) {
        final why = switch (c.action) {
          PlanAction.modified => 'changed locally since aero installed it',
          PlanAction.update => 'unchanged locally; the registry has a newer version',
          _ => 'exists and was not installed by aero',
        };
        io.out.writeln('  ! ${c.projectPath}: $why');
      }
      if (!overwrite) {
        io.err.writeln('✗ Nothing was written. Review with `aero diff <item>`, then re-run with --overwrite to replace these files.');
        return 1;
      }
    }
    if (dryRun) {
      io.out.writeln('Dry run: nothing was written.');
      return 0;
    }
    if (!plan.hasWrites && project.initialized) {
      io.out.writeln('✓ Already up to date.');
      return 0;
    }
    applyPlan(project, plan, overwrite: overwrite);
    final written = plan.files.where((f) => f.action != PlanAction.unchanged).length;
    io.out.writeln('✓ Wrote $written file(s). Import them with:');
    io.out.writeln("  import 'package:${_packageName(project)}/${p.posix.relative(p.posix.join(project.config.dir, 'aero.dart'), from: 'lib')}';");
    return 0;
  }

  /// Aero does not edit pubspec.yaml; it says what to add.
  void printShaderHelp(List<String> shaders) {
    io.out.writeln('Glass bends light with a shader. To turn that on, add it to pubspec.yaml (without it, glass is plain blur):');
    io.out.writeln('  flutter:');
    io.out.writeln('    shaders:');
    for (final s in shaders) {
      io.out.writeln('      - $s');
    }
  }

  String _packageName(AeroProject project) =>
      RegExp(r'^name:\s*([A-Za-z0-9_]+)', multiLine: true).firstMatch(project.pubspec)?.group(1) ?? '<your_app>';
}

class _InitCommand extends _AeroCommand {
  _InitCommand(super.io) {
    argParser
      ..addOption('dir', defaultsTo: 'lib/aero', help: 'Where Aero files go, under lib/.')
      ..addFlag('dry-run', negatable: false, help: 'Show what would be written.')
      ..addFlag('overwrite', negatable: false, help: 'Replace files that differ from the registry.');
  }

  @override
  String get name => 'init';
  @override
  String get description => 'Set up Aero in this Flutter app: writes aero.json and installs the core (tokens, themes, styling, motion).';

  @override
  Future<int> run() async {
    final project = findProject();
    final results = argResults!;
    if (!project.initialized) {
      // Validates the directory the same way a loaded config does.
      project.config = AeroConfig.fromJson({'dir': results['dir']});
    } else {
      io.out.writeln('aero.json already exists; checking the core.');
    }
    final registry = await loadRegistry(project);
    final core = registry.items.where((i) => i.type == 'core').map((i) => i.id).toList();
    return install(project, registry, core, dryRun: results['dry-run'] as bool, overwrite: results['overwrite'] as bool);
  }
}

class _AddCommand extends _AeroCommand {
  _AddCommand(super.io) {
    argParser
      ..addFlag('dry-run', negatable: false, help: 'Show what would be written.')
      ..addFlag('overwrite', negatable: false, help: 'Replace files that differ from the registry (see `aero diff`).');
  }

  @override
  String get name => 'add';
  @override
  String get description => 'Copy components and their dependencies into your app.';
  @override
  String get invocation => 'aero add <item> [<item>...]';

  @override
  Future<int> run() async {
    final ids = argResults!.rest;
    if (ids.isEmpty) usageException('Name at least one item. See `aero list`.');
    final project = findProject();
    if (!project.initialized) {
      io.err.writeln('✗ This app has no aero.json yet. Run `aero init` first.');
      return 1;
    }
    final registry = await loadRegistry(project);
    return install(project, registry, ids, dryRun: argResults!['dry-run'] as bool, overwrite: argResults!['overwrite'] as bool);
  }
}

class _ListCommand extends _AeroCommand {
  _ListCommand(super.io) {
    argParser.addFlag('json', negatable: false, help: 'Machine-readable output.');
  }

  @override
  String get name => 'list';
  @override
  String get description => 'List the items in the registry.';

  @override
  Future<int> run() async {
    AeroProject? project;
    try {
      project = findProject();
    } on ProjectException {
      project = null; // Listing works outside a project too.
    }
    final registry = await loadRegistry(project);
    final installed = project?.config.installed ?? const {};
    if (argResults!['json'] == true) {
      io.out.writeln(const JsonEncoder.withIndent('  ').convert([
        for (final i in registry.items)
          {
            'id': i.id,
            'type': i.type,
            'title': i.title,
            'description': i.description,
            'status': i.status,
            'version': i.version,
            'registryDependencies': i.registryDependencies,
            'installed': installed.containsKey(i.id),
          },
      ]));
      return 0;
    }
    final width = registry.items.map((i) => i.id.length).reduce((a, b) => a > b ? a : b);
    for (final i in registry.items) {
      final mark = installed.containsKey(i.id) ? '✓' : ' ';
      io.out.writeln('$mark ${i.id.padRight(width)}  ${i.status.padRight(12)} ${i.description}');
    }
    return 0;
  }
}

class _DiffCommand extends _AeroCommand {
  _DiffCommand(super.io);

  @override
  String get name => 'diff';
  @override
  String get description => 'Show how your copy of an item differs from the registry.';
  @override
  String get invocation => 'aero diff <item>';

  @override
  Future<int> run() async {
    if (argResults!.rest.length != 1) usageException('Name exactly one item.');
    final id = argResults!.rest.single;
    final project = findProject();
    final registry = await loadRegistry(project);
    final item = registry[id] ?? (throw RegistryException('Unknown item "$id".'));
    var differences = 0;
    for (final f in item.files) {
      final projectPath = project.projectPathOf(f);
      final local = File(project.resolveInside(projectPath));
      final upstream = normalizeNewlines(File(registry.sourcePath(f)).readAsStringSync());
      if (!local.existsSync()) {
        io.out.writeln('$projectPath: not installed');
        differences++;
        continue;
      }
      final mine = normalizeNewlines(local.readAsStringSync());
      final recorded = project.config.recordedHash(projectPath);
      final edited = recorded != null && recorded != sha256Of(mine);
      final d = unifiedDiff(mine, upstream, fromLabel: '$projectPath (yours${edited ? ', edited' : ''})', toLabel: '${f.source} (registry ${item.version})');
      if (d.isEmpty) {
        io.out.writeln('$projectPath: identical to the registry');
      } else {
        differences++;
        io.out.write(d);
      }
    }
    if (differences > 0) io.out.writeln('\nTo take the registry version: aero add $id --overwrite');
    return 0;
  }
}

class _DoctorCommand extends _AeroCommand {
  _DoctorCommand(super.io);

  @override
  String get name => 'doctor';
  @override
  String get description => 'Check the project, aero.json, the registry and installed files.';

  @override
  Future<int> run() async {
    var problems = 0;
    void ok(String s) => io.out.writeln('✓ $s');
    void warn(String s) => io.out.writeln('! $s');
    void bad(String s) {
      problems++;
      io.out.writeln('✗ $s');
    }

    io.out.writeln('aero $cliVersion on Dart ${Platform.version.split(' ').first}');
    final AeroProject project;
    try {
      project = findProject();
      ok('Flutter project at ${project.root}');
    } on ProjectException catch (e) {
      bad(e.message);
      return 1;
    }
    Registry? registry;
    try {
      registry = await loadRegistry(project);
      ok('Registry "${registry.name}" ${registry.version}: ${registry.items.length} items (${registry.manifestPath})');
    } on RegistryException catch (e) {
      bad(e.message);
    }
    if (!project.initialized) {
      warn('No aero.json. Run `aero init`.');
      return problems == 0 ? 0 : 1;
    }
    ok('aero.json: components in ${project.config.dir}, ${project.config.installed.length} item(s) installed');
    for (final e in project.config.installed.entries) {
      for (final f in e.value.files.entries) {
        final file = File(p.join(project.root, f.key));
        if (!file.existsSync()) {
          bad('${e.key}: ${f.key} is missing. Restore it with `aero add ${e.key} --overwrite`.');
        } else if (sha256Of(normalizeNewlines(file.readAsStringSync())) != f.value) {
          warn('${e.key}: ${f.key} was edited locally (fine; `aero diff ${e.key}` shows how).');
        }
      }
      final latest = registry?[e.key];
      if (registry != null && latest == null) {
        warn('${e.key} is installed but no longer in the registry.');
      } else if (latest != null && latest.version != e.value.version) {
        warn('${e.key}: installed ${e.value.version}, registry has ${latest.version}.');
      }
    }
    final shaders = undeclaredShaders(project.pubspec, [for (final i in project.config.installed.values) ...i.files.keys]);
    for (final s in shaders) {
      warn('$s is not listed under `flutter: shaders:` in pubspec.yaml, so glass draws as plain blur.');
    }
    final barrel = File(p.join(project.root, project.config.dir, 'aero.dart'));
    barrel.existsSync() ? ok('Barrel ${p.posix.join(project.config.dir, 'aero.dart')} present') : warn('No ${p.posix.join(project.config.dir, 'aero.dart')} barrel; `aero add` recreates it.');
    io.out.writeln(problems == 0 ? 'No problems found.' : '$problems problem(s) found.');
    return problems == 0 ? 0 : 1;
  }
}
