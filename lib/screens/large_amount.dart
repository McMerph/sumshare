import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'large_amount_row.dart';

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
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).amount,
    value: amounts.format(amount),
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: LargeAmountRow(
        amounts: amounts,
        number: Text(amounts.formatNumber(amount), style: largeAmountStyle),
      ),
    ),
  );
}
