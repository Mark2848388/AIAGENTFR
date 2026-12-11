import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ai_agent_city/widgets/city_view.dart';

void main() {
  testWidgets('CityView renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CityView())),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Город работает'), findsOneWidget);
    expect(find.byIcon(Icons.circle), findsOneWidget);
  });
}
