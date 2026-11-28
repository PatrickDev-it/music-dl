import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// I confini dell'area client (rfc/003), letti dagli import veri.
///
/// - **foglie** (`packages/<nome>/`): non importano mai l'app; tra loro solo ciò che il loro
///   `pubspec.yaml` dichiara, senza cicli; da fuori solo la superficie, mai `src/`.
/// - **slice** (`lib/features/<nome>/`): non importano mai la shell; un'altra slice solo se
///   l'arco è in [sliceArcs], e ogni arco dichiarato dev'essere usato.
/// - **shell** (`lib/*.dart`): compone tutto, può importare chiunque.
///
/// Un arco nuovo tra slice si aggiunge qui, con il perché; uno tra foglie nel pubspec.
const sliceArcs = <String, Set<String>>{
  'home': {'playlists'}, // la card di una playlist apre la sua pagina (openPlaylist)
  'search': {},
  'add': {},
  'library': {},
  'playlists': {'player'}, // la pagina di una playlist ha il suo mini player
  'player': {},
};

/// Dove sta un file, o null se non è dell'area (pacchetti esterni, dart:).
String? ownerOf(String path) {
  final p = path.replaceAll('\\', '/');
  final leaf = RegExp(r'(?:^|/)packages/([^/]+)/lib/').firstMatch(p);
  if (leaf != null) return 'leaf:${leaf[1]}';
  final slice = RegExp(r'(?:^|/)lib/features/([^/]+)/').firstMatch(p);
  if (slice != null) return 'slice:${slice[1]}';
  if (RegExp(r'(?:^|/)lib/[^/]+\.dart$').hasMatch(p)) return 'shell';
  return null;
}

/// Le foglie dichiarate nel pubspec di [leaf] (dipendenze `path: ../<foglia>`).
Set<String> declaredLeafDeps(Directory root, String leaf) {
  final pubspec = File('${root.path}/packages/$leaf/pubspec.yaml').readAsStringSync().replaceAll('\r\n', '\n');
  return {for (final m in RegExp(r'^  (\w+):\n    path: \.\./(\w+)\s*$', multiLine: true).allMatches(pubspec)) m[2]!};
}

final _directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

/// Ogni regola violata nell'area con radice [root], come frase leggibile; vuoto se è tutto a posto.
List<String> violations(Directory root, Map<String, Set<String>> declaredSliceArcs) {
  final found = <String>[];
  final leaves = {
    for (final d in Directory('${root.path}/packages').listSync().whereType<Directory>())
      d.uri.pathSegments.where((s) => s.isNotEmpty).last
  };
  final slicesDir = Directory('${root.path}/lib/features');
  final slices = slicesDir.existsSync()
      ? {for (final d in slicesDir.listSync().whereType<Directory>()) d.uri.pathSegments.where((s) => s.isNotEmpty).last}
      : <String>{};

  for (final s in slices.difference(declaredSliceArcs.keys.toSet())) {
    found.add('slice $s non è dichiarata in sliceArcs');
  }
  for (final s in declaredSliceArcs.keys.toSet().difference(slices)) {
    found.add('slice $s dichiarata in sliceArcs ma la cartella non esiste');
  }

  final usedSlice = <String, Set<String>>{};
  final usedLeaf = <String, Set<String>>{};
  final files = [
    ...Directory('${root.path}/lib').listSync(recursive: true),
    for (final l in leaves) ...Directory('${root.path}/packages/$l/lib').listSync(recursive: true),
  ].whereType<File>().where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    final name = file.path.substring(root.path.length + 1).replaceAll('\\', '/');
    final from = ownerOf(name)!;
    for (final m in _directive.allMatches(file.readAsStringSync())) {
      final uri = m[1]!;
      String? to;
      if (uri.startsWith('package:')) {
        final parts = uri.substring('package:'.length).split('/');
        if (parts.first == 'music_dl') {
          to = ownerOf('lib/${parts.skip(1).join('/')}');
        } else if (leaves.contains(parts.first)) {
          to = 'leaf:${parts.first}';
          if (parts[1] == 'src' && from != to) found.add('$name importa $uri: si usa la superficie, non src/');
        }
      } else if (!uri.startsWith('dart:')) {
        to = ownerOf(File(name).parent.uri.resolve(uri).path);
      }
      if (to == null || to == from) continue;

      final kind = from.split(':').first, target = to.split(':').first;
      final a = from.split(':').last, b = to.split(':').last;
      if (kind == 'leaf' && target != 'leaf') found.add('$name: la foglia $a importa l\'app ($uri)');
      if (kind == 'slice' && target == 'shell') found.add('$name: la slice $a importa la shell ($uri)');
      if (kind == 'slice' && target == 'slice') {
        (usedSlice[a] ??= {}).add(b);
        if (!(declaredSliceArcs[a] ?? {}).contains(b)) found.add('$name: arco slice $a → $b non dichiarato');
      }
      if (kind == 'leaf' && target == 'leaf') {
        (usedLeaf[a] ??= {}).add(b);
        if (!declaredLeafDeps(root, a).contains(b)) found.add('$name: la foglia $a importa $b senza dichiararla nel pubspec');
      }
    }
  }

  declaredSliceArcs.forEach((a, targets) {
    for (final b in targets.difference(usedSlice[a] ?? {})) {
      found.add('arco slice $a → $b dichiarato ma non usato');
    }
  });
  final leafGraph = {for (final l in leaves) l: declaredLeafDeps(root, l)};
  for (final l in leaves) {
    for (final b in leafGraph[l]!.difference(usedLeaf[l] ?? {})) {
      found.add('la foglia $l dichiara $b nel pubspec ma non la importa');
    }
  }
  for (final graph in [leafGraph, declaredSliceArcs]) {
    final cycle = _cycle(graph);
    if (cycle != null) found.add('ciclo: ${cycle.join(' → ')}');
  }
  return found;
}

List<String>? _cycle(Map<String, Set<String>> graph) {
  final state = <String, int>{}; // 1 in visita, 2 chiuso
  List<String>? visit(String node, List<String> path) {
    if (state[node] == 1) return [...path.sublist(path.indexOf(node)), node];
    if (state[node] == 2) return null;
    state[node] = 1;
    for (final next in graph[node] ?? const <String>{}) {
      final c = visit(next, [...path, node]);
      if (c != null) return c;
    }
    state[node] = 2;
    return null;
  }

  for (final node in graph.keys) {
    final c = visit(node, []);
    if (c != null) return c;
  }
  return null;
}

void main() {
  test("l'area client rispetta i suoi confini", () {
    expect(violations(Directory.current, sliceArcs), isEmpty);
  });

  group('controprove: ogni regola, violata in un albero finto, viene vista', () {
    late Directory root;

    void write(String path, String text) => File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);

    void leaf(String name, {List<String> deps = const [], String code = ''}) {
      write('packages/$name/pubspec.yaml',
          'name: $name\ndependencies:\n${deps.map((d) => '  $d:\n    path: ../$d\n').join()}');
      write('packages/$name/lib/$name.dart', code);
    }

    const arcs = {'a': <String>{}, 'b': <String>{}};

    setUp(() {
      root = Directory.systemTemp.createTempSync('architecture_');
      write('lib/main.dart', "import 'features/a/a.dart';\nimport 'features/b/b.dart';\n");
      write('lib/features/a/a.dart', '');
      write('lib/features/b/b.dart', '');
      leaf('base');
      leaf('top', deps: ['base'], code: "import 'package:base/base.dart';\n");
    });
    tearDown(() => root.deleteSync(recursive: true));

    test("l'albero finto di partenza è pulito", () => expect(violations(root, arcs), isEmpty));

    test('arco slice non dichiarato', () {
      write('lib/features/a/a.dart', "import '../b/b.dart';\n");
      expect(violations(root, arcs), [contains('arco slice a → b non dichiarato')]);
    });

    test('arco slice dichiarato ma non usato', () {
      expect(violations(root, {'a': {'b'}, 'b': {}}), [contains('a → b dichiarato ma non usato')]);
    });

    test('ciclo tra slice', () {
      write('lib/features/a/a.dart', "import '../b/b.dart';\n");
      write('lib/features/b/b.dart', "import 'package:music_dl/features/a/a.dart';\n");
      expect(violations(root, {'a': {'b'}, 'b': {'a'}}), [contains('ciclo')]);
    });

    test('slice che importa la shell', () {
      write('lib/features/a/a.dart', "import '../../main.dart';\n");
      expect(violations(root, arcs), [contains('la slice a importa la shell')]);
    });

    test("foglia che importa l'app", () {
      leaf('base', code: "import 'package:music_dl/features/a/a.dart';\n");
      expect(violations(root, arcs), [contains("la foglia base importa l'app")]);
    });

    test('foglia che ne importa una non dichiarata', () {
      leaf('base', code: "import 'package:top/top.dart';\n");
      expect(violations(root, arcs), contains(contains('importa top senza dichiararla')));
    });

    test('foglia dichiarata nel pubspec ma non importata', () {
      leaf('top', deps: ['base']);
      expect(violations(root, arcs), [contains('dichiara base nel pubspec ma non la importa')]);
    });

    test('ciclo tra foglie', () {
      leaf('base', deps: ['top'], code: "import 'package:top/top.dart';\n");
      expect(violations(root, arcs), [contains('ciclo')]);
    });

    test('import di src/ da fuori della foglia', () {
      write('lib/features/a/a.dart', "import 'package:base/src/x.dart';\n");
      expect(violations(root, arcs), [contains('non src/')]);
    });

    test('slice nuova non dichiarata', () {
      write('lib/features/c/c.dart', '');
      expect(violations(root, arcs), [contains('slice c non è dichiarata')]);
    });
  });
}
