import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final bottomInset in [0.0, 34.0]) {
    testWidgets('margini e area sicura con inset inferiore $bottomInset', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const bar = Key('bar');
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(375, 812), padding: EdgeInsets.only(bottom: bottomInset)),
          child: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: FloatingBars(child: SizedBox(key: bar, width: double.infinity, height: 68)),
            ),
          ),
        ),
      ));
      final rect = tester.getRect(find.byKey(bar));
      expect(rect.left, 16);
      expect(375 - rect.right, 16);
      expect(812 - rect.bottom, bottomInset > 16 ? bottomInset : 16);
    });
  }
}
