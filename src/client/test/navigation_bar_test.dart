import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_dl/shell.dart';

void main() {
  for (final width in [343.0, 448.0]) {
    testWidgets('margini uniformi della selezione alle estremità, larghezza $width', (tester) async {
      var selected = Tabs.home;
      late StateSetter update;
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(body: Center(child: SizedBox(width: width,
          child: StatefulBuilder(builder: (context, setState) {
            update = setState;
            return NavigationChrome(
              progress: 0, index: selected, onSelect: (_) {}, onExpand: () {},
              player: const ColoredBox(color: Colors.blue),
            );
          }),
        ))),
      ));
      final bar = tester.getRect(find.byKey(const ValueKey('navigation-surface')));
      final player = tester.getRect(find.byKey(const ValueKey('mini-player-transition')));
      final active = tester.getRect(find.byKey(const ValueKey('navigation-indicator')));
      expect(bar.height, player.height);
      expect(active.top - bar.top, closeTo(7, .01));
      expect(bar.bottom - active.bottom, closeTo(7, .01));
      expect(active.left - bar.left, closeTo(7, .01));
      update(() => selected = Tabs.playlists);
      await tester.pumpAndSettle();
      final last = tester.getRect(find.byKey(const ValueKey('navigation-indicator')));
      expect(bar.right - last.right, closeTo(7, .01));
    });
  }

  testWidgets('il disco segue le sezioni e raggiunge il pulsante centrale', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = Tabs.home;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(body: Align(
        alignment: Alignment.bottomCenter,
        child: StatefulBuilder(builder: (context, setState) => AppNavigationBar(
          index: selected,
          onSelect: (value) => setState(() => selected = value),
        )),
      )),
    ));
    final indicator = find.byKey(const ValueKey('navigation-indicator'));
    final home = tester.getCenter(indicator);
    final indicatorSize = tester.getSize(indicator);
    expect(indicatorSize.width, greaterThan(indicatorSize.height));
    final centers = [
      tester.getCenter(find.text('Home')).dx,
      tester.getCenter(find.text('Cerca')).dx,
      tester.getCenter(find.bySemanticsLabel('Aggiungi musica')).dx,
      tester.getCenter(find.text('Libreria')).dx,
      tester.getCenter(find.text('Playlist')).dx,
    ];
    final step = centers[1] - centers[0];
    for (var i = 1; i < centers.length; i++) {
      expect(centers[i] - centers[i - 1], closeTo(step, 0.01));
    }
    expect(centers.first, closeTo(375 - centers.last, 0.01));
    await tester.tap(find.text('Playlist'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    final midway = tester.getCenter(indicator);
    expect(midway.dx, greaterThan(home.dx));
    expect(midway.dx, lessThan(tester.getCenter(find.text('Playlist')).dx));
    await tester.tap(find.bySemanticsLabel('Aggiungi musica'));
    await tester.pump();
    expect(tester.getCenter(indicator).dx, closeTo(midway.dx, 0.01));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, closeTo(375 / 2, 0.1));
    expect(tester.getTopLeft(indicator).dy, closeTo(812 - 70, 0.1));
    await tester.tap(find.text('Cerca'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getCenter(indicator).dx, lessThan(375 / 2));
    await tester.pumpAndSettle();
    expect(tester.getCenter(indicator).dx, closeTo(tester.getCenter(find.text('Cerca')).dx, 0.1));
  });
}
