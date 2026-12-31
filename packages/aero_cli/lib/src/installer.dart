import 'dart:io';

import 'package:path/path.dart' as p;

import 'project.dart';
import 'registry.dart';

enum PlanAction {
  /// New file.
  create,

  /// Already there, byte for byte.
  unchanged,

  /// Installed by aero and untouched since, but the registry has a newer version.
  update,

  /// Changed locally since aero wrote it.
  modified,

  /// Exists, but aero did not write it.
  untracked,
}

class PlannedFile {
  PlannedFile({required this.item, required this.projectPath, required this.absolutePath, required this.content, required this.action});

  final String item;
  final String projectPath;
  final String absolutePath;
  final String content;
  final PlanAction action;

  /// Writing this file would replace content the user has or might have.
  bool get isConflict => action == PlanAction.update || action == PlanAction.modified || action == PlanAction.untracked;
}

class InstallPlan {
  InstallPlan({required this.items, required this.files, required this.missingPackages, this.missingShaders = const []});

  final List<RegistryItem> items;
  final List<PlannedFile> files;

  /// Pub packages the items import that the project's pubspec lacks.
  final List<String> missingPackages;

  /// Shader files that the project's pubspec does not list yet.
  final List<String> missingShaders;

  List<PlannedFile> get conflicts => files.where((f) => f.isConflict).toList();
  bool get hasWrites => files.any((f) => f.action != PlanAction.unchanged);
}

/// Works out what installing [ids] (and their dependencies) would do. Reads
/// only; nothing is written.
InstallPlan planInstall(AeroProject project, Registry registry, List<String> ids) {
  final items = registry.resolve(ids);
  final files = <PlannedFile>[];
  for (final item in items) {
    for (final f in item.files) {
      final source = File(registry.sourcePath(f));
      if (!source.existsSync()) throw RegistryException('Registry file missing: ${f.source}');
      final content = normalizeNewlines(source.readAsStringSync());
      final projectPath = project.projectPathOf(f);
      final absolute = project.resolveInside(projectPath);
      final existing = File(absolute);
      PlanAction action;
      if (!existing.existsSync()) {
        action = PlanAction.create;
      } else {
        final current = normalizeNewlines(existing.readAsStringSync());
        final recorded = project.config.recordedHash(projectPath);
        if (current == content) {
          action = PlanAction.unchanged;
        } else if (recorded == null) {
          action = PlanAction.untracked;
        } else if (recorded == sha256Of(current)) {
          action = PlanAction.update;
        } else {
          action = PlanAction.modified;
        }
      }
      files.add(PlannedFile(item: item.id, projectPath: projectPath, absolutePath: absolute, content: content, action: action));
    }
  }
  files.sort((a, b) => a.projectPath.compareTo(b.projectPath));
  final pubspec = project.pubspec;
  final missing = {
    for (final i in items)
      for (final d in i.dependencies)
        if (!RegExp('^\\s+${RegExp.escape(d)}:', multiLine: true).hasMatch(pubspec)) d,
  }.toList()
    ..sort();
  return InstallPlan(items: items, files: files, missingPackages: missing, missingShaders: undeclaredShaders(pubspec, files.map((f) => f.projectPath)));
}

/// The `.frag` files among [paths] that [pubspec] does not list. Flutter only
/// compiles shaders that are listed.
List<String> undeclaredShaders(String pubspec, Iterable<String> paths) => [
      for (final path in paths)
        if (path.endsWith('.frag') &&
            !RegExp('^\\s*-\\s*[\'"]?${RegExp.escape(path)}[\'"]?\\s*(#.*)?\$', multiLine: true).hasMatch(pubspec))
          path,
    ];

/// Writes the plan. Conflicting files are written only with [overwrite].
/// Records every file in `aero.json` and keeps the barrel file current.
void applyPlan(AeroProject project, InstallPlan plan, {required bool overwrite}) {
  if (!overwrite && plan.conflicts.isNotEmpty) {
    throw ProjectException('Refusing to replace ${plan.conflicts.length} file(s) without --overwrite.');
  }
  for (final f in plan.files) {
    if (f.action == PlanAction.unchanged) continue;
    final file = File(f.absolutePath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(f.content);
  }
  for (final item in plan.items) {
    project.config.installed[item.id] = InstalledItem(
      version: item.version,
      files: {
        for (final f in plan.files.where((f) => f.item == item.id)) f.projectPath: sha256Of(f.content),
      },
    );
  }
  _updateBarrel(project, plan);
  project.saveConfig();
}

/// `lib/aero/aero.dart` exports everything installed. Lines are only ever
/// added, so edits to the file survive.
void _updateBarrel(AeroProject project, InstallPlan plan) {
  final path = p.posix.join(project.config.dir, 'aero.dart');
  final file = File(project.resolveInside(path));
  var text = file.existsSync()
      ? normalizeNewlines(file.readAsStringSync())
      : '// Aero components installed in this app. Import this one file:\n'
          '//   import \'package:<your_app>/${p.posix.relative(path, from: 'lib')}\';\n'
          '// `aero add` appends exports here; it never removes lines.\n\n';
  final exports = <String>[
    for (final item in project.config.installed.keys.toList()..sort())
      for (final f in project.config.installed[item]!.files.keys.toList()..sort())
        if (f.endsWith('.dart')) "export '${p.posix.relative(f, from: project.config.dir)}';",
  ];
  final missing = exports.where((e) => !text.contains(e)).toList();
  if (missing.isEmpty && file.existsSync()) return;
  if (text.isNotEmpty && !text.endsWith('\n')) text += '\n';
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(text + missing.map((e) => '$e\n').join());
}
