import 'package:flutter_test/flutter_test.dart';
import 'package:afk_mobile/main.dart';
void main() {
testWidgets('AFK App Security Screen Test', (WidgetTester tester) async {
await tester.pumpWidget(const AfkApp());
expect(find.text('AFK — Wallet Sicherheit'), findsOneWidget);
});
}
