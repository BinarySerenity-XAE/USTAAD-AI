import 'package:flutter_test/flutter_test.dart';
import 'package:ustaad_ai/main.dart';

void main() {
  testWidgets('UstaadAI renders Customer and Skilled Person auth screen',
      (WidgetTester tester) async {
    await tester.pumpWidget(const UstaadAiApp());
    expect(find.text('UstaadAI'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Skilled Person'), findsOneWidget);
  });
}
