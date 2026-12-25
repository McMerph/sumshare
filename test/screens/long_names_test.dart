import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'memory_storage.dart';
import 'screen_actions.dart';

const windowSizes = {
  'a small phone': Size(320, 568),
  'a phone': Size(402, 874),
  'a phone on its side': Size(874, 402),
  'an unfolded phone': Size(673, 841),
  'a tablet': Size(1024, 1366),
  'a desktop window': Size(1920, 1080),
};

final longNames = {
  'many words': 'Alexandra Constantinople-Montgomery and all her friends ' * 3,
  'one long word': 'W' * 120,
  'emoji': '👨‍👩‍👧‍👦' * 60,
};

void main() {
  for (final MapEntry(key: window, value: size) in windowSizes.entries) {
    for (final MapEntry(key: kind, value: name) in longNames.entries) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('$kind in a name fits $window with text size $textScale', (
          tester,
        ) async {
          final longName = name.trim();
          final storage = MemoryStorage();
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await resize(tester, size);
          await openAppWith(tester, storage);
          await tester.tap(find.byTooltip('App settings'));
          await tester.pumpAndSettle();

          expect(find.text('Same as device').hitTestable(), findsOne);
          expect(find.byType(BackButton).hitTestable(), findsOne);

          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
          await tap(tester, 'New group');
          await tap(tester, 'US Dollar');
          await tester.enterText(find.byType(TextField).last, longName);
          await tester.pumpAndSettle();

          expect(find.textContaining('Use “').hitTestable(), findsOne);

          await tester.tap(find.textContaining('Use “'));
          await tester.pumpAndSettle();
          await type(tester, 0, longName);
          await type(tester, 1, longName);
          await type(tester, 2, longName);
          await tap(tester, 'Create');

          expect(
            find.text('Someone else has this name. Change one of them.'),
            findsOne,
          );

          await type(tester, 2, '$longName 2');
          await tap(tester, 'Create');

          expect(find.byType(BackButton).hitTestable(), findsOne);

          await tester.scrollUntilVisible(find.text('$longName 2'), 100);

          expect(find.text('$longName 2'), findsOne);

          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();

          expect(find.text(longName).hitTestable(), findsOne);
          expect(find.text('New group').hitTestable(), findsOne);
          expect(find.byTooltip('App settings').hitTestable(), findsOne);
        });
      }
    }
  }
}
