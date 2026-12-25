import 'package:material_ui/material_ui.dart';

void showMessage(ScaffoldMessengerState messenger, String message) =>
    messenger.showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
    );
