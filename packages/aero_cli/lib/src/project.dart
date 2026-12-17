import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'registry.dart';

class ProjectException implements Exception {
  ProjectException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// What was installed, recorded in `aero.json` at the project root.
class InstalledItem {
  InstalledItem({required this.version, required this.files});

  final String version;

  /// Project-relative path → SHA-256 of the content aero wrote.
  final Map<String, String> files;

  Map<String, Object?> toJson() => {'version': version, 'files': Map.fromEntries(files.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))};
}

class AeroConfig {
  AeroConfig({this.dir = 'lib/aero', this.registry, Map<String, InstalledItem>? installed}) : installed = installed ?? {};

  static const fileName = 'aero.json';

  /// Where components land, relative to the project root. Must be under `lib/`.
  final String dir;

  /// A registry location to use instead of the default.
  final String? registry;
  final Map<String, InstalledItem> installed;

  factory AeroConfig.fromJson(Object? json) {
    if (json is! Map<String, Object?>) throw ProjectException('$fileName must be a JSON object.');
    final dir = json['dir'] ?? 'lib/aero';
    if (dir is! String) throw ProjectException('$fileName: "dir" must be a string.');
    final problem = unsafeRelativePath(dir);
    if (problem != null || !(dir == 'lib' || dir.startsWith('lib/'))) {
      throw ProjectException('$fileName: "dir" must be a relative path under lib/ (${problem ?? 'got "$dir"'}).');
    }
    final registry = json['registry'];
    if (registry != null && registry is! String) throw ProjectException('$fileName: "registry" must be a string.');
    final installed = <String, InstalledItem>{};
    final raw = json['installed'] ?? const <String, Object?>{};
    if (raw is! Map<String, Object?>) throw ProjectException('$fileName: "installed" must be an object.');
    for (final e in raw.entries) {
      final v = e.value;
      if (v is! Map<String, Object?> || v['files'] is! Map<String, Object?>) {
        throw ProjectException('$fileName: installed["${e.key}"] is malformed.');
      }
      installed[e.key] = InstalledItem(
        version: v['version'] is String ? v['version'] as String : '?',
        files: (v['files'] as Map<String, Object?>).map((k, h) => MapEntry(k, '$h')),
      );
    }
    return AeroConfig(dir: dir, registry: registry as String?, installed: installed);
  }

  Map<String, Object?> toJson() => {
        'version': 1,
        'dir': dir,
        if (registry != null) 'registry': registry,
        'installed': Map.fromEntries((installed.entries.toList()..sort((a, b) => a.key.compareTo(b.key))).map((e) => MapEntry(e.key, e.value.toJson()))),
      };

  /// The installed item that owns [projectPath], if any.
  String? ownerOf(String projectPath) {
    for (final e in installed.entries) {
      if (e.value.files.containsKey(projectPath)) return e.key;
    }
    return null;
  }

  String? recordedHash(String projectPath) {
    for (final i in installed.values) {
      final h = i.files[projectPath];
      if (h != null) return h;
    }
    return null;
  }
}

/// A Flutter project aero operates on.
class AeroProject {
  AeroProject(this.root, this.config);

  final String root;
  AeroConfig config;

  File get configFile => File(p.join(root, AeroConfig.fileName));
  bool get initialized => configFile.existsSync();

  /// Walks up from [start] to the nearest `pubspec.yaml` and checks that the
  /// package depends on Flutter.
  static AeroProject find(String start) {
    var dir = p.normalize(p.absolute(start));
    while (true) {
      final pubspec = File(p.join(dir, 'pubspec.yaml'));
      if (pubspec.existsSync()) {
        final text = pubspec.readAsStringSync();
        if (!RegExp(r'^\s+sdk:\s*flutter\s*$', multiLine: true).hasMatch(text)) {
          throw ProjectException('${pubspec.path} is not a Flutter package (no "sdk: flutter" dependency).');
        }
        final project = AeroProject(dir, AeroConfig());
        if (project.initialized) project.config = project._readConfig();
        return project;
      }
      final parent = p.dirname(dir);
      if (parent == dir) throw ProjectException('No pubspec.yaml found in $start or any parent. Run aero inside a Flutter project.');
      dir = parent;
    }
  }

  AeroConfig _readConfig() {
    try {
      return AeroConfig.fromJson(jsonDecode(configFile.readAsStringSync()));
    } on FormatException catch (e) {
      throw ProjectException('${AeroConfig.fileName} is not valid JSON: ${e.message}');
    }
  }

  void saveConfig() {
    configFile.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(config.toJson())}\n');
  }

  String get pubspec => File(p.join(root, 'pubspec.yaml')).readAsStringSync();

  /// The project-relative path a registry target is written to.
  String projectPathOf(RegistryFile f) => p.posix.join(config.dir, f.target);

  /// Absolute path for a project-relative path, refusing anything that would
  /// land outside the project root, including through a symlinked directory.
  String resolveInside(String projectPath) {
    final problem = unsafeRelativePath(projectPath);
    if (problem != null) throw ProjectException('Refusing to write "$projectPath": it $problem');
    final full = p.normalize(p.join(root, projectPath));
    if (!p.isWithin(root, full)) throw ProjectException('Refusing to write outside the project: $projectPath');
    var probe = p.dirname(full);
    while (!Directory(probe).existsSync()) {
      probe = p.dirname(probe);
    }
    final realRoot = Directory(root).resolveSymbolicLinksSync();
    final realProbe = Directory(probe).resolveSymbolicLinksSync();
    if (realProbe != realRoot && !p.isWithin(realRoot, realProbe)) {
      throw ProjectException('Refusing to write "$projectPath": ${p.relative(probe, from: root)} links outside the project.');
    }
    return full;
  }
}

String sha256Of(String content) => sha256.convert(utf8.encode(content)).toString();

/// Line endings normalised, so a checkout with CRLF compares equal.
String normalizeNewlines(String s) => s.replaceAll('\r\n', '\n');
