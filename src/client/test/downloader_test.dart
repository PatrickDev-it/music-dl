import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_dl/ytdlp_downloader.dart';

void main() {
  test('parsePercent legge le righe di progresso e ignora il resto', () {
    expect(parsePercent('[download]  45.3% of 3.21MiB at 1.2MiB/s ETA 00:02'), 45.3);
    expect(parsePercent('[download] 100% of 3.21MiB in 00:00:02'), 100);
    expect(parsePercent('[ExtractAudio] Destination: a.mp3'), isNull);
  });

  test('gli argomenti di yt-dlp chiudono le opzioni prima del link', () {
    final dir = Directory('out');
    for (final args in [
      ytDlpInfoArgs('--exec=calc'),
      ytDlpDownloadArgs('--exec=calc', dir, 'abc'),
    ]) {
      expect(args.indexOf('--'), args.length - 2);
      expect(args.last, '--exec=calc');
      expect(args, contains('--no-playlist'));
    }
  });

  test('yt-dlp salva come <id>.mp3 nella cartella della libreria', () {
    final args = ytDlpDownloadArgs('u', Directory('out'), 'abc');
    expect(args[args.indexOf('-o') + 1], endsWith('abc.%(ext)s'));
  });
}
