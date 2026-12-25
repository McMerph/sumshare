import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sumshare/screens/expense_tile.dart';
import 'package:sumshare/storage/sqlite_storage.dart';

import '../test/screens/expense_actions.dart';
import '../test/screens/screen_actions.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Finder expenseTile(String title) => find.widgetWithText(ExpenseTile, title);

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
      of: expenseTile(title),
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

  testWidgets('a group and its expenses are saved on this device', (
    tester,
  ) async {
    final appFolder = await getApplicationSupportDirectory();
    final folder = await appFolder.createTemp('integration_test');
    addTearDown(() => folder.delete(recursive: true));
    final databasePath = path.join(folder.path, 'sumshare.db');
    var storage = await SqliteStorage.open(databasePath);

    await openAppWith(tester, storage);
    await tap(tester, 'New group');
    for (final (field, text) in ['Trip', 'Alex', 'Sam', 'Jo'].indexed) {
      await type(tester, field, text);
    }
    await tap(tester, 'Create');
    await addExpense(tester, 'Hotel', '9');
    await openTab(tester, 'Records');
    await tapOn(tester, expenseTile('Hotel'));
    await enter(tester, paidField('You'), '90');
    await tap(tester, 'Save');
    await addExpense(tester, 'Breakfast', '10');
    await addExpense(tester, 'Dinner', '20');

    expectAbove(tester, 'Dinner', 'Breakfast');

    await dragUp(
      tester,
      'Breakfast',
      distance: tester.getSize(expenseTile('Dinner')).height,
    );

    expectAbove(tester, 'Breakfast', 'Dinner');

    await openTab(tester, 'Balances');

    expectBalances({'You': r'+$80.00', 'Sam': r'−$40.00', 'Jo': r'−$40.00'});

    await openTab(tester, 'Records');
    await tapOn(tester, expenseTile('Dinner'));
    await tap(tester, 'Delete expense');
    await tap(tester, 'Delete');
    await storage.close();
    storage = await SqliteStorage.open(databasePath);
    addTearDown(storage.close);
    await openAppWith(tester, storage);
    await tap(tester, 'Trip');

    expectBalances({'You': r'+$66.66', 'Sam': r'−$33.33', 'Jo': r'−$33.33'});

    await openTab(tester, 'Records');

    expectAbove(tester, 'Breakfast', 'Hotel');
    expect(expenseTile('Dinner'), findsNothing);
  });
}
