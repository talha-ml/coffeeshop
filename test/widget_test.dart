import 'package:flutter_test/flutter_test.dart';
import 'package:coffeeshop/main.dart';

void main() {
  testWidgets('Smoke test for CoffeeShopApp launch', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CoffeeShopApp());

    // Verify that the app is constructed successfully.
    expect(find.byType(CoffeeShopApp), findsOneWidget);
  });
}
