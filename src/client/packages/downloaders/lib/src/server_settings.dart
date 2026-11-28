import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:music_library/music_library.dart';
import 'package:path_provider/path_provider.dart';

/// Indirizzo e chiave del server dei download (rfc/002), in `server.json` nella cartella di
/// supporto. Non stanno nel codice né nell'IPA: il repo è pubblico, la chiave la incolla l'utente.
class ServerSettings extends ChangeNotifier {
  ServerSettings._(this._file, this._url, this._key);

  final File _file;
  String _url;
  String _key;

  static Future<ServerSettings> open({Directory? dir}) async {
    dir ??= await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final file = dir.file('server.json');
    var url = '';
    var key = '';
    if (await file.exists()) {
      try {
        final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        url = j['url'] as String? ?? '';
        key = j['key'] as String? ?? '';
      } catch (_) {
        // Illeggibile: si riparte da vuoto, l'utente reincolla due righe. Mai un errore all'avvio.
      }
    }
    return ServerSettings._(file, url, key);
  }

  String get url => _url;
  String get key => _key;

  /// Indirizzo del server già normalizzato, o null se non c'è o non è valido.
  Uri? get base => serverUri(_url);

  bool get configured => base != null && _key.isNotEmpty;

  Future<void> save({required String url, required String key}) async {
    _url = url.trim();
    _key = key.trim();
    notifyListeners();
    await writeJsonAtomic(_file, {'url': _url, 'key': _key});
  }
}

/// "music.example.com" diventa https://music.example.com. Null se non è un indirizzo valido:
/// serve https (iOS rifiuta il resto), salvo http su questa stessa macchina per le prove.
Uri? serverUri(String text) {
  var s = text.trim();
  if (s.isEmpty) return null;
  if (!s.contains('://')) s = 'https://$s';
  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) return null;
  final loopback = const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);
  if (uri.scheme != 'https' && !(uri.scheme == 'http' && loopback)) return null;
  return uri.replace(path: uri.path.replaceFirst(RegExp(r'/+$'), ''));
}
