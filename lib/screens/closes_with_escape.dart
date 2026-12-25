import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ClosesWithEscape extends StatelessWidget {
  const ClosesWithEscape({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.of(context).maybePop(),
    },
    // Without this, Flutter ignores Escape until something on the screen is
    // selected.
    child: FocusScope(autofocus: true, child: child),
  );
}
