import 'dart:io';

import 'explode_downloader.dart';
import 'ytdlp_downloader.dart';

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

/// Unico punto in cui si sceglie come si scarica, per piattaforma:
/// su desktop esiste yt-dlp, su iOS/Android no (vedi rfc/001).
AudioDownloader createDownloader() =>
    Platform.isWindows ? YtDlpDownloader() : ExplodeDownloader();

extension DirectoryFile on Directory {
  File file(String name) => File('$path${Platform.pathSeparator}$name');
}
