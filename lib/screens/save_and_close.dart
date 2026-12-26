import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import 'saved_data.dart';
import 'show_message.dart';

Future<bool> saveAndClose(
  BuildContext context, {
  required SavedData savedData,
  required Group group,
  required String message,
}) async {
  try {
    await savedData.saveGroup(group);
  } on Exception {
    return false;
  }
  if (context.mounted) {
    showMessage(ScaffoldMessenger.of(context), message);
    Navigator.of(context).pop();
  }
  return true;
}
