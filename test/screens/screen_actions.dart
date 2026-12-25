import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sumshare/screens/sum_share_app.dart';
import 'package:sumshare/storage/storage.dart';

const phone = Size(400, 800);
const wideWindow = Size(1000, 700);

Future<void> openAppWith(
  WidgetTester tester,
  Storage storage, {
  Locale deviceLocale = const Locale('en', 'US'),
  bool waits = true,
}) async {
  tester.platformDispatcher
    ..localeTestValue = deviceLocale
    ..localesTestValue = [deviceLocale];
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    SumShareApp(key: UniqueKey(), openStorage: () async => storage),
  );
  waits ? await tester.pumpAndSettle() : await tester.pump();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, int field, String text) async {
  await tester.enterText(find.byType(TextField).at(field), text);
  await tester.pump();
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

Future<void> tabTo(WidgetTester tester, Finder target) async {
  for (var presses = 0; !hasFocus(tester, target); presses++) {
    if (presses == 20) fail('Tab never reached $target');
    await press(tester, LogicalKeyboardKey.tab);
  }
}

bool hasFocus(WidgetTester tester, Finder target) {
  final wanted = tester.element(target);
  final focused = FocusManager.instance.primaryFocus!.context!;
  var isInside = focused == wanted;
  focused.visitAncestorElements((ancestor) {
    isInside = isInside || ancestor == wanted;
    return !isInside;
  });
  return isInside;
}

Future<void> resize(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpAndSettle();
}
