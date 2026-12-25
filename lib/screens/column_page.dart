import 'package:material_ui/material_ui.dart';

import 'page_bar.dart';
import 'theme.dart';

class ColumnPage extends StatelessWidget {
  const ColumnPage({
    super.key,
    required this.title,
    this.leading,
    this.actions = const [],
    required this.child,
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: contentWidth),
      child: Column(
        children: [
          PageBar(title: title, leading: leading, actions: actions),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
