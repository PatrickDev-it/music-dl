import 'dart:async';
import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'downloader.dart';

/// Quanto aspettiamo una risposta (o il prossimo pezzo di audio) prima di dire che YouTube
/// non risponde. Serve perché la libreria, davanti a un rifiuto del flusso, rilegge
/// il manifest e riprova senza mai arrendersi: l'app restava a 0% e continuava a chiamare YouTube.
const _stall = Duration(seconds: 30);

/// Mobile: scarica lo stream audio direttamente da YouTube, senza yt-dlp.
/// Sceglie m4a (AAC), l'unico contenitore audio che AVPlayer di iOS riproduce.
class ExplodeDownloader implements AudioDownloader {
  @override
  Future<DownloadedAudio> download(
    String url,
    Directory dir,
    void Function(double progress) onProgress, {
    void Function(String title)? onTitle,
  }) async {
    final id = VideoId.parseVideoId(url);
    if (id == null) throw DownloadException('Questo non sembra un link di YouTube.');

    final yt = YoutubeExplode();
    final part = dir.file('$id.m4a.part');
    var waitingFor = 'la pagina del video'; // cosa stavamo aspettando, per il messaggio di errore
    try {
      final video = await yt.videos.get(id).timeout(_stall);
      onTitle?.call(video.title);
      waitingFor = "l'elenco dei flussi audio";
      final manifest = await yt.videos.streamsClient.getManifest(id).timeout(_stall);
      final streams = manifest.audioOnly.where((s) => s.container == StreamContainer.mp4);
      if (streams.isEmpty) throw DownloadException('Nessun audio m4a disponibile per questo video.');
      final stream = streams.withHighestBitrate();

      waitingFor = "l'audio";
      final total = stream.size.totalBytes;
      var received = 0;
      final sink = part.openWrite();
      try {
        await for (final chunk in yt.videos.streamsClient.get(stream).timeout(_stall)) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(received / total);
        }
      } finally {
        await sink.close();
      }
      if (received < total) throw DownloadException('Download interrotto: file incompleto.');

      final name = '$id.m4a';
      await part.rename(dir.file(name).path);
      return DownloadedAudio(
        id: id,
        title: video.title,
        artist: video.author,
        duration: video.duration ?? Duration.zero,
        audioFile: name,
        // maxres è 16:9 senza bande nere ma non esiste per tutti i video; medium sì.
        thumbnailUrls: [video.thumbnails.maxResUrl, video.thumbnails.mediumResUrl],
      );
    } on TimeoutException {
      throw DownloadException('YouTube non risponde: nessun dato per $waitingFor in ${_stall.inSeconds} secondi. '
          'Riprova tra poco.');
    } on RequestLimitExceededException {
      throw DownloadException('YouTube sta limitando le richieste da questa rete: riprova più tardi.');
    } on YoutubeExplodeException catch (e) {
      throw DownloadException('YouTube: ${e.message}');
    } on IOException {
      throw DownloadException('Connessione assente o interrotta.');
    } finally {
      yt.close();
      if (part.existsSync()) part.deleteSync();
    }
  }
}
