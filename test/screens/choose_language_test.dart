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

  testWidgets('the device language is used at first', (tester) async {
    await openAppWith(tester, storage, deviceLocale: const Locale('ru', 'RU'));
    await tester.tap(find.byTooltip('Настройки приложения'));
    await tester.pumpAndSettle();

    expect(find.text('Язык'), findsOne);
    expect(chosen('Как на устройстве'), findsOne);
    expect(chosen('Русский'), findsNothing);
  });

  testWidgets('a chosen language changes every screen at once', (tester) async {
    await openSettings(tester);
    await tap(tester, 'Русский');

    expect(find.text('Настройки приложения'), findsOne);
    expect(chosen('Русский'), findsOne);
    expect(chosen('Как на устройстве'), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Группы'), findsOne);

    await tap(tester, 'Road trip');

    expect(find.text('Доллар США'), findsOne);
    expect(find.text('Вы'), findsOne);
    expect(find.text('Alex'), findsOne);
  });

  testWidgets('a chosen language is kept after opening the app again', (
    tester,
  ) async {
    await openSettings(tester);
    await tap(tester, 'Русский');
    await openApp(tester);

    expect(find.text('Группы'), findsOne);
  });

  testWidgets('the device language can be used again', (tester) async {
    storage.language = 'ru';
    await openApp(tester);
    await tester.tap(find.byTooltip('Настройки приложения'));
    await tester.pumpAndSettle();
    await tap(tester, 'Как на устройстве');

    expect(find.text('App settings'), findsOne);
    expect(chosen('Same as device'), findsOne);
    expect(storage.language, isNull);
  });

  testWidgets('no text appears before the language is known', (tester) async {
    final loading = Completer<void>();
    storage
      ..language = 'ru'
      ..loadDelay = loading.future;
    await openAppWith(tester, storage, waits: false);

    expect(find.byType(Text), findsNothing);

    loading.complete();
    await tester.pumpAndSettle();

    expect(find.text('Группы'), findsOne);
  });

  testWidgets('a language that was not saved is explained', (tester) async {
    await openSettings(tester);
    storage.isBroken = true;
    await tap(tester, 'Русский');

    expect(find.text('The language wasn’t saved. Try again.'), findsOne);
    expect(chosen('Same as device'), findsOne);

    storage.isBroken = false;
    await tap(tester, 'Русский');

    expect(find.text('Настройки приложения'), findsOne);
    expect(find.text('Язык не сохранён. Попробуйте ещё раз.'), findsNothing);
  });

  testWidgets('the keyboard alone chooses a language and goes back', (
    tester,
  ) async {
    await openApp(tester);
    await tabTo(tester, find.byTooltip('App settings'));
    await press(tester, LogicalKeyboardKey.space);
    await tabTo(tester, find.widgetWithText(ListTile, 'Русский'));
    await press(tester, LogicalKeyboardKey.space);

    expect(find.text('Настройки приложения'), findsOne);

    await press(tester, LogicalKeyboardKey.escape);

    expect(find.text('Группы'), findsOne);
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
