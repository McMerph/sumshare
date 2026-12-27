import 'package:material_ui/material_ui.dart';

import 'theme.dart';

// An AppBar would cut off long titles and buttons, for example when the device
// uses large text. This moves the buttons below the title instead.
class PageBar extends StatelessWidget {
  const PageBar({
    super.key,
    required this.title,
    this.titleStyle = titleTextStyle,
    this.leading,
    this.actions = const [],
    this.trailing,
  });

  final String title;
  final TextStyle titleStyle;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      leading == null ? 16 : 4,
      8,
      trailing == null ? 16 : 4,
      8,
    ),
    child: Row(
      children: [
        ?leading,
        if (leading != null) const SizedBox(width: 4),
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),
              ),
              if (actions.isNotEmpty)
                Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actions,
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
