import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:downloaders/downloaders.dart';
import 'package:music_library/music_library.dart';

void main() {
  test('serverUri: https di default, http solo su questa macchina, niente credenziali nel link', () {
    expect(serverUri('music.example.com').toString(), 'https://music.example.com');
    expect(serverUri(' https://music.example.com/// ').toString(), 'https://music.example.com');
    expect(serverUri('https://example.com/musicdl/').toString(), 'https://example.com/musicdl');
    expect(serverUri('http://127.0.0.1:8742').toString(), 'http://127.0.0.1:8742');
    expect(serverUri('http://localhost:8742').toString(), 'http://localhost:8742');
    for (final bad in ['', '   ', 'http://music.example.com', 'ftp://music.example.com',
        'https://user:pw@music.example.com', 'https://music.example.com/?k=1', 'https://music.example.com/#x']) {
      expect(serverUri(bad), isNull, reason: bad);
    }
  });

  test('indirizzo e chiave sopravvivono a un riavvio; un file rovinato riparte da vuoto', () async {
    final tmp = await Directory.systemTemp.createTemp('server_settings_');
    addTearDown(() => tmp.delete(recursive: true));

    final first = await ServerSettings.open(dir: tmp);
    expect(first.configured, isFalse);
    await first.save(url: ' music.example.com ', key: ' abc ');

    final again = await ServerSettings.open(dir: tmp);
    expect(again.url, 'music.example.com');
    expect(again.key, 'abc');
    expect(again.configured, isTrue);

    await tmp.file('server.json').writeAsString('{rotto');
    final broken = await ServerSettings.open(dir: tmp);
    expect(broken.configured, isFalse);
  });
}
