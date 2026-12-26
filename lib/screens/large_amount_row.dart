import 'package:material_ui/material_ui.dart';

import 'amount_format.dart';

const largeAmountStyle = TextStyle(
  fontSize: 54,
  fontWeight: FontWeight.w600,
  letterSpacing: -1,
);

class LargeAmountRow extends StatelessWidget {
  const LargeAmountRow({
    super.key,
    required this.amounts,
    required this.number,
  });

  final AmountFormat amounts;
  final Widget number;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget symbol(String text, double maxWidth) => ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Text(
        text.trim(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.onSurfaceVariant,
          fontSize: 30,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 6,
          children: [
            if (amounts.prefix.isNotEmpty)
              symbol(amounts.prefix, constraints.maxWidth * .4),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: FittedBox(fit: BoxFit.scaleDown, child: number),
              ),
            ),
            if (amounts.suffix.isNotEmpty)
              symbol(amounts.suffix, constraints.maxWidth * .4),
          ],
        ),
      ),
    );
  }
}
