import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:downloaders/downloaders.dart';
import 'package:music_library/music_library.dart';

const _key = 'chiave-di-prova-lunga-almeno-32-caratteri';
const _video = 'dQw4w9WgXcQ';
const _jobId = 'job0123456789abcdef';

/// Il server dei download in piccolo, con lo stesso contratto HTTP del server vero (rfc/002).
/// Ogni comportamento anomalo si accende con un campo.
class FakeServer {
  late final HttpServer _http;
  final audio = List<int>.generate(300 * 1024, (i) => i * 7 % 256);

  /// Stati che il job attraversa, uno per lettura; l'ultimo si ripete.
  List<Map<String, Object?>> states = [];
  int _read = 0;

  /// Letture di stato che rispondono 503 (rete del server che va e viene).
  int unavailablePolls = 0;

  /// Il primo invio dell'audio si interrompe a metà.
  bool cutAudioOnce = false;

  /// Alla ripresa risponde 200 da capo invece di 206: il file non si può cucire.
  bool ignoreRange = false;

  /// POST risponde con un redirect.
  bool redirect = false;
  List<int>? cover;
  bool badCover = false;

  final requests = <String>[];
  final ranges = <String?>[];
  String? postedBody;
  bool deleted = false;

  Uri get base => Uri.parse('http://127.0.0.1:${_http.port}');

  Future<void> start() async {
    _http = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _http.listen(_handle);
  }

  Future<void> stop() => _http.close(force: true);

  Map<String, Object?> job(String state, {double progress = 0, String? error}) => {
        'id': _jobId,
        'state': state,
        'title': state == 'queued' ? '' : 'Never Gonna Give You Up',
        'artist': 'Rick Astley',
        'duration': 213,
        'progress': progress,
        'size': state == 'done' ? audio.length : null,
        'error': error == null ? null : {'code': error},
        'thumbnails': ['http://127.0.0.1:1/none.jpg'],
        if (cover != null && state == 'done') 'cover_size': cover!.length,
      };

  Future<void> _json(HttpResponse r, int status, Object body) async {
    r
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await r.close();
  }

  Future<void> _handle(HttpRequest q) async {
    final r = q.response;
    final path = q.uri.path;
    requests.add('${q.method} $path');
    final body = await utf8.decoder.bind(q).join();
    if (q.headers.value(HttpHeaders.authorizationHeader) != 'Bearer $_key') {
      return _json(r, 401, {'error': {'code': 'unauthorized'}});
    }
    if (q.method == 'POST' && path == '/v1/jobs') {
      postedBody = body;
      if (redirect) {
        r
          ..statusCode = 302
          ..headers.set(HttpHeaders.locationHeader, 'http://example.invalid/steal');
        return r.close();
      }
      return _json(r, 202, states.first);
    }
    if (q.method == 'GET' && path == '/v1/status') return _json(r, 200, {'ok': true, 'running': 0, 'queued': 0});
    if (q.method == 'GET' && path == '/v1/jobs/$_jobId') {
      if (unavailablePolls > 0) {
        unavailablePolls--;
        r.statusCode = 503;
        return r.close();
      }
      _read = (_read + 1).clamp(0, states.length - 1);
      return _json(r, 200, states[_read]);
    }
    if (q.method == 'GET' && path == '/v1/jobs/$_jobId/audio') return _audio(q);
    if (q.method == 'GET' && path == '/v1/jobs/$_jobId/cover') {
      final data = badCover ? List<int>.filled(cover!.length, 0) : cover!;
      r.headers.contentType = ContentType('image', 'webp');
      r.contentLength = data.length;
      r.add(data);
      return r.close();
    }
    if (q.method == 'DELETE' && path == '/v1/jobs/$_jobId') {
      deleted = true;
      r.statusCode = 204;
      return r.close();
    }
    return _json(r, 404, {'error': {'code': 'not_found'}});
  }

  Future<void> _audio(HttpRequest q) async {
    final r = q.response;
    final range = q.headers.value(HttpHeaders.rangeHeader);
    ranges.add(range);
    var from = 0;
    if (range != null && !ignoreRange) {
      from = int.parse(RegExp(r'^bytes=(\d+)-$').firstMatch(range)![1]!);
      r
        ..statusCode = 206
        ..headers.set(HttpHeaders.contentRangeHeader, 'bytes $from-${audio.length - 1}/${audio.length}');
    }
    r.headers.contentType = ContentType('audio', 'mp4');
    r.contentLength = audio.length - from;
    if (cutAudioOnce) {
      cutAudioOnce = false;
      final socket = await r.detachSocket();
      socket.add(audio.sublist(from, audio.length ~/ 2));
      await socket.flush();
      socket.destroy();
      return;
    }
    r.add(audio.sublist(from));
    await r.close();
  }
}

void main() {
  late Directory tmp;
  late FakeServer server;
  late ServerSettings settings;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('remote_dl_');
    server = FakeServer()..states = [];
    await server.start();
    settings = await ServerSettings.open(dir: tmp);
    await settings.save(url: server.base.toString(), key: _key);
    server.states = [
      server.job('queued'),
      server.job('running', progress: .3),
      server.job('running', progress: .8),
      server.job('done', progress: 1),
    ];
  });

  tearDown(() async {
    await server.stop();
    await tmp.delete(recursive: true);
  });

  RemoteDownloader downloader() => RemoteDownloader(settings,
      pollEvery: const Duration(milliseconds: 1),
      timeout: const Duration(seconds: 5),
      resumeDelay: const Duration(milliseconds: 1));

  Future<String> failure(Future<Object?> run) async {
    try {
      await run;
    } on DownloadException catch (e) {
      return e.message;
    }
    fail('doveva fallire');
  }

  List<String> leftovers() => [for (final f in tmp.listSync()) f.uri.pathSegments.last]
    ..remove('server.json');

  test("scarica: manda solo l'id, riceve l'audio intero e cancella il job sul server", () async {
    final progress = <double>[];
    String? title;
    final got = await downloader().download('https://youtu.be/$_video?si=x', tmp, progress.add,
        onTitle: (t) => title = t);

    expect(jsonDecode(server.postedBody!), {'id': _video});
    expect(await tmp.file('$_video.m4a').readAsBytes(), server.audio);
    expect(leftovers(), ['$_video.m4a']); // nessun .part
    expect(server.deleted, isTrue);
    expect(title, 'Never Gonna Give You Up');
    expect(got.audioFile, '$_video.m4a');
    expect(got.artist, 'Rick Astley');
    expect(got.duration, const Duration(seconds: 213));
    expect(progress.last, 1);
    for (var i = 1; i < progress.length; i++) {
      expect(progress[i], greaterThanOrEqualTo(progress[i - 1]), reason: 'la barra non torna indietro');
    }
  });

  test('riceve la cover del server prima di cancellare il job', () async {
    server.cover = ascii.encode('RIFF1234WEBPpicture');
    server.states = [server.job('done')];
    final got = await downloader().download(_video, tmp, (_) {});
    expect(got.coverBytes, server.cover);
    expect(server.requests.indexOf('GET /v1/jobs/$_jobId/cover'),
        lessThan(server.requests.indexOf('DELETE /v1/jobs/$_jobId')));
  });

  test('cover non valida non blocca audio e conserva il fallback', () async {
    server.cover = ascii.encode('RIFF1234WEBPpicture');
    server.badCover = true;
    server.states = [server.job('done')];
    final got = await downloader().download(_video, tmp, (_) {});
    expect(got.coverBytes, isNull);
    expect(got.thumbnailUrls, isNotEmpty);
    expect(server.deleted, isTrue);
  });

  test('un job fallito sul server diventa il suo messaggio, senza file e con il job cancellato', () async {
    server.states = [server.job('queued'), server.job('failed', error: 'blocked')];
    expect(await failure(downloader().download(_video, tmp, (_) {})), serverErrorMessage('blocked'));
    expect(leftovers(), isEmpty);
    expect(server.deleted, isTrue);
  });

  test('chiave sbagliata: messaggio sulla chiave', () async {
    await settings.save(url: server.base.toString(), key: 'sbagliata');
    expect(await failure(downloader().download(_video, tmp, (_) {})), serverErrorMessage('unauthorized'));
  });

  test('server non configurato: nessuna richiesta, messaggio che dice cosa fare', () async {
    await settings.save(url: '', key: '');
    expect(await failure(downloader().download(_video, tmp, (_) {})), serverErrorMessage('not_configured'));
    expect(server.requests, isEmpty);
  });

  test('un link che non è YouTube non arriva al server', () async {
    expect(await failure(downloader().download('https://example.com/x', tmp, (_) {})),
        contains('YouTube'));
    expect(server.requests, isEmpty);
  });

  test("se la rete cade a metà dell'audio riprende dal byte giusto", () async {
    server.cutAudioOnce = true;
    await downloader().download(_video, tmp, (_) {});
    expect(await tmp.file('$_video.m4a').readAsBytes(), server.audio);
    expect(server.ranges, [null, 'bytes=${server.audio.length ~/ 2}-']);
  });

  test('una ripresa che riparte da capo non viene cucita al pezzo già ricevuto', () async {
    server
      ..cutAudioOnce = true
      ..ignoreRange = true;
    expect(await failure(downloader().download(_video, tmp, (_) {})), serverErrorMessage('bad_response'));
    expect(leftovers(), isEmpty);
  });

  test('un redirect non viene seguito: la chiave non va altrove', () async {
    server.redirect = true;
    expect(await failure(downloader().download(_video, tmp, (_) {})), serverErrorMessage('bad_response'));
  });

  test('qualche lettura di stato persa per la rete non fa perdere il brano', () async {
    server.unavailablePolls = 3;
    await downloader().download(_video, tmp, (_) {});
    expect(await tmp.file('$_video.m4a').exists(), isTrue);
  });

  test('un job che non finisce mai diventa un errore, non un download eterno', () async {
    server.states = [server.job('queued'), server.job('running', progress: .1)];
    final slow = RemoteDownloader(settings,
        pollEvery: const Duration(milliseconds: 1), patience: const Duration(milliseconds: 50));
    expect(await failure(slow.download(_video, tmp, (_) {})), serverErrorMessage('timeout'));
    expect(server.deleted, isTrue);
  });

  test('server spento: messaggio di server irraggiungibile', () async {
    await server.stop();
    expect(await failure(downloader().download(_video, tmp, (_) {})), serverErrorMessage('unreachable'));
  });

  test('la prova di connessione distingue chiave giusta e sbagliata', () async {
    final good = ServerClient(server.base, _key);
    final bad = ServerClient(server.base, 'altra');
    addTearDown(good.close);
    addTearDown(bad.close);
    await good.status();
    await expectLater(bad.status(), throwsA(isA<ServerException>().having((e) => e.code, 'code', 'unauthorized')));
  });

  test('uno stato sconosciuto è una risposta inattesa, non un job a metà', () {
    expect(() => ServerJob.fromJson({'id': 'x', 'state': 'paused'}),
        throwsA(isA<ServerException>().having((e) => e.code, 'code', 'bad_response')));
  });
}
