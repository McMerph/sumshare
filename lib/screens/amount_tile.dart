import 'package:material_ui/material_ui.dart';

import 'amount_text.dart';

class AmountTile extends StatelessWidget {
  const AmountTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    required this.amount,
    this.handle,
    this.padding = 8,
    this.isSelected = false,
    this.onTap,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final String? amount;
  final Widget? handle;
  final double padding;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) => ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isSelected
              ? BorderSide(color: colors.secondary, width: 1.5)
              : BorderSide.none,
        ),
        selected: isSelected,
        selectedColor: colors.onSurface,
        selectedTileColor: colors.surface,
        contentPadding: EdgeInsets.only(
          left: padding,
          right: handle == null ? padding : 0,
        ),
        leading: leading,
        title: title,
        subtitle: subtitle,
        trailing: amount == null
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AmountText(amount!, maxWidth: constraints.maxWidth * .4),
                  ?handle,
                ],
              ),
        onTap: onTap,
      ),
    );
  }
}
