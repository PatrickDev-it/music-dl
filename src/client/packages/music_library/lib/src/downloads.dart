import 'package:flutter/foundation.dart';

import 'audio_downloader.dart';
import 'library.dart';

enum JobState { running, done, failed }

class DownloadJob {
  DownloadJob(this.url);

  final String url;
  String? title;
  double progress = 0;
  JobState state = JobState.running;
  String? error;
}

/// I download in corso e conclusi della sessione. Più link possono scaricare insieme.
class DownloadManager extends ChangeNotifier {
  DownloadManager(this._library, this._downloader);

  final Library _library;
  final AudioDownloader _downloader;
  final List<DownloadJob> jobs = []; // dal più recente

  Future<void> start(String url) async {
    final job = DownloadJob(url.trim());
    jobs.insert(0, job);
    notifyListeners();
    try {
      final audio = await _downloader.download(job.url, _library.dir, (p) {
        // Un evento per chunk sono centinaia al secondo: ridisegniamo a ogni 1%.
        if (p >= 1 || p - job.progress >= 0.01) {
          job.progress = p;
          notifyListeners();
        }
      }, onTitle: (title) {
        job.title = title;
        notifyListeners();
      });
      job.title = audio.title;
      await _library.add(audio);
      job
        ..progress = 1
        ..state = JobState.done;
    } on DownloadException catch (e) {
      job
        ..state = JobState.failed
        ..error = e.message;
    } catch (e) {
      // Mai un fallimento muto: ciò che non sappiamo spiegare lo mostriamo com'è.
      job
        ..state = JobState.failed
        ..error = 'Errore imprevisto: $e';
    }
    notifyListeners();
  }

  void clearFinished() {
    jobs.removeWhere((j) => j.state != JobState.running);
    notifyListeners();
  }
}
