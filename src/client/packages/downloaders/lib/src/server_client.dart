import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Un errore del server dei download (rfc/002) con il suo codice: quelli dell'API
/// (`unauthorized`, `busy`, `blocked`...) più quelli del trasporto, decisi qui:
/// `unreachable`, `timeout`, `tls`, `bad_response`. Il testo per l'utente lo sceglie
/// chi lo mostra; qui non c'è mai la chiave.
class ServerException implements Exception {
  const ServerException(this.code);
  final String code;

  /// Un guasto di rete: riprovare la stessa richiesta può bastare.
  bool get transient => code == 'unreachable' || code == 'timeout';

  @override
  String toString() => 'ServerException($code)';
}

enum ServerJobState { queued, running, done, failed }

/// Un lavoro sul server, come lo descrive `GET /v1/jobs/<id>`.
class ServerJob {
  const ServerJob({
    required this.id,
    required this.state,
    this.title = '',
    this.artist = '',
    this.duration = Duration.zero,
    this.progress = 0,
    this.size,
    this.errorCode,
    this.thumbnails = const [],
    this.coverSize,
  });

  /// Una risposta che non ha questa forma è `bad_response`, mai un job a metà.
  factory ServerJob.fromJson(Map<String, dynamic> j) {
    try {
      return ServerJob(
        id: j['id'] as String,
        state: ServerJobState.values.byName(j['state'] as String),
        title: j['title'] as String? ?? '',
        artist: j['artist'] as String? ?? '',
        duration: Duration(seconds: (j['duration'] as num?)?.round() ?? 0),
        progress: ((j['progress'] as num?)?.toDouble() ?? 0).clamp(0, 1),
        size: j['size'] as int?,
        errorCode: (j['error'] as Map<String, dynamic>?)?['code'] as String?,
        thumbnails: [
          for (final t in j['thumbnails'] as List? ?? const []) t as String,
        ],
        coverSize: j['cover_size'] as int?,
      );
    } on TypeError {
      throw const ServerException('bad_response');
    } on ArgumentError {
      throw const ServerException(
        'bad_response',
      ); // uno stato che non conosciamo
    }
  }

  final String id;
  final ServerJobState state;
  final String title;
  final String artist;
  final Duration duration;

  /// Avanzamento del download sul server, 0-1.
  final double progress;

  /// Byte dell'audio, noto solo quando il job è `done`.
  final int? size;
  final String? errorCode;
  final List<String> thumbnails;
  final int? coverSize;
}

/// Il protocollo HTTP del server dei download, e nient'altro: niente testi per
/// l'utente, niente file della libreria. Un'istanza per download, poi [close].
class ServerClient {
  ServerClient(
    this.base,
    this._key, {
    this.timeout = const Duration(seconds: 30),
    this.resumes = 3,
    this.resumeDelay = const Duration(seconds: 2),
  }) : _http = HttpClient()..connectionTimeout = timeout;

  /// Indirizzo del server già normalizzato (vedi `serverUri`).
  final Uri base;
  final String _key;

  /// Quanto si aspetta una risposta, o il prossimo pezzo di una risposta.
  final Duration timeout;

  /// Quante volte si riprende l'audio dal byte a cui si era arrivati, se la rete cade.
  final int resumes;
  final Duration resumeDelay;
  final HttpClient _http;

  Future<void> status() => _guard(() async {
    await _readJson(await _open('GET', '/v1/status'));
  });

  Future<ServerJob> submit(String videoId) => _guard(
    () async => ServerJob.fromJson(
      await _readJson(await _open('POST', '/v1/jobs', body: {'id': videoId})),
    ),
  );

  Future<ServerJob> job(String id) => _guard(
    () async =>
        ServerJob.fromJson(await _readJson(await _open('GET', '/v1/jobs/$id'))),
  );

  Future<void> delete(String id) => _guard(() async {
    await (await _open('DELETE', '/v1/jobs/$id')).drain<void>();
  });

  /// Scrive in [file] l'audio del job (che deve essere `done`, di [size] byte), riportando
  /// i byte ricevuti su [onBytes]. Se la connessione cade a metà riprende dal punto in
  /// cui era, con Range, fino a [resumes] volte.
  Future<void> fetchAudio(
    String id,
    File file, {
    required int size,
    void Function(int received)? onBytes,
  }) async {
    final sink = file.openWrite();
    // Aggiornato a ogni pezzo scritto, non a fine richiesta: una richiesta che cade a metà
    // lancia senza restituire nulla, e la ripresa deve partire da ciò che è già nel file.
    var received = 0;
    void wrote(int total) {
      received = total;
      onBytes?.call(total);
    }

    try {
      for (var attempt = 0; ; attempt++) {
        try {
          await _guard(() => _pull(id, sink, received, size, wrote));
        } on ServerException catch (e) {
          if (!e.transient || attempt >= resumes) rethrow;
        }
        if (received == size) return;
        if (attempt >= resumes) throw const ServerException('unreachable');
        await Future<void>.delayed(resumeDelay);
      }
    } finally {
      await sink.close();
    }
  }

  /// La cover segue lo stesso canale autenticato, senza redirect o allocazioni illimitate.
  Future<Uint8List> fetchCover(String id, int size) => _guard(() async {
    if (size < 12 || size > 4 * 1024 * 1024) {
      throw const ServerException('bad_response');
    }
    final response = await _open('GET', '/v1/jobs/$id/cover');
    if (response.statusCode != HttpStatus.ok ||
        response.contentLength != size ||
        response.headers.contentType?.mimeType != 'image/webp') {
      await response.drain<void>().catchError((_) {});
      throw const ServerException('bad_response');
    }
    final bytes = BytesBuilder(copy: false);
    var length = 0;
    await for (final chunk in response.timeout(timeout)) {
      length += chunk.length;
      if (length > size) throw const ServerException('bad_response');
      bytes.add(chunk);
    }
    final data = bytes.takeBytes();
    if (data.length != size ||
        ascii.decode(data.sublist(0, 4), allowInvalid: true) != 'RIFF' ||
        ascii.decode(data.sublist(8, 12), allowInvalid: true) != 'WEBP') {
      throw const ServerException('bad_response');
    }
    return data;
  });

  void close() => _http.close(force: true);

  /// Riceve l'audio da [from] in poi e dice a [wrote] fin dove è arrivato, pezzo per pezzo.
  Future<void> _pull(
    String id,
    IOSink sink,
    int from,
    int size,
    void Function(int received) wrote,
  ) async {
    final response = await _open(
      'GET',
      '/v1/jobs/$id/audio',
      headers: {if (from > 0) HttpHeaders.rangeHeader: 'bytes=$from-'},
    );
    // Ciò che arriva deve proseguire esattamente il file: altrimenti si cucirebbero pezzi sbagliati.
    final contentRange = response.headers.value(HttpHeaders.contentRangeHeader);
    final continues = from == 0
        ? response.statusCode == HttpStatus.ok
        : response.statusCode == HttpStatus.partialContent &&
              contentRange == 'bytes $from-${size - 1}/$size';
    if (!continues || response.contentLength != size - from) {
      await response.drain<void>().catchError((_) {});
      throw const ServerException('bad_response');
    }
    var received = from;
    await for (final data in response.timeout(timeout)) {
      received += data.length;
      if (received > size) throw const ServerException('bad_response');
      sink.add(data);
      wrote(received);
    }
    await sink.flush();
  }

  Future<HttpClientResponse> _open(
    String method,
    String path, {
    Object? body,
    Map<String, String> headers = const {},
  }) async {
    final request = await _http
        .openUrl(method, base.replace(path: '${base.path}$path'))
        .timeout(timeout);
    // Un redirect porterebbe la chiave dove non l'abbiamo mandata.
    request.followRedirects = false;
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $_key');
    headers.forEach(request.headers.set);
    if (body != null) {
      final bytes = utf8.encode(jsonEncode(body));
      request.headers.contentType = ContentType.json;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close().timeout(timeout);
    if (response.statusCode >= 300) throw await _failure(response);
    return response;
  }

  /// Il codice dell'errore che il server ha scritto nella risposta, o uno dedotto dallo stato HTTP
  /// se la risposta non viene da lui (un proxy, un portale captive).
  Future<ServerException> _failure(HttpClientResponse response) async {
    String? code;
    try {
      final j = await _readJson(response);
      code = (j['error'] as Map<String, dynamic>?)?['code'] as String?;
    } on Object {
      // corpo non nostro: decide lo stato HTTP
    }
    return ServerException(
      code ??
          switch (response.statusCode) {
            HttpStatus.unauthorized => 'unauthorized',
            HttpStatus.notFound => 'not_found',
            HttpStatus.badGateway ||
            HttpStatus.serviceUnavailable ||
            HttpStatus.gatewayTimeout => 'unreachable',
            _ => 'bad_response',
          },
    );
  }

  Future<Map<String, dynamic>> _readJson(HttpClientResponse response) async {
    final text = await response.transform(utf8.decoder).join().timeout(timeout);
    try {
      return jsonDecode(text) as Map<String, dynamic>;
    } on FormatException {
      throw const ServerException('bad_response');
    } on TypeError {
      throw const ServerException('bad_response');
    }
  }

  /// Ogni guasto del trasporto diventa un [ServerException] con il suo codice.
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on TimeoutException {
      throw const ServerException('timeout');
    } on TlsException {
      throw const ServerException('tls');
    } on IOException {
      throw const ServerException('unreachable');
    }
  }
}
