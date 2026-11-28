import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'downloader.dart';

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
    try {
      final video = await yt.videos.get(id);
      onTitle?.call(video.title);
      final manifest = await yt.videos.streamsClient.getManifest(id);
      final streams = manifest.audioOnly.where((s) => s.container == StreamContainer.mp4);
      if (streams.isEmpty) throw DownloadException('Nessun audio m4a disponibile per questo video.');
      final stream = streams.withHighestBitrate();

      final total = stream.size.totalBytes;
      var received = 0;
      final sink = part.openWrite();
      try {
        await for (final chunk in yt.videos.streamsClient.get(stream)) {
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
