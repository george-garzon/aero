import 'dart:convert';
import 'dart:io';

import 'package:aero_cli/aero_cli.dart';
import 'package:aero_cli/src/diff.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The repository's real registry.
final repoRegistry = p.normalize(p.join(Directory.current.path, '..', '..', 'registry', 'registry.json'));

class Run {
  Run(this.code, this.out, this.err);
  final int code;
  final String out;
  final String err;
  @override
  String toString() => 'exit $code\n$out\n$err';
}

late Directory app;

Future<Run> aero(List<String> args, {String? registry, String? cwd}) async {
  final out = StringBuffer(), err = StringBuffer();
  final code = await runAero(
    ['--registry', registry ?? repoRegistry, ...args],
    io: AeroIO(out: out, err: err, cwd: cwd ?? app.path, env: const {}),
  );
  return Run(code, '$out', '$err');
}

String read(String rel) => File(p.join(app.path, rel)).readAsStringSync();
bool exists(String rel) => File(p.join(app.path, rel)).existsSync();

void writeFlutterPubspec(Directory dir) {
  File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('''
name: demo_app
environment:
  sdk: ^3.12.0
dependencies:
  flutter:
    sdk: flutter
''');
}

/// A throwaway registry with its own sources, for failure cases.
String fixtureRegistry(Map<String, Object?> manifest, {Map<String, String> sources = const {}}) {
  final root = Directory.systemTemp.createTempSync('aero_reg_');
  addTearDown(() => root.deleteSync(recursive: true));
  for (final e in sources.entries) {
    File(p.join(root.path, e.key))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(e.value);
  }
  final file = File(p.join(root.path, 'registry', 'registry.json'))
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(manifest));
  return file.path;
}

Map<String, Object?> item(String id, {List<String> deps = const [], String target = 'x.dart', String source = 'src/x.dart'}) => {
      'id': id,
      'type': 'component',
      'title': id,
      'description': id,
      'category': 'test',
      'version': '1.0.0',
      'status': 'experimental',
      'files': [
        {'source': source, 'target': target},
      ],
      'registryDependencies': deps,
    };

void main() {
  setUp(() {
    app = Directory.systemTemp.createTempSync('aero_app_');
    writeFlutterPubspec(app);
  });
  tearDown(() => app.deleteSync(recursive: true));

  group('the real registry', () {
    test('validates, and every source file exists', () {
      final r = Registry.load(repoRegistry);
      expect(r.items.map((i) => i.id), containsAll(['core', 'button', 'card', 'tabs', 'bottom-sheet']));
      for (final i in r.items) {
        for (final f in i.files) {
          expect(File(r.sourcePath(f)).existsSync(), isTrue, reason: f.source);
        }
      }
    });

    test('registry files only import each other relatively and the Flutter SDK', () {
      final r = Registry.load(repoRegistry);
      for (final i in r.items) {
        for (final f in i.files) {
          final imports = RegExp(r'''^import '([^']+)';''', multiLine: true).allMatches(File(r.sourcePath(f)).readAsStringSync()).map((m) => m.group(1)!);
          for (final imp in imports) {
            expect(imp.startsWith('package:flutter/') || imp.startsWith('dart:') || !imp.contains(':'), isTrue,
                reason: '${f.source} imports $imp; copied files may only import dart:, package:flutter/ or relative paths');
          }
        }
      }
    });
  });

  group('init', () {
    test('writes aero.json, the core and a barrel', () async {
      final r = await aero(['init']);
      expect(r.code, 0, reason: '$r');
      expect(exists('lib/aero/core/style.dart'), isTrue);
      expect(read('lib/aero/aero.dart'), contains("export 'core/theme.dart';"));
      final config = jsonDecode(read('aero.json')) as Map<String, Object?>;
      expect((config['installed'] as Map).keys, ['core']);
      expect(r.out, contains("import 'package:demo_app/aero/aero.dart';"));
    });

    test('is idempotent', () async {
      await aero(['init']);
      final r = await aero(['init']);
      expect(r.code, 0);
      expect(r.out, contains('Already up to date'));
    });

    test('--dry-run writes nothing', () async {
      final r = await aero(['init', '--dry-run']);
      expect(r.code, 0);
      expect(r.out, contains('create'));
      expect(exists('aero.json'), isFalse);
      expect(Directory(p.join(app.path, 'lib')).existsSync(), isFalse);
    });

    test('--dir must stay under lib/', () async {
      final r = await aero(['init', '--dir', '../outside']);
      expect(r.code, 1);
      expect(r.err, contains('under lib/'));
      expect(exists('aero.json'), isFalse);
    });

    test('works from a subdirectory of the project', () async {
      final sub = Directory(p.join(app.path, 'lib', 'screens'))..createSync(recursive: true);
      final r = await aero(['init'], cwd: sub.path);
      expect(r.code, 0, reason: '$r');
      expect(exists('aero.json'), isTrue);
    });

    test('refuses a non-Flutter package', () async {
      File(p.join(app.path, 'pubspec.yaml')).writeAsStringSync('name: pure_dart\n');
      final r = await aero(['init']);
      expect(r.code, 1);
      expect(r.err, contains('not a Flutter package'));
    });
  });

  group('add', () {
    test('needs init first', () async {
      final r = await aero(['add', 'button']);
      expect(r.code, 1);
      expect(r.err, contains('aero init'));
    });

    test('installs an item with its dependencies and records hashes', () async {
      await aero(['init']);
      final r = await aero(['add', 'button', 'tabs']);
      expect(r.code, 0, reason: '$r');
      expect(r.out, contains('Items: core, button, tabs'));
      expect(r.out, contains('unchanged  lib/aero/core/theme.dart'));
      expect(read('lib/aero/components/button.dart'), contains('class AeroButton'));
      expect(read('lib/aero/aero.dart'), contains("export 'components/tabs.dart';"));
      final installed = (jsonDecode(read('aero.json')) as Map)['installed'] as Map;
      expect(installed.keys, containsAll(['core', 'button', 'tabs']));
      expect((installed['button'] as Map)['files'], contains('lib/aero/components/button.dart'));
    });

    test('unknown items are reported with what exists', () async {
      await aero(['init']);
      final r = await aero(['add', 'hologram']);
      expect(r.code, 1);
      expect(r.err, contains('Unknown item "hologram"'));
      expect(r.err, contains('button'));
    });

    test('local edits are kept unless --overwrite', () async {
      await aero(['init']);
      await aero(['add', 'button']);
      final path = p.join(app.path, 'lib/aero/components/button.dart');
      final edited = '${File(path).readAsStringSync()}\n// my tweak\n';
      File(path).writeAsStringSync(edited);

      final again = await aero(['add', 'button']);
      expect(again.code, 1);
      expect(again.out, contains('changed locally'));
      expect(again.err, contains('Nothing was written'));
      expect(File(path).readAsStringSync(), edited);

      final forced = await aero(['add', 'button', '--overwrite']);
      expect(forced.code, 0, reason: '$forced');
      expect(File(path).readAsStringSync(), isNot(contains('my tweak')));
    });

    test('never replaces files it did not write', () async {
      await aero(['init']);
      File(p.join(app.path, 'lib/aero/components/card.dart'))
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('// mine\n');
      final r = await aero(['add', 'card']);
      expect(r.code, 1);
      expect(r.out, contains('not installed by aero'));
      expect(read('lib/aero/components/card.dart'), '// mine\n');
    });

    test('keeps the user\'s lines in the barrel', () async {
      await aero(['init']);
      final barrel = File(p.join(app.path, 'lib/aero/aero.dart'));
      barrel.writeAsStringSync("${barrel.readAsStringSync()}export 'my_extra.dart';\n");
      await aero(['add', 'card']);
      expect(barrel.readAsStringSync(), allOf(contains("export 'my_extra.dart';"), contains("export 'components/card.dart';")));
    });

    test('refuses to write through a symlink that leaves the project', () async {
      await aero(['init']);
      final outside = Directory.systemTemp.createTempSync('aero_outside_');
      addTearDown(() => outside.deleteSync(recursive: true));
      try {
        Link(p.join(app.path, 'lib/aero/components')).createSync(outside.path);
      } on FileSystemException {
        markTestSkipped('This system does not allow creating symlinks.');
        return;
      }
      final r = await aero(['add', 'button']);
      expect(r.code, 1);
      expect(r.err, contains('links outside the project'));
      expect(outside.listSync(), isEmpty);
    });
  });

  group('list, diff and doctor', () {
    test('list marks installed items; --json is machine-readable', () async {
      await aero(['init']);
      await aero(['add', 'card']);
      final text = await aero(['list']);
      expect(text.out, matches(RegExp(r'✓ card\s')));
      expect(text.out, matches(RegExp(r'  tabs\s')));
      final json = jsonDecode((await aero(['list', '--json'])).out) as List;
      expect(json.firstWhere((e) => (e as Map)['id'] == 'card')['installed'], isTrue);
    });

    test('list works outside a project', () async {
      final empty = Directory.systemTemp.createTempSync('aero_empty_');
      addTearDown(() => empty.deleteSync(recursive: true));
      final r = await aero(['list'], cwd: empty.path);
      expect(r.code, 0);
      expect(r.out, contains('bottom-sheet'));
    });

    test('diff shows local edits against the registry', () async {
      await aero(['init']);
      await aero(['add', 'card']);
      expect((await aero(['diff', 'card'])).out, contains('identical to the registry'));
      final path = p.join(app.path, 'lib/aero/components/card.dart');
      File(path).writeAsStringSync(File(path).readAsStringSync().replaceFirst('AeroCardVariant.elevated,', 'AeroCardVariant.outlined,'));
      final d = await aero(['diff', 'card']);
      expect(d.out, contains('(yours, edited)'));
      expect(d.out, contains('-    this.variant = AeroCardVariant.outlined,'));
      expect(d.out, contains('+    this.variant = AeroCardVariant.elevated,'));
      expect(d.out, contains('aero add card --overwrite'));
    });

    test('doctor reports edited and missing files', () async {
      await aero(['init']);
      await aero(['add', 'card']);
      expect((await aero(['doctor'])).code, 0);
      File(p.join(app.path, 'lib/aero/core/tokens.dart')).writeAsStringSync('// edited\n');
      File(p.join(app.path, 'lib/aero/components/card.dart')).deleteSync();
      final r = await aero(['doctor']);
      expect(r.code, 1);
      expect(r.out, contains('tokens.dart was edited locally'));
      expect(r.out, contains('card.dart is missing'));
    });
  });

  group('registry validation', () {
    test('rejects path traversal in targets and sources', () async {
      final reg = fixtureRegistry({
        'name': 't',
        'version': '1',
        'items': [
          item('evil', target: '../../pwned.dart'),
          item('evil2', source: '../../../etc/passwd', target: 'b.dart'),
        ],
      });
      await aero(['init', '--dry-run'], registry: reg).then((r) {
        expect(r.code, 1);
        expect(r.err, contains('must not contain ".."'));
      });
    });

    test('rejects absolute and Windows-style paths', () {
      for (final bad in ['/etc/x.dart', r'C:\x.dart', 'C:/x.dart', r'a\b.dart']) {
        expect(() => Registry.parse({'name': 't', 'version': '1', 'items': [item('a', target: bad)]}, root: '.'), throwsA(isA<RegistryException>()), reason: bad);
      }
    });

    test('rejects cycles and unknown dependencies', () {
      expect(
        () => Registry.parse({'name': 't', 'version': '1', 'items': [item('a', deps: ['b'], target: 'a.dart'), item('b', deps: ['a'], target: 'b.dart')]}, root: '.'),
        throwsA(isA<RegistryException>().having((e) => e.message, 'message', contains('cycle'))),
      );
      expect(
        () => Registry.parse({'name': 't', 'version': '1', 'items': [item('a', deps: ['ghost'])]}, root: '.'),
        throwsA(isA<RegistryException>().having((e) => e.message, 'message', contains('unknown item "ghost"'))),
      );
    });

    test('rejects two items writing the same file', () {
      expect(
        () => Registry.parse({'name': 't', 'version': '1', 'items': [item('a'), item('b')]}, root: '.'),
        throwsA(isA<RegistryException>().having((e) => e.message, 'message', contains('also written by'))),
      );
    });

    test('refuses remote registries for now', () {
      expect(() => Registry.load('https://example.com/registry.json'), throwsA(isA<RegistryException>()));
    });

    test('reports missing pub dependencies', () async {
      final reg = fixtureRegistry({
        'name': 't',
        'version': '1',
        'items': [
          {...item('core'), 'type': 'core', 'dependencies': ['intl']},
        ],
      }, sources: {'src/x.dart': '// x\n'});
      final r = await aero(['init'], registry: reg);
      expect(r.code, 0, reason: '$r');
      expect(r.out, contains('flutter pub add intl'));
    });
  });

  group('shaders', () {
    const listed = '''
name: demo_app
dependencies:
  flutter:
    sdk: flutter
flutter:
  shaders:
    - lib/aero/core/aero_glass.frag
''';

    test('init copies the glass shader, keeps it out of the barrel and says how to list it', () async {
      final r = await aero(['init']);
      expect(r.code, 0, reason: '$r');
      expect(exists('lib/aero/core/aero_glass.frag'), isTrue);
      expect(read('lib/aero/aero.dart'), isNot(contains('.frag')));
      expect(r.out, contains('- lib/aero/core/aero_glass.frag'));
      expect(read('pubspec.yaml'), isNot(contains('shaders')));
      expect((await aero(['doctor'])).out, contains('not listed under'));
    });

    test('says nothing once pubspec.yaml lists it', () async {
      File(p.join(app.path, 'pubspec.yaml')).writeAsStringSync(listed);
      expect((await aero(['init'])).out, isNot(contains('shaders:')));
      expect((await aero(['doctor'])).out, isNot(contains('not listed under')));
    });

    test('a commented-out or similar entry does not count', () {
      const path = 'lib/aero/core/aero_glass.frag';
      expect(undeclaredShaders('flutter:\n  shaders:\n    # - $path\n', [path]), [path]);
      expect(undeclaredShaders('flutter:\n  shaders:\n    - $path.bak\n', [path]), [path]);
      expect(undeclaredShaders('flutter:\n  shaders:\n    - "$path" # glass\n', [path, 'lib/a.dart']), isEmpty);
    });
  });

  test('unifiedDiff', () {
    expect(unifiedDiff('a\nb\nc', 'a\nb\nc'), isEmpty);
    final d = unifiedDiff('a\nb\nc', 'a\nB\nc');
    expect(d, contains('-b\n+B'));
    expect(d, contains('@@ -1,3 +1,3 @@'));
  });
}
