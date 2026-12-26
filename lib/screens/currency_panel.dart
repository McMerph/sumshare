import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../currencies/currency.dart';
import '../currencies/currency_data.dart';
import '../domain/group_currency.dart';
import '../l10n/app_localizations.dart';
import 'choice_tile.dart';
import 'theme.dart';

Future<GroupCurrency?> showCurrencyPanel(
  BuildContext context, {
  required String? chosenCode,
  required Currency? regionCurrency,
}) => showDialog<GroupCurrency>(
  context: context,
  useSafeArea: false,
  builder: (context) =>
      _CurrencyPanel(chosenCode: chosenCode, regionCurrency: regionCurrency),
);

class _CurrencyPanel extends StatefulWidget {
  const _CurrencyPanel({
    required this.chosenCode,
    required this.regionCurrency,
  });

  final String? chosenCode;
  final Currency? regionCurrency;

  @override
  State<_CurrencyPanel> createState() => _CurrencyPanelState();
}

class _CurrencyPanelState extends State<_CurrencyPanel> {
  static const _longestTypedCurrency = 10;

  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _choose(GroupCurrency currency) => Navigator.of(context).pop(currency);

  List<Widget> _results(AppLocalizations texts) {
    final language = texts.localeName;
    final searched = _search.text.trim().toLowerCase();
    bool matches(Iterable<String> details) =>
        details.any((detail) => detail.toLowerCase().contains(searched));
    bool isExactly(Iterable<String> details) =>
        details.any((detail) => detail.toLowerCase() == searched);
    List<String> detailsOf(Currency currency) => [
      currency.code,
      currency.symbol,
      currency.nameIn(language),
    ];

    final region = widget.regionCurrency;
    final found =
        currencies.where((currency) => matches(detailsOf(currency))).toList()
          ..sort(
            (first, second) => first
                .nameIn(language)
                .toLowerCase()
                .compareTo(second.nameIn(language).toLowerCase()),
          );
    final isListed =
        isExactly([texts.noCurrency]) ||
        currencies.any((currency) => isExactly(detailsOf(currency)));
    final typed = _search.text
        .trim()
        .characters
        .take(_longestTypedCurrency)
        .toString()
        .trim();

    Widget tileOf(Currency currency) => ChoiceTile(
      name: currency.nameIn(language),
      detail: currency == region ? texts.usedInYourRegion : null,
      symbol: currency.symbolAndCode,
      isChosen: currency.code == widget.chosenCode,
      onTap: () => _choose(currency.forGroup),
    );

    return [
      if (region != null && found.contains(region)) tileOf(region),
      if (matches([texts.noCurrency]))
        ChoiceTile(
          name: texts.noCurrency,
          detail: texts.noCurrencyExample,
          isChosen: widget.chosenCode == null,
          onTap: () => _choose(noCurrency),
        ),
      for (final currency in found)
        if (currency != region) tileOf(currency),
      if (typed.isNotEmpty && !isListed)
        ChoiceTile(
          name: texts.useTypedCurrency(typed),
          detail: texts.forUnlistedCurrency,
          isChosen: false,
          onTap: () => _choose(unlistedCurrency(typed)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final isWide = media.size.width >= wideWindowWidth;
    final height = media.size.height - media.viewInsets.bottom;
    final results = _results(texts);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Align(
        alignment: isWide ? Alignment.center : Alignment.bottomCenter,
        child: SizedBox(
          width: isWide ? 400 : media.size.width,
          height: min(height * .88, isWide ? 640 : double.infinity),
          child: Material(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            clipBehavior: Clip.antiAlias,
            borderRadius: isWide
                ? BorderRadius.circular(18)
                : const BorderRadius.vertical(top: Radius.circular(24)),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(texts.currency, style: titleTextStyle),
                        ),
                        const CloseButton(),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _search,
                      autofocus: true,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: texts.searchCurrencies,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                      itemCount: results.length,
                      itemBuilder: (context, index) => results[index],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
