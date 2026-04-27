import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DAI 2.0 smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('DAI 2.0'))),
      ),
    );
    expect(find.text('DAI 2.0'), findsOneWidget);
  });
}
