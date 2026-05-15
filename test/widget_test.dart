import 'package:flutter_test/flutter_test.dart';
import 'package:workin/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: WorkinApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  });
}
