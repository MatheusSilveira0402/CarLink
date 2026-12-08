import 'package:carlink_ui/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home shows the connection card at head-unit size', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const CarLinkUi());

    expect(find.text('Pronto'), findsOneWidget);
    expect(find.text('Conectar'), findsWidgets);
    expect(find.text('km/h'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
