import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:just_image/just_image.dart';
import 'package:path_provider/path_provider.dart';

import 'audio_downloader.dart';
import 'files.dart';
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
      '${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}music',
    );
    await dir.create(recursive: true);

    final file = dir.file('library.json');
    var tracks = <Track>[];
    var playlists = <Playlist>[];
    if (await file.exists()) {
      try {
        final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        tracks = [
          for (final t in j['tracks'] as List)
            Track.fromJson(t as Map<String, dynamic>),
        ];
        playlists = [
          for (final p in j['playlists'] as List)
            Playlist.fromJson(p as Map<String, dynamic>),
        ];
      } catch (e) {
        // File illeggibile: lo conserviamo per un recupero a mano, non lo
        // sovrascriviamo con una libreria vuota.
        final saved = file.path.replaceFirst(
          RegExp(r'\.json$'),
          '.corrupt-${DateTime.now().millisecondsSinceEpoch}.json',
        );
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

  File? coverFile(Track t) =>
      t.coverFile == null ? null : dir.file(t.coverFile!);

  List<Track> tracksOf(Playlist p) => [
    for (final id in p.trackIds)
      if (_byId[id] != null) _byId[id]!,
  ];

  /// Registra un brano appena scaricato e ne salva la cover accanto all'audio.
  Future<void> add(DownloadedAudio d) async {
    final existing = _byId[d.id];
    final cover =
        existing?.coverFile ??
        await _saveServerCover(d.coverBytes) ??
        await _saveCover(d.thumbnailUrls);
    _tracks.removeWhere(
      (t) => t.id == d.id,
    ); // ri-scaricare sostituisce, non duplica
    _tracks.insert(
      0,
      Track(
        id: d.id,
        title: existing?.title ?? d.title,
        artist: existing?.artist ?? d.artist,
        duration: d.duration,
        audioFile: d.audioFile,
        coverFile: cover,
        tags: existing?.tags ?? const [],
        addedAt: DateTime.now(),
      ),
    );
    await _commit();
  }

  /// Aggiorna i dati senza cambiare l'identità del brano o il file audio.
  Future<void> updateTrack(
    String id, {
    required String title,
    required String artist,
    required List<String> tags,
    Uint8List? coverBytes,
  }) async {
    final old = _byId[id];
    if (old == null) throw StateError('Brano non più disponibile');
    final cleanTitle = title.trim();
    final cleanArtist = artist.trim();
    if (cleanTitle.isEmpty || cleanArtist.isEmpty) {
      throw ArgumentError('Titolo e artista sono obbligatori');
    }
    final cleanTags = <String>[];
    final seen = <String>{};
    for (final tag in tags) {
      final clean = tag.trim();
      if (clean.isNotEmpty && seen.add(clean.toLowerCase())) {
        cleanTags.add(clean);
      }
    }
    final newCover = coverBytes == null ? null : await _encodeCover(coverBytes);
    final current = _byId[id];
    if (current == null) {
      if (newCover != null) await dir.file(newCover).delete();
      throw StateError('Brano non più disponibile');
    }
    final index = _tracks.indexWhere((t) => t.id == id);
    _tracks[index] = current.copyWith(
      title: cleanTitle,
      artist: cleanArtist,
      tags: List.unmodifiable(cleanTags),
      coverFile: newCover,
    );
    try {
      await _commit();
    } catch (_) {
      _tracks[index] = current;
      _reindex();
      notifyListeners();
      if (newCover != null && await dir.file(newCover).exists()) {
        await dir.file(newCover).delete();
      }
      rethrow;
    }
    if (newCover != null &&
        current.coverFile != null &&
        current.coverFile != newCover) {
      final oldCover = dir.file(current.coverFile!);
      try {
        if (await oldCover.exists()) await oldCover.delete();
      } on FileSystemException catch (error) {
        debugPrint('Impossibile rimuovere la vecchia copertina: $error');
      }
    }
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
    final p = Playlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
    );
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
  Future<String?> _saveServerCover(Uint8List? bytes) async {
    if (bytes == null ||
        bytes.length < 12 ||
        bytes.length > 4 * 1024 * 1024 ||
        ascii.decode(bytes.sublist(0, 4), allowInvalid: true) != 'RIFF' ||
        ascii.decode(bytes.sublist(8, 12), allowInvalid: true) != 'WEBP') {
      return null;
    }
    try {
      final name = 'cover-${DateTime.now().microsecondsSinceEpoch}.webp';
      await dir.file(name).writeAsBytes(bytes, flush: true);
      return name;
    } on IOException {
      return null;
    }
  }

  Future<String?> _saveCover(List<String> urls) async {
    final client = HttpClient();
    try {
      for (final url in urls) {
        try {
          final req = await client
              .getUrl(Uri.parse(url))
              .timeout(const Duration(seconds: 15));
          final res = await req.close().timeout(const Duration(seconds: 15));
          if (res.statusCode != 200) {
            await res.drain<void>();
            continue;
          }
          final builder = BytesBuilder(copy: false);
          var length = 0;
          await for (final chunk in res.timeout(const Duration(seconds: 15))) {
            length += chunk.length;
            if (length > 15 * 1024 * 1024) {
              throw const FormatException('Copertina troppo grande');
            }
            builder.add(chunk);
          }
          return await _encodeCover(builder.takeBytes());
        } on Exception {
          continue;
        }
      }
      return null;
    } finally {
      client.close();
    }
  }

  /// Lanczos fino a 2x, limitato a 1280px per evitare immagini enormi.
  Future<String> _encodeCover(Uint8List bytes) async {
    if (bytes.length > 15 * 1024 * 1024) {
      throw const FormatException('Immagine troppo grande');
    }
    final info = await JustImage.info(BytesSource(bytes));
    if (info.width <= 0 ||
        info.height <= 0 ||
        info.width * info.height > 40000000) {
      throw const FormatException('Dimensioni immagine non supportate');
    }
    final scale = math.min(2.0, 1280 / math.max(info.width, info.height));
    final pipeline = bytes.justImage.resize(
      math.max(1, (info.width * scale).round()),
      math.max(1, (info.height * scale).round()),
    );
    var result = await pipeline.encode(OutputFormat.webp, quality: 78).run();
    // Evita cover sproporzionate senza sacrificare la qualità senza limiti.
    for (final quality in [68, 58]) {
      if (result.data.length <= 160 * 1024) break;
      result = await pipeline.encode(OutputFormat.webp, quality: quality).run();
    }
    final name = 'cover-${DateTime.now().microsecondsSinceEpoch}.webp';
    await dir.file(name).writeAsBytes(result.data, flush: true);
    return name;
  }

  Future<void> _commit() {
    _reindex();
    notifyListeners();
    return _saving = _saving.catchError((Object _) {}).then((_) => _write());
  }

  void _reindex() {
    _byId
      ..clear()
      ..addEntries(_tracks.map((t) => MapEntry(t.id, t)));
  }

  Future<void> _write() => writeJsonAtomic(dir.file('library.json'), {
    'tracks': [for (final t in _tracks) t.toJson()],
    'playlists': [for (final p in playlists) p.toJson()],
  });
}
