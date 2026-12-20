import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sap_moni/app.dart';

void main() {
  testWidgets('Welcome screen shows Sap Moni role choices', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: SapMoniApp()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Sap Moni'), findsWidgets);
    expect(find.text('I am a Publisher'), findsOneWidget);
    expect(find.text('I am an Advertiser'), findsOneWidget);
    expect(find.text('Turn your WhatsApp\nStatus into income.'), findsOneWidget);
  });

  testWidgets('Demo publisher goes to wallet home', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: SapMoniApp()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(find.text('Demo Publisher'), 300);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Demo Publisher'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Demo Publisher'));
    await tester.pump(const Duration(milliseconds: 500));

    // Balance card + missions should be visible after sign-in.
    expect(find.textContaining('Le 48.60'), findsWidgets);
  });
}
