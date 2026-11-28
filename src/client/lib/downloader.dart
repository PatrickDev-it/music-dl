import 'dart:io';

import 'remote_downloader.dart';
import 'server_settings.dart';
import 'youtube_link.dart';
import 'ytdlp_downloader.dart';

export 'files.dart' show DirectoryFile;

/// Errore leggibile dall'utente (link non valido, rete assente, yt-dlp mancante...).
class DownloadException implements Exception {
  DownloadException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Esito di un download: il file audio è già in cartella, la cover no.
class DownloadedAudio {
  const DownloadedAudio({
    required this.id,
    required this.title,
    required this.artist,
    required this.duration,
    required this.audioFile,
    this.thumbnailUrls = const [],
  });

  final String id;
  final String title;
  final String artist;
  final Duration duration;

  /// Nome del file dentro la cartella passata a [AudioDownloader.download].
  final String audioFile;

  /// Copertine possibili, dalla migliore: la prima che risponde viene salvata.
  final List<String> thumbnailUrls;
}

abstract interface class AudioDownloader {
  /// Scarica l'audio di [url] in [dir] e riporta l'avanzamento (0-1) su
  /// [onProgress]; [onTitle] arriva appena il titolo è noto, prima del download.
  /// Se fallisce non lascia file parziali: lancia [DownloadException].
  Future<DownloadedAudio> download(
    String url,
    Directory dir,
    void Function(double progress) onProgress, {
    void Function(String title)? onTitle,
  });
}

/// L'id del video a cui punta [url]: lo stesso controllo per ogni downloader.
String requireVideoId(String url) =>
    youtubeVideoId(url) ??
    (throw DownloadException('Questo non sembra il link di un video di YouTube.'));

/// Se i download passano dal server (rfc/002): sempre su telefono, su Windows no, dove c'è yt-dlp.
/// `--dart-define=MUSICDL_SERVER=true` lo forza anche su Windows, per provare il server dal banco.
bool get downloadsViaServer =>
    !Platform.isWindows || const bool.fromEnvironment('MUSICDL_SERVER');

/// Unico punto in cui si sceglie come si scarica, per piattaforma (vedi rfc/001, rfc/002).
AudioDownloader createDownloader(ServerSettings server) =>
    downloadsViaServer ? RemoteDownloader(server) : YtDlpDownloader();
