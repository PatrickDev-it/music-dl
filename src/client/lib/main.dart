import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app_scope.dart';
import 'downloader.dart';
import 'downloads.dart';
import 'library.dart';
import 'player.dart';
import 'server_settings.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Notifica, schermata di blocco e audio in background esistono solo su mobile.
  if (Platform.isAndroid || Platform.isIOS) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'dev.music.music_dl.playback',
      androidNotificationChannelName: 'Riproduzione',
      androidNotificationOngoing: true,
    );
  }
  final library = await Library.open();
  final server = await ServerSettings.open();
  runApp(MusicApp(
    library: library,
    player: PlayerController(library),
    downloads: DownloadManager(library, createDownloader(server)),
    server: server,
    tab: ValueNotifier(Tabs.home),
    themeMode: ValueNotifier(ThemeMode.system),
  ));
}

class MusicApp extends StatelessWidget {
  const MusicApp({
    super.key,
    required this.library,
    required this.player,
    required this.downloads,
    required this.server,
    required this.tab,
    required this.themeMode,
  });

  final Library library;
  final PlayerController player;
  final DownloadManager downloads;
  final ServerSettings server;
  final ValueNotifier<int> tab;
  final ValueNotifier<ThemeMode> themeMode;

  @override
  Widget build(BuildContext context) => AppScope(
        library: library,
        player: player,
        downloads: downloads,
        server: server,
        tab: tab,
        themeMode: themeMode,
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: themeMode,
          builder: (context, mode, _) => MaterialApp(
            title: 'Music DL',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: mode,
            // Su desktop il mouse non trascina le liste: senza, il carosello della Home
            // sarebbe irraggiungibile sul banco di prova Windows. Sul telefono non cambia nulla.
            scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
            builder: (context, child) => _SystemBars(child: child!),
            home: const Shell(),
          ),
        ),
      );
}

/// Icone della barra di stato scure sul chiaro e chiare sullo scuro, sotto
/// qualunque schermata (la barra di stato è trasparente: la schermata le sta dietro).
class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: child,
    );
  }
}
