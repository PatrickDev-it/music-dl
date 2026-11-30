import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:music_library/music_library.dart';

/// Coda di riproduzione sopra `just_audio`. Notifica a ogni cambio di brano,
/// stato play/pausa, shuffle e repeat; la posizione ha il suo stream, così la
/// barra di avanzamento non fa ridisegnare tutta l'app.
class PlayerController extends ChangeNotifier {
  PlayerController(this._library) {
    _library.addListener(_libraryChanged);
    for (final stream in [
      _player.currentIndexStream,
      _player.playerStateStream,
      _player.shuffleModeEnabledStream,
      _player.loopModeStream,
    ]) {
      _subscriptions.add(stream.listen((_) => notifyListeners()));
    }
  }

  final Library _library;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  List<Track> _queue = const [];

  static const _playAttempts = 3;
  static const _playSettle = Duration(milliseconds: 300);

  /// Cambia a ogni richiesta dell'utente (nuova coda, pausa, stop): un
  /// tentativo di avvio ancora in corso, vedendolo cambiato, si ferma.
  int _intent = 0;

  /// Ultimo errore di riproduzione, da mostrare una volta e poi azzerare.
  String? error;

  Track? get current {
    final i = _player.currentIndex;
    if (i == null || i >= _queue.length) return null;
    return _library.byId(_queue[i].id) ?? _queue[i];
  }

  void _libraryChanged() => notifyListeners();

  bool get playing => _player.playing;
  bool get shuffle => _player.shuffleModeEnabled;
  LoopMode get loop => _player.loopMode;
  Stream<Duration> get position => _player.positionStream;

  /// Riproduce [tracks] a partire da [index]; con [shuffle] parte da un brano a caso.
  Future<void> playQueue(List<Track> tracks, {int index = 0, bool shuffle = false}) async {
    if (tracks.isEmpty) return;
    final start = shuffle ? Random().nextInt(tracks.length) : index;
    try {
      _queue = tracks;
      await _player.setAudioSources(
        [for (final t in tracks) _source(t)],
        initialIndex: start,
      );
      await _player.setShuffleModeEnabled(shuffle);
      await _startPlaying(tracks[start]);
    } on PlayerException catch (e) {
      error = 'Impossibile riprodurre "${tracks[start].title}": ${e.message ?? 'file non valido'}';
      notifyListeners();
    }
  }

  /// Chiede il play e controlla che sia partito davvero.
  ///
  /// just_audio imposta `playing = true` subito, poi attende la sessione audio.
  /// Se in quell'attimo arriva dal plugin Windows un evento vecchio con
  /// `playing: false` (lo manda dopo ogni load), `play()` rinuncia senza dire
  /// nulla e non scrive al player nativo: il brano resta fermo a 0:00. Lo stato
  /// dopo una breve attesa è l'unico segnale affidabile, quindi se non suona
  /// si riprova; se non parte nemmeno così lo si dice all'utente.
  Future<void> _startPlaying(Track t) async {
    final intent = ++_intent;
    for (var attempt = 0; attempt < _playAttempts; attempt++) {
      await Future.any([_player.play(), Future<void>.delayed(_playSettle)]);
      if (_player.playing || intent != _intent) return;
    }
    error = 'Impossibile avviare "${t.title}": riprova.';
    notifyListeners();
  }

  AudioSource _source(Track t) {
    final cover = _library.coverFile(t);
    return AudioSource.file(
      _library.audioFile(t).path,
      tag: MediaItem(
        id: t.id,
        title: t.title,
        artist: t.artist,
        duration: t.duration,
        artUri: cover?.uri,
      ),
    );
  }

  /// Se [t] sta suonando, ferma tutto: il suo file sta per sparire dal disco.
  Future<void> stopIfPlaying(Track t) async {
    if (current?.id != t.id) return;
    _intent++;
    await _player.stop();
    _queue = const [];
    notifyListeners();
  }

  void toggle() {
    _intent++;
    _player.playing ? _player.pause() : _player.play();
  }

  Future<void> next() => _player.seekToNext();
  Future<void> previous() => _player.seekToPrevious();
  Future<void> seek(Duration to) => _player.seek(to);
  Future<void> toggleShuffle() => _player.setShuffleModeEnabled(!shuffle);

  Future<void> cycleLoop() => _player.setLoopMode(switch (loop) {
        LoopMode.off => LoopMode.all,
        LoopMode.all => LoopMode.one,
        LoopMode.one => LoopMode.off,
      });

  @override
  void dispose() {
    _library.removeListener(_libraryChanged);
    for (final s in _subscriptions) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
