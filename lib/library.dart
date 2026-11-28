import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'downloader.dart';
import 'models.dart';

/// La libreria offline: brani e playlist, salvati in `library.json` accanto ai
/// file audio. Ogni modifica notifica gli ascoltatori e poi scrive su disco.
class Library extends ChangeNotifier {
  Library._(this.dir, List<Track> tracks, this.playlists) : _tracks = tracks {
    _reindex();
  }

  final Directory dir;
  final List<Playlist> playlists;
  final List<Track> _tracks; // dal più recente
  final Map<String, Track> _byId = {};
  Future<void> _saving = Future.value();

  /// Apre la libreria in [dir] (di default la cartella Application Support).
  static Future<Library> open({Directory? dir}) async {
    dir ??= Directory(
        '${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}music');
    await dir.create(recursive: true);

    final file = dir.file('library.json');
    var tracks = <Track>[];
    var playlists = <Playlist>[];
    if (await file.exists()) {
      try {
        final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        tracks = [for (final t in j['tracks'] as List) Track.fromJson(t as Map<String, dynamic>)];
        playlists = [
          for (final p in j['playlists'] as List) Playlist.fromJson(p as Map<String, dynamic>)
        ];
      } catch (e) {
        // File illeggibile: lo conserviamo per un recupero a mano, non lo
        // sovrascriviamo con una libreria vuota.
        final saved = file.path.replaceFirst(
            RegExp(r'\.json$'), '.corrupt-${DateTime.now().millisecondsSinceEpoch}.json');
        await file.rename(saved);
        debugPrint('library.json illeggibile ($e), conservato in $saved');
        tracks = [];
        playlists = [];
      }
    }
    return Library._(dir, tracks, playlists);
  }

  List<Track> get tracks => List.unmodifiable(_tracks);

  Track? byId(String id) => _byId[id];

  File audioFile(Track t) => dir.file(t.audioFile);

  File? coverFile(Track t) => t.coverFile == null ? null : dir.file(t.coverFile!);

  List<Track> tracksOf(Playlist p) =>
      [for (final id in p.trackIds) if (_byId[id] != null) _byId[id]!];

  /// Registra un brano appena scaricato e ne salva la cover accanto all'audio.
  Future<void> add(DownloadedAudio d) async {
    final cover = await _saveCover(d.id, d.thumbnailUrls);
    _tracks.removeWhere((t) => t.id == d.id); // ri-scaricare sostituisce, non duplica
    _tracks.insert(
      0,
      Track(
        id: d.id,
        title: d.title,
        artist: d.artist,
        duration: d.duration,
        audioFile: d.audioFile,
        coverFile: cover,
        addedAt: DateTime.now(),
      ),
    );
    await _commit();
  }

  Future<void> remove(Track t) async {
    _tracks.removeWhere((x) => x.id == t.id);
    for (final p in playlists) {
      p.trackIds.remove(t.id);
    }
    for (final name in [t.audioFile, t.coverFile]) {
      if (name == null) continue;
      final f = dir.file(name);
      if (await f.exists()) await f.delete();
    }
    await _commit();
  }

  Future<Playlist> createPlaylist(String name) async {
    final p = Playlist(id: DateTime.now().microsecondsSinceEpoch.toString(), name: name);
    playlists.insert(0, p);
    await _commit();
    return p;
  }

  Future<void> renamePlaylist(Playlist p, String name) {
    p.name = name;
    return _commit();
  }

  Future<void> deletePlaylist(Playlist p) {
    playlists.remove(p);
    return _commit();
  }

  Future<void> addToPlaylist(Playlist p, Track t) {
    if (!p.trackIds.contains(t.id)) p.trackIds.add(t.id);
    return _commit();
  }

  Future<void> removeFromPlaylist(Playlist p, Track t) {
    p.trackIds.remove(t.id);
    return _commit();
  }

  /// Cover best-effort: prova gli URL in ordine; se nessuno risponde (o manca la
  /// rete) il brano si aggiunge lo stesso, senza copertina.
  Future<String?> _saveCover(String id, List<String> urls) async {
    final client = HttpClient();
    try {
      for (final url in urls) {
        try {
          final req = await client.getUrl(Uri.parse(url)).timeout(const Duration(seconds: 15));
          final res = await req.close().timeout(const Duration(seconds: 15));
          if (res.statusCode != 200) {
            await res.drain<void>();
            continue;
          }
          final name = '$id.jpg';
          await res.pipe(dir.file(name).openWrite());
          return name;
        } on Exception {
          continue;
        }
      }
      return null;
    } finally {
      client.close();
    }
  }

  Future<void> _commit() {
    _reindex();
    notifyListeners();
    return _saving = _saving.whenComplete(_write);
  }

  void _reindex() {
    _byId
      ..clear()
      ..addEntries(_tracks.map((t) => MapEntry(t.id, t)));
  }

  /// Scrittura atomica: file temporaneo + rename, così un crash a metà non
  /// lascia mai un `library.json` troncato.
  Future<void> _write() async {
    final tmp = dir.file('library.json.tmp');
    await tmp.writeAsString(jsonEncode({
      'tracks': [for (final t in _tracks) t.toJson()],
      'playlists': [for (final p in playlists) p.toJson()],
    }));
    await tmp.rename(dir.file('library.json').path);
  }
}
