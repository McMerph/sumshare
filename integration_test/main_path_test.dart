import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sumshare/screens/form_page.dart';
import 'package:sumshare/storage/sqlite_storage.dart';

import '../test/screens/expense_actions.dart';
import '../test/screens/group_settings_actions.dart';
import '../test/screens/repayment_actions.dart';
import '../test/screens/screen_actions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // pumpAndSettle stops when nothing moves, even if the database is still busy.
  Future<void> waitUntilSaved(WidgetTester tester) async {
    final savingForm = find.byWidgetPredicate(
      (widget) => widget is FormPage && widget.isSaving,
    );
    final waiting = Stopwatch()..start();
    while (savingForm.evaluate().isNotEmpty) {
      if (waiting.elapsed > const Duration(seconds: 10)) {
        fail('The form was still saving after 10 seconds');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String name) async {
    final tab = find.widgetWithText(Tab, name);
    if (tab.evaluate().isNotEmpty) await tapOn(tester, tab);
  }

  Future<void> dragUp(
    WidgetTester tester,
    String title, {
    required double distance,
  }) async {
    final handle = find.descendant(
      of: recordTile(title),
      matching: find.byIcon(Icons.drag_indicator),
    );
    final gesture = await tester.startGesture(tester.getCenter(handle));
    for (var step = 0; step < 20; step++) {
      await gesture.moveBy(Offset(0, -distance / 20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('a group and its records are saved on this device', (
    tester,
  ) async {
    final appFolder = await getApplicationSupportDirectory();
    final folder = await appFolder.createTemp('integration_test');
    addTearDown(() => folder.delete(recursive: true));
    final databasePath = path.join(folder.path, 'sumshare.db');
    var storage = await SqliteStorage.open(databasePath);

    await openAppWith(tester, storage);
    await tap(tester, 'New group');
    await tap(tester, 'Add participant');
    for (final (field, text) in ['Trip', 'Alex', 'Sam', 'Jo'].indexed) {
      await type(tester, field, text);
    }
    await tap(tester, 'Create');
    await waitUntilSaved(tester);
    await addExpense(tester, 'Hotel', '9');
    await waitUntilSaved(tester);
    await openTab(tester, 'Records');
    await tapOn(tester, recordTile('Hotel'));
    await enter(tester, paidField('You'), '90');
    await tap(tester, 'Save');
    await waitUntilSaved(tester);
    await addExpense(tester, 'Breakfast', '10');
    await waitUntilSaved(tester);
    await addExpense(tester, 'Dinner', '20');
    await waitUntilSaved(tester);

    expectAbove(tester, 'Dinner', 'Breakfast');

    await dragUp(
      tester,
      'Breakfast',
      distance: tester.getSize(recordTile('Dinner')).height,
    );

    expectAbove(tester, 'Breakfast', 'Dinner');

    await openTab(tester, 'Balances');

    expectBalances({'You': r'+$80.00', 'Sam': r'−$40.00', 'Jo': r'−$40.00'});

    await tapOn(tester, recordButtonFor(r'Jo pays you $40.00'));
    await tap(tester, 'Save');
    await waitUntilSaved(tester);

    expectBalances({'You': r'+$40.00', 'Sam': r'−$40.00', 'Jo': r'$0.00'});

    await openTab(tester, 'Records');
    await tapOn(tester, recordTile('Dinner'));
    await tap(tester, 'Delete expense');
    await tap(tester, 'Delete');
    await waitUntilSaved(tester);
    await openGroupSettings(tester);
    await enter(tester, groupNameField(), 'Summer trip');
    await tap(tester, 'Add participant');
    await enter(tester, nameField(3), 'Kim');
    await tapOn(tester, youButton(1));
    await chooseCurrency(tester, searched: 'JPY', name: 'Japanese Yen');
    await enter(tester, rateField(), '150');
    await tap(tester, 'Save');
    await tap(tester, 'Convert');
    await waitUntilSaved(tester);
    await storage.close();
    storage = await SqliteStorage.open(databasePath);
    addTearDown(storage.close);
    await openAppWith(tester, storage);
    await tap(tester, 'Summer trip');

    expectBalances({
      'Alex': '+¥4,000',
      'You': '−¥5,000',
      'Jo': '+¥1,000',
      'Kim': '¥0',
    });

    await openTab(tester, 'Records');

    expectAbove(tester, 'Breakfast', 'Hotel');
    expect(recordTile('Jo repaid Alex'), findsOne);
    expect(recordTile('Dinner'), findsNothing);

    await openGroupSettings(tester);
    await tap(tester, 'Delete group');
    await tap(tester, 'Delete');
    await waitUntilSaved(tester);

    expect(find.text('Summer trip'), findsNothing);
    expect(await storage.loadGroups(), isEmpty);
  });
}
