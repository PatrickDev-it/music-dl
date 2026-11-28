import 'dart:convert';
import 'dart:io';

import 'package:music_library/music_library.dart';

import 'choice.dart';
import 'youtube_link.dart';

final _percent = RegExp(r'\[download\]\s+(\d+(?:\.\d+)?)%');

/// Percentuale (0-100) di una riga di progresso di yt-dlp, o null.
double? parsePercent(String line) {
  final m = _percent.firstMatch(line);
  return m == null ? null : double.parse(m[1]!);
}

// `--` chiude le opzioni: un link che inizia con `-` non diventa un flag.

/// Argomenti per leggere i metadati di un solo video (mai la playlist intera).
List<String> ytDlpInfoArgs(String url) =>
    ['--no-playlist', '--dump-single-json', '--encoding', 'utf-8', '--', url];

/// Argomenti per scaricare l'audio come `<id>.mp3` dentro [dir].
List<String> ytDlpDownloadArgs(String url, Directory dir, String id) => [
      '-x',
      '--audio-format', 'mp3',
      '--audio-quality', '0',
      '--no-playlist',
      '--newline',
      '--encoding', 'utf-8',
      '-o', dir.file('$id.%(ext)s').path,
      '--',
      url,
    ];

/// Desktop: delega a `yt-dlp` (e ffmpeg per l'mp3), che deve essere nel PATH.
class YtDlpDownloader implements AudioDownloader {
  static const _utf8 = Utf8Codec(allowMalformed: true);

  @override
  Future<DownloadedAudio> download(
    String url,
    Directory dir,
    void Function(double progress) onProgress, {
    void Function(String title)? onTitle,
  }) async {
    final link = youtubeWatchUrl(requireVideoId(url));
    final info = await _info(link);
    final id = info['id'] as String;
    final title = info['title'] as String? ?? id;
    onTitle?.call(title);
    try {
      await _fetch(ytDlpDownloadArgs(link, dir, id), onProgress);
    } on DownloadException {
      _removePartials(dir, id);
      rethrow;
    }
    return DownloadedAudio(
      id: id,
      title: title,
      artist: (info['uploader'] ?? info['channel'] ?? '') as String,
      duration: Duration(seconds: (info['duration'] as num?)?.round() ?? 0),
      audioFile: '$id.mp3',
      thumbnailUrls: [if (info['thumbnail'] case final String t) t],
    );
  }

  Future<Map<String, dynamic>> _info(String url) async {
    final ProcessResult r;
    try {
      r = await Process.run('yt-dlp', ytDlpInfoArgs(url),
          stdoutEncoding: _utf8, stderrEncoding: _utf8);
    } on ProcessException {
      throw _missing();
    }
    if (r.exitCode != 0) throw DownloadException(_lastLine('${r.stderr}', r.exitCode));
    return jsonDecode(r.stdout as String) as Map<String, dynamic>;
  }

  Future<void> _fetch(List<String> args, void Function(double) onProgress) async {
    final Process process;
    try {
      process = await Process.start('yt-dlp', args);
    } on ProcessException {
      throw _missing();
    }
    final errors = StringBuffer();
    final stderrDone =
        process.stderr.transform(_utf8.decoder).forEach(errors.write);
    await for (final line
        in process.stdout.transform(_utf8.decoder).transform(const LineSplitter())) {
      final percent = parsePercent(line);
      if (percent != null) onProgress(percent / 100);
    }
    await stderrDone;
    final code = await process.exitCode;
    if (code != 0) throw DownloadException(_lastLine('$errors', code));
  }

  void _removePartials(Directory dir, String id) {
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      if (name.startsWith('$id.') && (name.endsWith('.part') || name.endsWith('.ytdl'))) {
        f.deleteSync();
      }
    }
  }

  DownloadException _missing() =>
      DownloadException('yt-dlp non trovato: installalo e aggiungilo al PATH.');

  String _lastLine(String stderr, int code) {
    final lines = stderr.trim().split(RegExp(r'\r?\n')).where((l) => l.isNotEmpty);
    return lines.isEmpty ? 'yt-dlp è terminato con codice $code.' : lines.last;
  }
}
