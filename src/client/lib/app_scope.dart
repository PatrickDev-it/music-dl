import 'package:flutter/material.dart';

import 'downloads.dart';
import 'library.dart';
import 'player.dart';
import 'server_settings.dart';

/// Indici delle tab della barra in basso.
abstract final class Tabs {
  static const home = 0;
  static const search = 1;
  static const add = 2;
  static const library = 3;
  static const playlists = 4;
}

/// I servizi condivisi dell'app, raggiungibili da qualsiasi schermata senza
/// passarli di costruttore in costruttore.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.library,
    required this.player,
    required this.downloads,
    required this.server,
    required this.tab,
    required this.themeMode,
    required super.child,
  });

  final Library library;
  final PlayerController player;
  final DownloadManager downloads;

  /// Indirizzo e chiave del server dei download (usato solo se `downloadsViaServer`).
  final ServerSettings server;

  /// Tab selezionata nella barra in basso (vedi `Tabs`).
  final ValueNotifier<int> tab;

  /// Tema chiaro/scuro: parte dal sistema, il tondo della Home lo cambia per la
  /// sessione (non viene salvato).
  final ValueNotifier<ThemeMode> themeMode;

  static AppScope of(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
