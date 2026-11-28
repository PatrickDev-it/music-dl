import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_dl/downloader.dart';
import 'package:music_dl/downloads.dart';
import 'package:music_dl/library.dart';

DownloadedAudio audio(String id, {String? thumb}) => DownloadedAudio(
      id: id,
      title: 'Titolo $id',
      artist: 'Artista',
      duration: const Duration(seconds: 90),
      audioFile: '$id.m4a',
      thumbnailUrls: [?thumb],
    );

class FakeDownloader implements AudioDownloader {
  FakeDownloader(this.result);
  final Object result; // DownloadedAudio da restituire o eccezione da lanciare

  @override
  Future<DownloadedAudio> download(String url, Directory dir, void Function(double) onProgress,
      {void Function(String title)? onTitle}) async {
    onTitle?.call('Titolo noto subito');
    onProgress(.5);
    onProgress(1);
    if (result is DownloadedAudio) return result as DownloadedAudio;
    throw result;
  }
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('music_dl_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('la libreria sopravvive a una riapertura, con i file salvati per nome', () async {
    final lib = await Library.open(dir: dir);
    dir.file('a.m4a').writeAsStringSync('x');
    await lib.add(audio('a'));
    final playlist = await lib.createPlaylist('Corsa');
    await lib.addToPlaylist(playlist, lib.byId('a')!);

    final reopened = await Library.open(dir: dir);
    expect(reopened.tracks.single.id, 'a');
    expect(reopened.tracks.single.audioFile, 'a.m4a'); // nome, non percorso assoluto
    expect(reopened.playlists.single.name, 'Corsa');
    expect(reopened.tracksOf(reopened.playlists.single).single.id, 'a');
    expect(dir.file('library.json.tmp').existsSync(), isFalse); // scrittura atomica conclusa
  });

  test('ri-scaricare lo stesso brano lo sostituisce, non lo duplica', () async {
    final lib = await Library.open(dir: dir);
    await lib.add(audio('a'));
    await lib.add(audio('a'));
    expect(lib.tracks, hasLength(1));
  });

  test('eliminare un brano toglie i file e lo rimuove dalle playlist', () async {
    final lib = await Library.open(dir: dir);
    dir.file('a.m4a').writeAsStringSync('x');
    await lib.add(audio('a'));
    final playlist = await lib.createPlaylist('P');
    await lib.addToPlaylist(playlist, lib.byId('a')!);

    await lib.remove(lib.byId('a')!);

    expect(lib.tracks, isEmpty);
    expect(playlist.trackIds, isEmpty);
    expect(dir.file('a.m4a').existsSync(), isFalse);
  });

  test('un library.json corrotto viene conservato, non sovrascritto', () async {
    dir.file('library.json').writeAsStringSync('{ non è json');

    final lib = await Library.open(dir: dir);

    expect(lib.tracks, isEmpty);
    final saved = dir.listSync().whereType<File>().where((f) => f.path.contains('corrupt'));
    expect(saved, hasLength(1));
    expect(saved.single.readAsStringSync(), '{ non è json');
  });

  test('una cover irraggiungibile non impedisce di aggiungere il brano', () async {
    final lib = await Library.open(dir: dir);
    await lib.add(audio('a', thumb: 'http://127.0.0.1:1/cover.jpg'));
    expect(lib.byId('a'), isNotNull);
    expect(lib.byId('a')!.coverFile, isNull);
  });

  test('la cover usa il primo URL che risponde, saltando quelli che danno errore', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) {
      if (req.uri.path == '/maxres.jpg') {
        req.response.statusCode = 404; // maxres non esiste per tutti i video
      } else {
        req.response.add([1, 2, 3, 4]);
      }
      req.response.close();
    });
    final base = 'http://127.0.0.1:${server.port}';
    final lib = await Library.open(dir: dir);

    await lib.add(DownloadedAudio(
      id: 'a',
      title: 't',
      artist: 'x',
      duration: Duration.zero,
      audioFile: 'a.m4a',
      thumbnailUrls: ['$base/maxres.jpg', '$base/medium.jpg'],
    ));

    expect(lib.byId('a')!.coverFile, 'a.jpg');
    expect(dir.file('a.jpg').readAsBytesSync(), [1, 2, 3, 4]);
  });

  group('DownloadManager', () {
    test('un download riuscito finisce nella libreria', () async {
      final lib = await Library.open(dir: dir);
      final manager = DownloadManager(lib, FakeDownloader(audio('a')));
      await manager.start(' https://youtu.be/a ');

      expect(manager.jobs.single.state, JobState.done);
      expect(manager.jobs.single.url, 'https://youtu.be/a');
      expect(manager.jobs.single.title, 'Titolo a'); // il risultato finale vince su onTitle
      expect(lib.byId('a'), isNotNull);
    });

    test('un errore resta visibile e non aggiunge nulla', () async {
      final lib = await Library.open(dir: dir);
      final manager = DownloadManager(lib, FakeDownloader(DownloadException('Link non valido')));
      await manager.start('x');

      expect(manager.jobs.single.state, JobState.failed);
      expect(manager.jobs.single.error, 'Link non valido');
      expect(lib.tracks, isEmpty);
    });

    test('un errore imprevisto viene mostrato, non inghiottito', () async {
      final lib = await Library.open(dir: dir);
      final manager = DownloadManager(lib, FakeDownloader(StateError('boom')));
      await manager.start('x');

      expect(manager.jobs.single.state, JobState.failed);
      expect(manager.jobs.single.error, contains('boom'));
    });
  });
}
