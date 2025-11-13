import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finance_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MyApp(
        categories: const [],
      ),
    );

    expect(find.text('0'), findsNothing);
  });
}
