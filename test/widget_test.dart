import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padaria_511/main.dart';

void main() {
  testWidgets('Padaria 511 app initializes', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: Padaria511App()));
    expect(find.byType(Padaria511App), findsOneWidget);
  });
}