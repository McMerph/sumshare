import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_format.dart';

class LargeAmount extends StatelessWidget {
  const LargeAmount({
    super.key,
    required this.amounts,
    required this.amount,
    required this.onTap,
  });

  final AmountFormat amounts;
  final int amount;
  final VoidCallback onTap;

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
      child: Semantics(
        label: AppLocalizations.of(context).amount,
        value: amounts.format(amount),
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        amounts.formatNumber(amount),
                        style: const TextStyle(
                          fontSize: 54,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                  ),
                ),
                if (amounts.suffix.isNotEmpty)
                  symbol(amounts.suffix, constraints.maxWidth * .4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
