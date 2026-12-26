import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/group.dart';

import 'memory_storage.dart';
import 'screen_actions.dart';

void main() {
  late MemoryStorage storage;

  setUp(
    () => storage = MemoryStorage()
      ..groups = [
        Group.create(
          id: 1,
          name: 'Road trip',
          currency: (code: 'USD', decimalPlaces: 2),
        ).addParticipant('Alex').chooseYou(1).addParticipant('Sam'),
      ],
  );

  Future<void> openApp(WidgetTester tester) => openAppWith(tester, storage);

  Future<void> openSettings(WidgetTester tester) async {
    await openApp(tester);
    await tester.tap(find.byTooltip('App settings'));
    await tester.pumpAndSettle();
  }

  Finder chosen(String text) => find.descendant(
    of: find.widgetWithText(ListTile, text),
    matching: find.byIcon(Icons.check),
  );

  testWidgets('"Same as device" is chosen at first', (tester) async {
    await openSettings(tester);

    expect(chosen('Same as device'), findsOne);
    expect(chosen('English'), findsNothing);
  });

  testWidgets('a chosen language is kept after opening the app again', (
    tester,
  ) async {
    await openSettings(tester);
    await tap(tester, 'English');

    expect(chosen('English'), findsOne);
    expect(chosen('Same as device'), findsNothing);

    await openSettings(tester);

    expect(chosen('English'), findsOne);
  });

  testWidgets('the device language can be used again', (tester) async {
    storage.language = 'en';
    await openSettings(tester);
    await tap(tester, 'Same as device');

    expect(chosen('Same as device'), findsOne);
    expect(storage.language, isNull);
  });

  testWidgets('no text appears before the language is known', (tester) async {
    final loading = Completer<void>();
    storage
      ..language = 'en'
      ..loadDelay = loading.future;
    await openAppWith(tester, storage, waits: false);

    expect(find.byType(Text), findsNothing);

    loading.complete();
    await tester.pumpAndSettle();

    expect(find.text('Groups'), findsOne);
  });

  testWidgets('a language that was not saved is explained', (tester) async {
    await openSettings(tester);
    storage.isBroken = true;
    await tap(tester, 'English');

    expect(find.text('The language wasn’t saved. Try again.'), findsOne);
    expect(chosen('Same as device'), findsOne);

    storage.isBroken = false;
    await tap(tester, 'English');

    expect(chosen('English'), findsOne);
    expect(find.text('The language wasn’t saved. Try again.'), findsNothing);
  });

  testWidgets('the keyboard alone chooses a language and goes back', (
    tester,
  ) async {
    await openApp(tester);
    await tabTo(tester, find.byTooltip('App settings'));
    await press(tester, LogicalKeyboardKey.space);
    await tabTo(tester, find.widgetWithText(ListTile, 'English'));
    await press(tester, LogicalKeyboardKey.space);

    expect(chosen('English'), findsOne);

    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('Groups'), findsOne);
  });

  testWidgets(
    'settings belong to the app, and the new group button to groups',
    (tester) async {
      await openApp(tester);
      double heightOf(Finder target) => tester.getCenter(target).dy;

      expect(
        heightOf(find.byTooltip('App settings')),
        heightOf(find.text('SumShare')),
      );
      expect(
        heightOf(find.widgetWithText(FilledButton, 'New group')),
        heightOf(find.text('Groups')),
      );
    },
  );
}
