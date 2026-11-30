import 'dart:ui' as ui;

import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('il vetro conserva interazioni e clip anche senza shader', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: Colors.blue)),
              Center(
                child: SizedBox(
                  width: 200,
                  height: 60,
                  child: FloatingPill(
                    child: TextButton(
                      onPressed: () => taps++,
                      child: const Text('Apri'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ClipRRect), findsWidgets);
    if (!ui.ImageFilter.isShaderFilterSupported) {
      expect(find.byType(BackdropFilter), findsOneWidget);
    }
    await tester.tap(find.text('Apri'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la tinta scura resta visibile sul contenuto chiaro', (
    tester,
  ) async {
    final boundaryKey = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: const SizedBox(
                width: 200,
                height: 60,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: Colors.white)),
                    Positioned.fill(
                      child: FloatingPill(child: SizedBox.expand()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!.buffer.asUint8List();
      final red = bytes[(30 * image.width + 30) * 4];
      expect(red, lessThan(200));
      expect(red, greaterThan(20));
      image.dispose();
    });
  });

  testWidgets('lo shader di rifrazione è incluso negli asset del pacchetto', (
    tester,
  ) async {
    final program = await ui.FragmentProgram.fromAsset(
      'packages/design/shaders/glass.frag',
    );
    final shader = program.fragmentShader();
    shader.dispose();
  });
}
