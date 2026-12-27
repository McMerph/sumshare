import 'package:material_ui/material_ui.dart';

import '../currencies/find_currency.dart';
import '../domain/group_currency.dart';
import '../l10n/app_localizations.dart';

class CurrencyField extends StatefulWidget {
  const CurrencyField({
    super.key,
    required this.currency,
    this.lockedReason,
    required this.onTap,
  });

  final GroupCurrency currency;
  final String? lockedReason;
  final VoidCallback onTap;

  @override
  State<CurrencyField> createState() => _CurrencyFieldState();
}

class _CurrencyFieldState extends State<CurrencyField> {
  var _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final code = widget.currency.code;
    final texts = AppLocalizations.of(context);
    final listed = currencyWithCode(code);
    final typed = listed == null ? code : null;
    final isLocked = widget.lockedReason != null;
    final textColor = isLocked
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : null;
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: !isLocked,
        child: InkWell(
          onTap: isLocked ? null : widget.onTap,
          onFocusChange: (isFocused) => setState(() => _isFocused = isFocused),
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            isFocused: _isFocused,
            decoration: InputDecoration(
              labelText: texts.currency,
              helperText: widget.lockedReason,
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: textColor),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        listed?.nameIn(texts.localeName) ??
                            (typed == null
                                ? texts.noCurrency
                                : texts.typedCurrency),
                      ),
                    ),
                    if (listed?.symbolAndCode ?? typed case final symbol?)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth * .4,
                        ),
                        child: Text(
                          symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (!isLocked) const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
