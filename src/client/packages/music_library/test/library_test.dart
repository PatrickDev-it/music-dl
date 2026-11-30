import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_image/just_image.dart';
import 'package:music_library/music_library.dart';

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

  // PNG 160×90 reale, gradiente RGB deterministico.
  Future<Uint8List> imageBytes() async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAKAAAABaCAIAAACwpMoFAAAA/klEQVR4nO3RAQkAIADEwJ/YP7NYYwyuwbGNEaTuDr84cyoYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnErGLeCcSsYt4JxKxi3gnF7YYA69hLb/R0AAAAASUVORK5CYII=');

  test('la cover del server viene salvata identica senza ricodifica', () async {
    final original = Uint8List.fromList(ascii.encode('RIFF1234WEBPpicture'));
    final lib = await Library.open(dir: dir);
    await lib.add(DownloadedAudio(id: 'a', title: 't', artist: 'x', duration: Duration.zero,
        audioFile: 'a.m4a', coverBytes: original, thumbnailUrls: ['http://127.0.0.1:1/unused']));
    expect(await lib.coverFile(lib.byId('a')!)!.readAsBytes(), original);
  });

  test('modifiche e tag persistono e restano nei riferimenti alle playlist', () async {
    final lib = await Library.open(dir: dir);
    await lib.add(audio('a'));
    final playlist = await lib.createPlaylist('P');
    await lib.addToPlaylist(playlist, lib.byId('a')!);
    await lib.updateTrack('a', title: ' Nuovo titolo ', artist: ' Nuovo artista ',
        tags: [' jazz ', 'Jazz', ' live '], coverBytes: await imageBytes());
    final track = lib.byId('a')!;
    expect(track.title, 'Nuovo titolo');
    expect(track.tags, ['jazz', 'live']);
    expect(lib.tracksOf(playlist).single.artist, 'Nuovo artista');
    final bytes = await lib.coverFile(track)!.readAsBytes();
    expect(String.fromCharCodes(bytes.take(4)), 'RIFF');
    expect(String.fromCharCodes(bytes.skip(8).take(4)), 'WEBP');
    final info = await JustImage.info(BytesSource(bytes));
    expect([info.width, info.height], [320, 180]);
    final reopened = await Library.open(dir: dir);
    expect(reopened.byId('a')!.tags, ['jazz', 'live']);
    expect(reopened.byId('a')!.title, 'Nuovo titolo');
    expect(await reopened.coverFile(reopened.byId('a')!)!.exists(), isTrue);
    await reopened.add(audio('a'));
    expect(reopened.byId('a')!.title, 'Nuovo titolo');
    expect(reopened.byId('a')!.tags, ['jazz', 'live']);
  });

  test('copertina non valida non cancella dati o immagine precedente', () async {
    final lib = await Library.open(dir: dir);
    await lib.add(audio('a'));
    await lib.updateTrack('a', title: 'Prima', artist: 'Artista', tags: [], coverBytes: await imageBytes());
    final old = lib.byId('a')!;
    await expectLater(lib.updateTrack('a', title: 'Dopo', artist: 'Artista', tags: [],
        coverBytes: Uint8List.fromList([1, 2, 3])), throwsA(isA<Exception>()));
    expect(lib.byId('a')!.title, 'Prima');
    expect(lib.byId('a')!.coverFile, old.coverFile);
    expect(await lib.coverFile(old)!.exists(), isTrue);
  });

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
    final image = await imageBytes();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((req) {
      if (req.uri.path == '/maxres.jpg') {
        req.response.statusCode = 404; // maxres non esiste per tutti i video
      } else {
        req.response.add(image);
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

    final cover = lib.coverFile(lib.byId('a')!)!;
    expect(cover.path, endsWith('.webp'));
    final info = await JustImage.info(FileSource(cover));
    expect([info.width, info.height], [320, 180]);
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
