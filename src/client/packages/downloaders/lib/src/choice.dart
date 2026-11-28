import 'dart:io';

import 'package:music_library/music_library.dart';

import 'remote_downloader.dart';
import 'server_settings.dart';
import 'youtube_link.dart';
import 'ytdlp_downloader.dart';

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
