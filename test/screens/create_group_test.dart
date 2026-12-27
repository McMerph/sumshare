import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/domain/group.dart';

import 'expense_actions.dart' show enter, tapOn;
import 'group_settings_actions.dart';
import 'memory_storage.dart';
import 'screen_actions.dart';

void main() {
  late MemoryStorage storage;

  setUp(() => storage = MemoryStorage());

  Future<void> openApp(WidgetTester tester, {String? region = 'US'}) =>
      openAppWith(tester, storage, deviceLocale: Locale('en', region));

  testWidgets('a new group is still there after opening the app again', (
    tester,
  ) async {
    await openApp(tester);

    expect(
      find.text(
        'A group is people who share costs, such as for a trip, a flat, or a '
        'dinner. Everything stays on this device.',
      ),
      findsOne,
    );

    await tap(tester, 'New group');
    await type(tester, 0, 'Road trip');
    await type(tester, 1, 'Alex');
    await type(tester, 2, 'Sam');
    await tap(tester, 'Add participant');
    await type(tester, 3, 'Jo');
    await tap(tester, 'Create');
    await openApp(tester);

    expect(find.text('You, Sam, Jo'), findsOne);

    await tap(tester, 'Road trip');

    expect(find.text('US Dollar'), findsOne);
    expect(find.text('You'), findsOne);
    expect(find.text('Alex'), findsOne);
    expect(
      tester.getTopLeft(find.text('You')).dy,
      lessThan(tester.getTopLeft(find.text('Sam')).dy),
    );

    expect(
      tester.getTopLeft(find.text('Sam')).dy,
      lessThan(tester.getTopLeft(find.text('Jo')).dy),
    );
  });

  Future<void> startGroup(WidgetTester tester, {String? region = 'US'}) async {
    await openApp(tester, region: region);
    await tap(tester, 'New group');
  }

  Future<void> typeRoadTripWithAlexAndSam(WidgetTester tester) async {
    await type(tester, 0, 'Road trip');
    await type(tester, 1, 'Alex');
    await type(tester, 2, 'Sam');
  }

  testWidgets('a new group starts with rows for two people', (tester) async {
    await startGroup(tester);

    expectYou(tester, [true, false]);
  });

  String typed(WidgetTester tester, int field) => tester
      .widget<TextField>(find.byType(TextField).at(field))
      .controller!
      .text;

  group('a mistake is explained and nothing typed is lost', () {
    testWidgets('without a group name', (tester) async {
      await startGroup(tester);
      await type(tester, 1, 'Alex');
      await tap(tester, 'Create');

      expect(find.text('Add a name for the group.'), findsOne);
      expect(typed(tester, 1), 'Alex');
      expect(storage.groups, isEmpty);

      await type(tester, 0, 'Road trip');

      expect(find.text('Add a name for the group.'), findsNothing);
    });

    testWidgets('with a repeated name', (tester) async {
      await startGroup(tester);
      await type(tester, 0, 'Road trip');
      await type(tester, 1, 'Jo');
      await type(tester, 2, ' jo');
      await tap(tester, 'Create');

      expect(find.text(nameRepeated), findsOne);
      expect(typed(tester, 0), 'Road trip');
      expect(typed(tester, 2), ' jo');
      expect(storage.groups, isEmpty);

      await type(tester, 2, 'Sam');

      expect(find.text(nameRepeated), findsNothing);
    });

    testWidgets('with rows left empty, one after the other', (tester) async {
      await startGroup(tester);
      await type(tester, 0, 'Road trip');

      for (final (position, name) in ['Alex', 'Sam'].indexed) {
        await tap(tester, 'Create');

        expect(
          find.descendant(
            of: nameField(position),
            matching: find.text('Add a name.'),
          ),
          findsOne,
        );
        expect(hasFocus(tester, nameField(position)), isTrue);
        expect(storage.groups, isEmpty);

        await enter(tester, nameField(position), name);

        expect(find.text('Add a name.'), findsNothing);
      }
    });

    testWidgets('when saving fails', (tester) async {
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);
      storage.isBroken = true;
      await tap(tester, 'Create');

      expect(find.text('The group wasn’t saved. Try again.'), findsOne);
      expect(typed(tester, 0), 'Road trip');

      storage.isBroken = false;
      await tap(tester, 'Create');

      expect(find.text('Add expense'), findsOne);
      expect(storage.groups.single.name, 'Road trip');
    });
  });

  group('the currency', () {
    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField).last, text);
      await tester.pumpAndSettle();
    }

    testWidgets('starts as the one used in the region', (tester) async {
      await startGroup(tester, region: 'JP');
      await typeRoadTripWithAlexAndSam(tester);
      await tap(tester, 'Create');

      expect(find.text('Japanese Yen'), findsOne);
      expect(find.text('¥ JPY'), findsOne);
      expect(storage.groups.single.currency, (code: 'JPY', decimalPlaces: 0));
    });

    testWidgets('starts as none if the region is not known', (tester) async {
      await startGroup(tester, region: null);

      expect(find.text('No currency'), findsOne);
    });

    testWidgets('of the region comes first in the list', (tester) async {
      await startGroup(tester, region: 'PH');
      await tap(tester, 'Philippine Peso');

      final top = tester.getTopLeft(find.text('Used in your region')).dy;
      final next = tester.getTopLeft(
        find.text('Amounts have no symbol, such as 90.00'),
      );
      final alphabetical = tester.getTopLeft(find.text('Afghan Afghani'));

      expect(top, lessThan(next.dy));
      expect(next.dy, lessThan(alphabetical.dy));
    });

    for (final text in ['phil', 'PHP', '₱', ' php ']) {
      testWidgets('is found by searching "$text"', (tester) async {
        await startGroup(tester);
        await typeRoadTripWithAlexAndSam(tester);
        await tap(tester, 'US Dollar');
        await search(tester, text);
        await tap(tester, 'Philippine Peso');
        await tap(tester, 'Create');

        expect(find.text('Philippine Peso'), findsOne);
        expect(storage.groups.single.currency.code, 'PHP');
      });
    }

    testWidgets('can be none', (tester) async {
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);
      await tap(tester, 'US Dollar');
      await tap(tester, 'No currency');
      await tap(tester, 'Create');

      expect(find.text('No currency'), findsOne);
      expect(storage.groups.single.currency, (code: null, decimalPlaces: 2));
    });

    testWidgets('can be one that is not listed', (tester) async {
      await startGroup(tester, region: 'JP');
      await typeRoadTripWithAlexAndSam(tester);
      await tap(tester, 'Japanese Yen');
      await search(tester, 'XYZ');
      await tap(tester, 'Use “XYZ”');

      expect(find.text('XYZ'), findsOne);

      await tap(tester, 'Create');

      expect(find.text('XYZ'), findsOne);
      expect(storage.groups.single.currency, (code: 'XYZ', decimalPlaces: 2));
    });

    testWidgets('that is not listed has up to 10 characters', (tester) async {
      await startGroup(tester);
      await tap(tester, 'US Dollar');
      await search(tester, 'Camp tokens for us');

      expect(find.text('Use “Camp token”'), findsOne);
    });

    testWidgets('is not offered as an unlisted one if it is listed', (
      tester,
    ) async {
      await startGroup(tester);
      await tap(tester, 'US Dollar');

      for (final text in ['eur', 'Euro', '€', 'No currency']) {
        await search(tester, text);

        expect(find.textContaining('Use “'), findsNothing, reason: text);
      }
    });

    testWidgets('stays the same when the list is closed', (tester) async {
      await startGroup(tester);
      await tap(tester, 'US Dollar');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('US Dollar'), findsOne);
      expect(find.text('Used in your region'), findsNothing);
    });
  });

  group('"you"', () {
    testWidgets('is filled in from the last group', (tester) async {
      storage.groups = [
        Group.create(
          id: 2,
          name: 'Flat',
        ).addParticipant('Robin').addParticipant('Alex').chooseYou(2),
        Group.create(id: 1, name: 'Old').addParticipant('Al').chooseYou(1),
      ];
      await startGroup(tester);

      expect(typed(tester, 1), 'Alex');
      expect(typed(tester, 2), '');
    });

    testWidgets('is filled in from an older group if the last one has none', (
      tester,
    ) async {
      storage.groups = [
        Group.create(id: 2, name: 'Flat').addParticipant('Robin'),
        Group.create(id: 1, name: 'Old').addParticipant('Alex').chooseYou(1),
      ];
      await startGroup(tester);

      expect(typed(tester, 1), 'Alex');
    });

    testWidgets('is the first participant until someone else is chosen', (
      tester,
    ) async {
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);

      expectYou(tester, [true, false]);

      await tapOn(tester, youButton(1));
      await tap(tester, 'Create');

      expect(storage.groups.single.you!.name, 'Sam');
    });

    testWidgets('can come back after being removed', (tester) async {
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);
      await tapOn(tester, find.byTooltip('Remove Alex'));

      expectYou(tester, [false]);

      await tap(tester, 'Add participant');
      await type(tester, 2, 'Alex');
      await tapOn(tester, youButton(1));
      await tap(tester, 'Create');

      expect(storage.groups.single.you!.name, 'Alex');
    });

    testWidgets('is left out by removing that person', (tester) async {
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);
      await tapOn(tester, find.byTooltip('Remove Alex'));
      await tap(tester, 'Create');

      expect(find.text('You'), findsNothing);
      expect(find.text('Sam'), findsOne);
      expect(storage.groups.single.youId, isNull);
    });
  });

  testWidgets('participants can be added and removed', (tester) async {
    await startGroup(tester);
    await type(tester, 0, 'Road trip');
    await type(tester, 1, 'Alex');
    await type(tester, 2, 'Sam');
    await tap(tester, 'Add participant');
    await type(tester, 3, 'Jo');
    await tap(tester, 'Add participant');
    await type(tester, 4, 'Kim');
    await tester.tap(find.byTooltip('Remove Sam'));
    await tester.pumpAndSettle();
    await tap(tester, 'Create');

    expect(
      storage.groups.single.participants.map((participant) => participant.name),
      ['Alex', 'Jo', 'Kim'],
    );
  });

  testWidgets('a group without people is created by removing every row', (
    tester,
  ) async {
    await startGroup(tester);
    await type(tester, 0, 'Road trip');
    await tapOn(tester, find.byTooltip('Remove').last);
    await tapOn(tester, find.byTooltip('Remove'));
    await tap(tester, 'Create');

    expect(find.text('Add participants to start sharing expenses.'), findsOne);
    expect(storage.groups.single.participants, isEmpty);
  });

  testWidgets('back from a new group leads to the list', (tester) async {
    await startGroup(tester);
    await typeRoadTripWithAlexAndSam(tester);
    await tap(tester, 'Create');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Groups'), findsOne);
    expect(find.text('Road trip'), findsOne);
  });

  group('closing the form', () {
    testWidgets('waits for a save that is still running', (tester) async {
      final saving = Completer<void>();
      storage.saveDelay = saving.future;
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);
      await tester.tap(find.text('Create'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.tap(find.text('US Dollar'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Discard this group?'), findsNothing);
      expect(find.text('Used in your region'), findsNothing);

      saving.complete();
      await tester.pumpAndSettle();

      expect(find.text('Add expense'), findsOne);
      expect(find.text('Create'), findsNothing);
    });

    testWidgets('asks before losing what was typed', (tester) async {
      await startGroup(tester);
      await type(tester, 0, 'Road trip');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.text('Discard this group?'), findsOne);

      await tap(tester, 'Keep editing');

      expect(typed(tester, 0), 'Road trip');

      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tap(tester, 'Discard');

      expect(find.text('Groups'), findsOne);
      expect(storage.groups, isEmpty);
    });

    testWidgets('asks if "you" was moved to a row without a name', (
      tester,
    ) async {
      await startGroup(tester);
      await tapOn(tester, youButton(1));
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Discard this group?'), findsOne);
    });

    testWidgets('asks if the last name was moved to another row', (
      tester,
    ) async {
      storage.groups = [
        Group.create(id: 1, name: 'Flat').addParticipant('Alex').chooseYou(1),
      ];
      await startGroup(tester);
      await enter(tester, nameField(0), '');
      await enter(tester, nameField(1), 'Alex');
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Discard this group?'), findsOne);
    });

    testWidgets('does not ask if only the last name was filled in', (
      tester,
    ) async {
      storage.groups = [
        Group.create(id: 1, name: 'Flat').addParticipant('Alex').chooseYou(1),
      ];
      await startGroup(tester);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.text('Groups'), findsOne);
    });
  });

  group('the keyboard alone', () {
    Future<void> pressEnterWith(
      WidgetTester tester,
      LogicalKeyboardKey modifier,
    ) async {
      await tester.sendKeyDownEvent(modifier);
      await press(tester, LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(modifier);
    }

    for (final modifier in [
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.metaLeft,
    ]) {
      testWidgets('creates a group with ${modifier.keyLabel} and Enter', (
        tester,
      ) async {
        await openApp(tester);
        await tabTo(tester, find.widgetWithText(FilledButton, 'New group'));
        await press(tester, LogicalKeyboardKey.space);
        tester.testTextInput.enterText('Road trip');
        await tabTo(tester, nameField(0));
        tester.testTextInput.enterText('Alex');
        await tabTo(tester, nameField(1));
        tester.testTextInput.enterText('Sam');
        await pressEnterWith(tester, modifier);

        expect(
          storage.groups.single.participants.map(
            (participant) => participant.name,
          ),
          ['Alex', 'Sam'],
        );
      });
    }

    testWidgets('creates a group when no field has the focus', (tester) async {
      await startGroup(tester);
      await typeRoadTripWithAlexAndSam(tester);
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump();
      await pressEnterWith(tester, LogicalKeyboardKey.controlLeft);

      expect(storage.groups.single.name, 'Road trip');
    });

    testWidgets('chooses a currency with Tab and Space', (tester) async {
      await startGroup(tester);
      await tabTo(tester, find.widgetWithText(InkWell, 'US Dollar'));
      await press(tester, LogicalKeyboardKey.space);
      await tabTo(tester, find.widgetWithText(ListTile, 'No currency'));
      await press(tester, LogicalKeyboardKey.space);

      expect(find.text('No currency'), findsOne);
      expect(find.text('Used in your region'), findsNothing);
    });

    testWidgets('underlines the currency when it has the focus', (
      tester,
    ) async {
      await startGroup(tester);
      final field = find.widgetWithText(InputDecorator, 'US Dollar');
      final focusColor = Theme.of(tester.element(field)).colorScheme.secondary;
      final isUnderlined = paints
        ..something(
          (_, arguments) => arguments.whereType<Paint>().any(
            (paint) => paint.color.toARGB32() == focusColor.toARGB32(),
          ),
        );

      expect(field, isNot(isUnderlined));

      await tabTo(tester, find.widgetWithText(InkWell, 'US Dollar'));

      expect(field, isUnderlined);
    });

    testWidgets('closes the form with Escape', (tester) async {
      await startGroup(tester);
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Groups'), findsOne);
    });

    testWidgets('asks about typed text after Escape', (tester) async {
      await startGroup(tester);
      await type(tester, 0, 'Road trip');
      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Discard this group?'), findsOne);

      await press(tester, LogicalKeyboardKey.escape);

      expect(find.text('Discard this group?'), findsNothing);
      expect(typed(tester, 0), 'Road trip');
    });
  });

  testWidgets('changing the window width keeps everything typed', (
    tester,
  ) async {
    await resize(tester, wideWindow);
    await startGroup(tester);
    await typeRoadTripWithAlexAndSam(tester);
    await tap(tester, 'US Dollar');
    await tester.enterText(find.byType(TextField).last, 'phil');
    await resize(tester, const Size(400, 700));

    expect(find.text('phil'), findsOne);

    await tap(tester, 'Philippine Peso');
    await resize(tester, wideWindow);

    expect(typed(tester, 0), 'Road trip');
    expect(find.text('Philippine Peso'), findsOne);

    await tap(tester, 'Create');

    expect(find.text('Add expense'), findsOne);

    await resize(tester, const Size(400, 700));

    expect(find.text('Philippine Peso'), findsOne);
  });

  testWidgets('a wide window shows records beside the participants', (
    tester,
  ) async {
    storage.groups = [
      Group.create(id: 1, name: 'Road trip').addParticipant('Alex'),
    ];
    await resize(tester, const Size(600, 700));
    await openApp(tester);
    await tap(tester, 'Road trip');

    expect(
      tester.getTopRight(find.text('No expenses yet.')).dx,
      lessThan(tester.getTopLeft(find.text('Alex')).dx),
    );

    await resize(tester, const Size(599, 700));

    expect(find.text('Alex'), findsOne);
    expect(find.text('No expenses yet.'), findsNothing);
  });

  testWidgets('groups from a newer version ask for an update', (tester) async {
    storage.isFromNewerVersion = true;
    await openApp(tester);

    expect(
      find.text(
        'Your groups were saved by a newer version of SumShare. Update the '
        'app to open them.',
      ),
      findsOne,
    );
    expect(find.text('Try again'), findsNothing);
    expect(find.text('New group'), findsNothing);
  });

  testWidgets('groups that cannot be opened can be tried again', (
    tester,
  ) async {
    storage
      ..groups = [Group.create(id: 1, name: 'Road trip')]
      ..isBroken = true;
    await openApp(tester);

    expect(find.text('Your groups couldn’t be opened.'), findsOne);
    expect(find.text('New group'), findsNothing);

    storage.isBroken = false;
    await tap(tester, 'Try again');

    expect(find.text('Road trip'), findsOne);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the device decides between light and dark, $brightness', (
      tester,
    ) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await openAppWith(tester, storage);

      expect(
        Theme.of(tester.element(find.text('Groups'))).brightness,
        brightness,
      );
    });
  }
}
