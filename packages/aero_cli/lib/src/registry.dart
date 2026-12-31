import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

/// A problem with a registry manifest or a request against it.
class RegistryException implements Exception {
  RegistryException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// One file of a registry item: where it comes from and where it lands,
/// relative to the configured components directory (`lib/aero`).
class RegistryFile {
  RegistryFile({required this.source, required this.target});
  final String source;
  final String target;
}

class RegistryItem {
  RegistryItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.category,
    required this.version,
    required this.status,
    required this.files,
    required this.dependencies,
    required this.registryDependencies,
    required this.platforms,
    required this.examples,
    required this.docs,
  });

  final String id;

  /// `core` or `component`.
  final String type;
  final String title;
  final String description;
  final String category;
  final String version;

  /// `experimental`, `beta` or `stable`.
  final String status;
  final List<RegistryFile> files;

  /// Pub packages the item's files import.
  final List<String> dependencies;

  /// Other registry items this one needs.
  final List<String> registryDependencies;
  final List<String> platforms;
  final List<String> examples;
  final String? docs;
}

/// A validated registry manifest and the directory its sources resolve from.
class Registry {
  Registry._(this.name, this.version, this.items, this.root, this.manifestPath);

  final String name;
  final String version;
  final List<RegistryItem> items;

  /// Sources are relative to this directory (the repository root).
  final String root;
  final String manifestPath;

  static final _id = RegExp(r'^[a-z][a-z0-9]*(-[a-z0-9]+)*$');
  static final _pubName = RegExp(r'^[a-z_][a-z0-9_]*$');
  static const _types = {'core', 'component'};
  static const _statuses = {'experimental', 'beta', 'stable'};

  RegistryItem? operator [](String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Where to find the registry when none is given: next to this package in
  /// the Aero repository (true for a path-activated CLI).
  static Future<String> defaultManifest() async {
    final lib = await Isolate.resolvePackageUri(Uri.parse('package:aero_cli/aero_cli.dart'));
    if (lib == null) throw RegistryException('Cannot locate the aero_cli package. Pass --registry <path>.');
    return p.normalize(p.join(p.dirname(lib.toFilePath()), '..', '..', '..', 'registry', 'registry.json'));
  }

  /// Loads and validates a manifest from a local path (a file or the
  /// directory holding `registry.json`). Remote registries are not supported yet.
  static Registry load(String location) {
    if (location.startsWith('http://') || location.startsWith('https://')) {
      throw RegistryException('Remote registries are planned but not supported yet. Use a local path.');
    }
    var path = p.normalize(p.absolute(location));
    if (FileSystemEntity.isDirectorySync(path)) path = p.join(path, 'registry.json');
    final file = File(path);
    if (!file.existsSync()) throw RegistryException('No registry manifest at $path.');
    final Object? json;
    try {
      json = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      throw RegistryException('Registry manifest is not valid JSON: ${e.message}');
    }
    // Sources resolve from the repository root: the manifest's parent's parent.
    return parse(json, root: p.dirname(p.dirname(path)), manifestPath: path);
  }

  /// Validates [json] and builds a registry. Every problem is reported at once.
  static Registry parse(Object? json, {required String root, String manifestPath = '<memory>'}) {
    final errors = <String>[];
    if (json is! Map<String, Object?>) throw RegistryException('Registry manifest must be a JSON object.');

    String str(Map<String, Object?> m, String key, String where, {bool optional = false}) {
      final v = m[key];
      if (v is String && v.isNotEmpty) return v;
      if (!(optional && v == null)) errors.add('$where: "$key" must be a non-empty string.');
      return '';
    }

    List<String> strings(Map<String, Object?> m, String key, String where) {
      final v = m[key] ?? const <Object?>[];
      if (v is! List || v.any((e) => e is! String)) {
        errors.add('$where: "$key" must be a list of strings.');
        return const [];
      }
      return v.cast<String>();
    }

    final name = str(json, 'name', 'manifest');
    final version = str(json, 'version', 'manifest');
    final rawItems = json['items'];
    if (rawItems is! List) throw RegistryException('manifest: "items" must be a list.');

    final items = <RegistryItem>[];
    final seen = <String>{};
    for (final (index, raw) in rawItems.indexed) {
      if (raw is! Map<String, Object?>) {
        errors.add('items[$index] must be an object.');
        continue;
      }
      final id = str(raw, 'id', 'items[$index]');
      final where = 'item "$id"';
      if (id.isNotEmpty && !_id.hasMatch(id)) errors.add('$where: id must be kebab-case.');
      if (!seen.add(id)) errors.add('$where: duplicate id.');
      final type = str(raw, 'type', where);
      if (type.isNotEmpty && !_types.contains(type)) errors.add('$where: type must be one of ${_types.join(', ')}.');
      final status = str(raw, 'status', where);
      if (status.isNotEmpty && !_statuses.contains(status)) errors.add('$where: status must be one of ${_statuses.join(', ')}.');

      final files = <RegistryFile>[];
      final rawFiles = raw['files'];
      if (rawFiles is! List || rawFiles.isEmpty) {
        errors.add('$where: "files" must be a non-empty list.');
      } else {
        for (final f in rawFiles) {
          if (f is! Map<String, Object?>) {
            errors.add('$where: each file must be an object.');
            continue;
          }
          final source = str(f, 'source', where);
          final target = str(f, 'target', where);
          for (final (label, value) in [('source', source), ('target', target)]) {
            final problem = unsafeRelativePath(value);
            if (value.isNotEmpty && problem != null) errors.add('$where: $label "$value" $problem');
          }
          if (target.isNotEmpty && !target.endsWith('.dart') && !target.endsWith('.frag')) {
            errors.add('$where: target "$target" must be a .dart or .frag file.');
          }
          files.add(RegistryFile(source: source, target: target));
        }
      }

      final deps = strings(raw, 'dependencies', where);
      for (final d in deps) {
        if (!_pubName.hasMatch(d)) errors.add('$where: "$d" is not a valid pub package name.');
      }
      items.add(RegistryItem(
        id: id,
        type: type,
        title: str(raw, 'title', where),
        description: str(raw, 'description', where),
        category: str(raw, 'category', where),
        version: str(raw, 'version', where),
        status: status,
        files: files,
        dependencies: deps,
        registryDependencies: strings(raw, 'registryDependencies', where),
        platforms: strings(raw, 'platforms', where),
        examples: strings(raw, 'examples', where),
        docs: str(raw, 'docs', where, optional: true).isEmpty ? null : raw['docs'] as String,
      ));
    }

    final ids = items.map((i) => i.id).toSet();
    for (final i in items) {
      for (final d in i.registryDependencies) {
        if (!ids.contains(d)) errors.add('item "${i.id}": depends on unknown item "$d".');
      }
    }
    final targets = <String, String>{};
    for (final i in items) {
      for (final f in i.files) {
        final owner = targets[f.target];
        if (owner != null && owner != i.id) errors.add('item "${i.id}": target "${f.target}" is also written by "$owner".');
        targets[f.target] = i.id;
      }
    }
    if (errors.isNotEmpty) {
      throw RegistryException('Invalid registry manifest ($manifestPath):\n  - ${errors.join('\n  - ')}');
    }
    final registry = Registry._(name, version, items, root, manifestPath);
    for (final i in items) {
      registry.resolve([i.id]); // Throws on cycles.
    }
    return registry;
  }

  /// [ids] and everything they depend on, dependencies first, each once.
  List<RegistryItem> resolve(List<String> ids) {
    final out = <RegistryItem>[];
    final done = <String>{};
    final visiting = <String>[];
    void visit(String id) {
      if (done.contains(id)) return;
      if (visiting.contains(id)) {
        throw RegistryException('Dependency cycle: ${[...visiting.sublist(visiting.indexOf(id)), id].join(' → ')}.');
      }
      final item = this[id];
      if (item == null) {
        final known = items.map((i) => i.id).join(', ');
        throw RegistryException('Unknown item "$id". Available: $known.');
      }
      visiting.add(id);
      for (final d in item.registryDependencies) {
        visit(d);
      }
      visiting.removeLast();
      done.add(id);
      out.add(item);
    }

    for (final id in ids) {
      visit(id);
    }
    return out;
  }

  /// The absolute path of a file's source, checked to stay inside [root].
  String sourcePath(RegistryFile f) {
    final full = p.normalize(p.join(root, f.source));
    if (!p.isWithin(root, full)) throw RegistryException('Source "${f.source}" escapes the registry root.');
    return full;
  }
}

/// Why [path] is not a safe relative path, or null if it is.
String? unsafeRelativePath(String path) {
  if (path.isEmpty) return 'is empty.';
  if (path.contains('\\')) return 'must use forward slashes.';
  if (path.startsWith('/') || RegExp(r'^[A-Za-z]:').hasMatch(path)) return 'must be relative.';
  if (path.split('/').any((s) => s == '..' || s == '.' || s.isEmpty)) return 'must not contain "..", "." or empty segments.';
  if (path.codeUnits.any((c) => c < 0x20)) return 'must not contain control characters.';
  return null;
}
