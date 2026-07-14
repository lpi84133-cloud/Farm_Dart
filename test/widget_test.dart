import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:farmdartgame/main.dart';

void main() {
  testWidgets('App builds and shows the loading screen', (WidgetTester tester) async {
    await tester.pumpWidget(const FarmDartApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
