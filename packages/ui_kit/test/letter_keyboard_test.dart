import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  late List<String> typed;
  late int backspaces;

  Future<void> pump(WidgetTester tester) async {
    typed = [];
    backspaces = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildUiKitTheme(seed: Colors.teal),
        home: Scaffold(
          body: LetterKeyboard(
            onLetter: typed.add,
            onBackspace: () => backspaces++,
            backspaceLabel: 'Apagar',
          ),
        ),
      ),
    );
  }

  testWidgets('shows the 26 letters in QWERTY rows', (tester) async {
    await pump(tester);
    for (final letter in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')) {
      expect(find.text(letter), findsOneWidget);
    }
    final q = tester.getTopLeft(find.text('Q'));
    final a = tester.getTopLeft(find.text('A'));
    final z = tester.getTopLeft(find.text('Z'));
    expect(q.dy, lessThan(a.dy));
    expect(a.dy, lessThan(z.dy));
  });

  testWidgets('reports letters and backspace', (tester) async {
    await pump(tester);
    await tester.tap(find.text('C'));
    await tester.tap(find.text('Z'));
    await tester.tap(find.bySemanticsLabel('Apagar'));
    expect(typed, ['C', 'Z']);
    expect(backspaces, 1);
  });

  testWidgets('keys are labeled for accessibility', (tester) async {
    await pump(tester);
    expect(find.bySemanticsLabel('M'), findsOneWidget);
    expect(find.bySemanticsLabel('Apagar'), findsOneWidget);
  });

  testWidgets('fits narrow screens', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester);
    expect(tester.takeException(), isNull);
  });

  test('dark theme uses the seed', () {
    final theme = buildUiKitTheme(
      seed: Colors.teal,
      brightness: Brightness.dark,
    );
    expect(theme.colorScheme.brightness, Brightness.dark);
  });
}
