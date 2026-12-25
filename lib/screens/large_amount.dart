import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'amount_field.dart';
import 'amount_format.dart';

class LargeAmount extends StatelessWidget {
  const LargeAmount({
    super.key,
    required this.amounts,
    required this.field,
    required this.total,
    required this.onChanged,
    required this.onSubmitted,
  });

  final AmountFormat amounts;

  final AmountField? field;

  final int total;
  final VoidCallback onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const style = TextStyle(
      fontSize: 54,
      fontWeight: FontWeight.w600,
      letterSpacing: -1,
    );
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
              child: switch (field) {
                final field? => IntrinsicWidth(
                  child: Semantics(
                    label: AppLocalizations.of(context).amount,
                    child: TextField(
                      controller: field.controller,
                      focusNode: field.focus,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => onChanged(),
                      onEditingComplete: onSubmitted,
                      style: style,
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: style.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                null => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(amounts.formatForField(total), style: style),
                  ),
                ),
              },
            ),
            if (amounts.suffix.isNotEmpty)
              symbol(amounts.suffix, constraints.maxWidth * .4),
          ],
        ),
      ),
    );
  }
}
