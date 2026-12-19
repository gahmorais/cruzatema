import 'package:cruzatema/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the localized title on the home screen', (tester) async {
    await tester.pumpWidget(const CruzaTemaApp());
    await tester.pumpAndSettle();

    expect(find.text('CruzaTema'), findsOneWidget);
    expect(find.text('Palavras cruzadas temáticas'), findsOneWidget);
  });
}
