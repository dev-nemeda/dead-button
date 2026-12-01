import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void expectSuccessControls(WidgetTester tester, {required bool hasNext}) {
  for (final tool in ['pause', 'rewind', 'reset']) {
    expect(find.byKey(ValueKey('tool-$tool')), findsNothing);
  }
  final primary = find.byKey(const ValueKey('primary-game-action'));
  final levels = find.byKey(const ValueKey('success-levels-action'));
  expect(primary, findsOneWidget);
  expect(levels, findsOneWidget);
  expect(find.byKey(const ValueKey('replay-game-action')), findsOneWidget);
  expect(find.widgetWithText(TextButton, 'ERNEUT SPIELEN'), findsOneWidget);
  expect(
    find.widgetWithIcon(IconButton, Icons.restart_alt_rounded),
    findsNothing,
  );
  expect(
    find.descendant(
      of: primary,
      matching: find.text(hasNext ? 'WEITER' : 'LEVELS'),
    ),
    findsOneWidget,
  );
  if (hasNext) {
    expect(
      tester.getRect(primary).left,
      greaterThan(tester.getRect(levels).left),
    );
  } else {
    expect(find.text('WEITER'), findsNothing);
  }
}
