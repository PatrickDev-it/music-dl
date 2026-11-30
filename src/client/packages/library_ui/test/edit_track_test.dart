import 'dart:io';

import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_ui/src/edit_track.dart';
import 'package:music_library/music_library.dart';
import 'package:scoped/scoped.dart';

void main() {
  for (final size in [const Size(375, 812), const Size(812, 375)]) {
    testWidgets('editor salva i dati su schermo $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final dir = Directory.systemTemp.createTempSync('editor_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final library = (await tester.runAsync(() async {
        final library = await Library.open(dir: dir);
        await library.add(DownloadedAudio(id: 'test', title: 'Prima', artist: 'Autore',
          duration: Duration.zero, audioFile: 'test.m4a'));
        return library;
      }))!;
      await tester.pumpWidget(Scoped<Library>(value: library, child: MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => showEditTrackSheet(context, library.byId('test')!),
          child: const Text('Apri'),
        ))),
      )));
      await tester.tap(find.text('Apri'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Titolo'), 'Nuovo titolo');
      await tester.enterText(find.widgetWithText(TextFormField, 'Artista'), 'Nuovo artista');
      await tester.enterText(find.widgetWithText(TextFormField, 'Tag'), 'rock, live');
      await tester.ensureVisible(find.text('Salva modifiche'));
      await tester.runAsync(() async {
        await tester.tap(find.text('Salva modifiche'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(library.byId('test')!.title, 'Nuovo titolo');
      final reopened = await tester.runAsync(() => Library.open(dir: dir));
      expect(reopened!.byId('test')!.tags, ['rock', 'live']);
    });
  }
}
