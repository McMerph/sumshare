import 'package:material_ui/material_ui.dart';

import 'amount_text.dart';

class AmountTile extends StatelessWidget {
  const AmountTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    required this.amount,
    this.padding = 8,
    this.onTap,
  });

  final Widget? leading;
  final Widget title;
  final Widget? subtitle;
  final String? amount;
  final double padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: EdgeInsets.symmetric(horizontal: padding),
      leading: leading,
      title: title,
      subtitle: subtitle,
      trailing: amount == null
          ? null
          : AmountText(amount!, maxWidth: constraints.maxWidth * .45),
      onTap: onTap,
    ),
  );
}
