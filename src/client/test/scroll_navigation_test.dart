import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_dl/shell.dart';

void main() {
  testWidgets('lo scroll segue il gesto e inverte subito la transizione', (tester) async {
    double progress = 0;
    await tester.pumpWidget(MaterialApp(
      home: ScrollResponsiveNavigation(builder: (context, animation, expand) => Scaffold(
        body: ListView(children: [
          SizedBox(height: 100, child: ListView(
            key: const ValueKey('horizontal'),
            scrollDirection: Axis.horizontal,
            children: List.generate(10, (i) => SizedBox(width: 100, child: Text('Card $i'))),
          )),
          ...List.generate(40, (i) => SizedBox(height: 60, child: Text('Riga $i'))),
        ]),
        bottomNavigationBar: AnimatedBuilder(animation: animation, builder: (context, _) {
          progress = animation.value;
          return TextButton(onPressed: expand, child: Text(progress == 0 ? 'Estesa' : 'In movimento'));
        }),
      )),
    ));
    await tester.drag(find.byKey(const ValueKey('horizontal')), const Offset(-180, 0));
    await tester.pumpAndSettle();
    expect(progress, 0);

    final gesture = await tester.startGesture(tester.getCenter(find.text('Riga 3')));
    await gesture.moveBy(const Offset(0, -65));
    await tester.pump();
    final down = progress;
    expect(down, greaterThan(0));
    expect(down, lessThan(1));
    await gesture.moveBy(const Offset(0, 20));
    await tester.pump();
    expect(progress, greaterThanOrEqualTo(0));
    expect(progress, lessThan(down));
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.drag(find.text('Riga 4'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(progress, 1);
    await tester.tap(find.text('In movimento'));
    await tester.pumpAndSettle();
    expect(progress, 0);
  });

  testWidgets('con animazioni ridotte lo scroll graduale cambia comunque stato', (tester) async {
    double progress = 0;
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!,
      ),
      home: ScrollResponsiveNavigation(builder: (context, animation, expand) => Scaffold(
        body: ListView(children: List.generate(30, (i) => SizedBox(height: 60, child: Text('Riga $i')))),
        bottomNavigationBar: AnimatedBuilder(animation: animation, builder: (context, _) {
          progress = animation.value;
          return const SizedBox(height: 20);
        }),
      )),
    ));
    final gesture = await tester.startGesture(tester.getCenter(find.text('Riga 3')));
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump();
    }
    expect(progress, 1);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('senza brano la modalità compatta mostra solo il comando per riaprire', (tester) async {
    var expanded = false;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.dark),
      home: Scaffold(body: Center(child: SizedBox(width: 343, child: NavigationChrome(
        progress: 1, index: Tabs.home, onSelect: (_) {}, onExpand: () => expanded = true,
      )))),
    ));
    expect(find.byKey(const ValueKey('mini-player-transition')), findsNothing);
    expect(find.byKey(const ValueKey('environment-action')), findsNothing);
    expect(find.bySemanticsLabel('Apri navigazione'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Apri navigazione'));
    expect(expanded, isTrue);
  });

  testWidgets('barra e player cambiano posizione e larghezza gradualmente', (tester) async {
    var progress = 0.0;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.dark),
      home: Scaffold(body: Center(child: SizedBox(width: 343,
        child: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return NavigationChrome(progress: progress, index: Tabs.home,
            onSelect: (_) {}, onExpand: () {}, player: const ColoredBox(color: Colors.blue));
        }),
      ))),
    ));
    final surface = find.byKey(const ValueKey('navigation-surface'));
    final player = find.byKey(const ValueKey('mini-player-transition'));
    final wide = tester.getRect(surface);
    final top = tester.getRect(player);
    update(() => progress = .5);
    await tester.pump();
    final middle = tester.getRect(surface);
    final playerMiddle = tester.getRect(player);
    expect(middle.width, lessThan(wide.width));
    expect(middle.width, greaterThan(52));
    expect(playerMiddle.width, lessThan(top.width));
    expect(playerMiddle.top, greaterThan(top.top));
    update(() => progress = 1);
    await tester.pump();
    expect(tester.getSize(surface).width, closeTo(52, .01));
    expect(find.byKey(const ValueKey('environment-action')), findsOneWidget);
    expect(find.bySemanticsLabel('Apri navigazione'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
