import 'dart:io';
import 'dart:typed_data';

import 'package:music_library/music_library.dart';

import 'choice.dart';
import 'server_client.dart';
import 'server_settings.dart';

/// Quanto pesa, nella barra di avanzamento, il download sul server rispetto al trasferimento
/// verso il telefono: il primo passa da Tor ed è di gran lunga il più lento.
const _serverShare = 0.85;

/// Telefono: chiede l'audio al server dei download (rfc/002), che lo scarica da YouTube
/// con yt-dlp attraverso Tor, e poi lo riceve come m4a, l'unico audio che iOS riproduce.
class RemoteDownloader implements AudioDownloader {
  RemoteDownloader(
    this._settings, {
    this.pollEvery = const Duration(seconds: 1),
    this.patience = const Duration(minutes: 30),
    this.pollFailures = 10,
    this.timeout = const Duration(seconds: 30),
    this.resumeDelay = const Duration(seconds: 2),
  });

  final ServerSettings _settings;

  /// Ogni quanto si chiede al server a che punto è.
  final Duration pollEvery;

  /// Oltre questo tempo un job non ancora finito è un errore (il server fa al massimo
  /// 4 tentativi da 5 minuti, più l'attesa in coda).
  final Duration patience;

  /// Quante letture di stato di fila possono fallire per la rete prima di arrendersi:
  /// il telefono che passa dal Wi-Fi alla rete mobile non deve far perdere il brano.
  final int pollFailures;
  final Duration timeout;
  final Duration resumeDelay;

  @override
  Future<DownloadedAudio> download(
    String url,
    Directory dir,
    void Function(double progress) onProgress, {
    void Function(String title)? onTitle,
  }) async {
    final id = requireVideoId(url);
    final base = _settings.base;
    if (base == null || _settings.key.isEmpty) {
      throw DownloadException(serverErrorMessage('not_configured'));
    }
    final client = ServerClient(
      base,
      _settings.key,
      timeout: timeout,
      resumeDelay: resumeDelay,
    );
    final part = dir.file('$id.m4a.part');
    String? jobId;
    try {
      var job = await client.submit(id);
      jobId = job.id;
      final deadline = DateTime.now().add(patience);
      var failures = 0;
      var titled = false;
      while (true) {
        if (!titled && job.title.isNotEmpty) {
          titled = true;
          onTitle?.call(job.title);
        }
        onProgress(job.progress * _serverShare);
        if (job.state == ServerJobState.done) break;
        if (job.state == ServerJobState.failed) {
          throw ServerException(job.errorCode ?? 'failed');
        }
        if (!DateTime.now().isBefore(deadline)) {
          throw const ServerException('timeout');
        }
        await Future<void>.delayed(pollEvery);
        try {
          job = await client.job(job.id);
          failures = 0;
        } on ServerException catch (e) {
          if (!e.transient || ++failures > pollFailures) rethrow;
        }
      }

      final size = job.size;
      if (size == null || size <= 0) {
        throw const ServerException('bad_response');
      }
      await client.fetchAudio(
        job.id,
        part,
        size: size,
        onBytes: (received) =>
            onProgress(_serverShare + (1 - _serverShare) * received / size),
      );
      Uint8List? cover;
      if (job.coverSize case final int coverSize) {
        try {
          cover = await client.fetchCover(job.id, coverSize);
        } on ServerException {
          // Una copertina non deve compromettere il download audio.
        }
      }
      final name = '$id.m4a';
      await part.rename(dir.file(name).path);
      return DownloadedAudio(
        id: id,
        title: job.title.isEmpty ? id : job.title,
        artist: job.artist,
        duration: job.duration,
        audioFile: name,
        thumbnailUrls: job.thumbnails,
        coverBytes: cover,
      );
    } on ServerException catch (e) {
      throw DownloadException(serverErrorMessage(e.code));
    } finally {
      if (part.existsSync()) part.deleteSync();
      if (jobId != null) {
        try {
          await client.delete(jobId); // libera subito il disco del server
        } on ServerException {
          // irraggiungibile: il server lo cancella da solo dopo 15 minuti
        }
      }
      client.close();
    }
  }
}

/// Il testo per l'utente di ogni codice di errore del server o del trasporto: l'unico posto
/// dove sono scritti, per i download e per la prova di connessione.
String serverErrorMessage(String code) => switch (code) {
  'not_configured' =>
    'Il server dei download non è configurato: aprilo dalla scheda in alto e '
        'incolla indirizzo e chiave.',
  'unauthorized' => 'Il server ha rifiutato la chiave: controllala nelle impostazioni del server.',
  'rate_limited' =>
    'Hai raggiunto il limite di download all\'ora: riprova più tardi.',
  'busy' =>
    'Il server è occupato con altri download: riprova tra qualche minuto.',
  'bad_id' => 'Questo non sembra il link di un video di YouTube.',
  'age_restricted' =>
    'Il video è vietato ai minori: YouTube non lo dà senza accesso.',
  'blocked' => 'YouTube ha rifiutato il server anche cambiando indirizzo più volte: riprova più tardi.',
  'private' => 'Il video è privato.',
  'members' => 'Il video è riservato ai membri del canale.',
  'too_big' => 'L\'audio di questo video è troppo grande per il server.',
  'rejected' =>
    'Le dirette e i video più lunghi di 4 ore non si possono scaricare.',
  'no_m4a' => 'Questo video non ha un audio m4a da scaricare.',
  'unavailable' =>
    'Il video non è disponibile: rimosso, o non visibile dal server.',
  'network' =>
    'Il server non è riuscito a raggiungere YouTube: riprova tra poco.',
  'exposed' =>
    'Il server ha fermato i download per proteggere il suo indirizzo: va controllato '
        'prima di riprovare.',
  'not_found' =>
    'Il server non ha più questo download (forse si è riavviato): riprova.',
  'unreachable' =>
    'Il server non risponde: controlla la connessione e l\'indirizzo.',
  'timeout' => 'Il server non ha risposto in tempo: riprova tra poco.',
  'tls' => 'Il certificato del server non è valido: controlla l\'indirizzo.',
  'bad_response' =>
    'Il server ha dato una risposta inattesa: controlla l\'indirizzo.',
  _ => 'Il server non è riuscito a scaricare questo video ($code).',
};
