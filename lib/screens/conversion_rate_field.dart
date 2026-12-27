import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

class ConversionRateField extends StatelessWidget {
  const ConversionRateField({
    super.key,
    required this.controller,
    required this.focus,
    required this.unitNames,
    required this.problem,
    required this.onChanged,
    required this.onSwap,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final ({String left, String right}) unitNames;
  final String? problem;
  final VoidCallback onChanged;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxNameWidth = constraints.maxWidth * .32;
              return TextField(
                controller: controller,
                focusNode: focus,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => onChanged(),
                decoration: InputDecoration(
                  labelText: texts.conversionRate,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  errorText: problem,
                  prefix: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: _UnitName(
                      '1 ${unitNames.left} =',
                      maxWidth: maxNameWidth,
                    ),
                  ),
                  suffix: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: _UnitName(unitNames.right, maxWidth: maxNameWidth),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: IconButton(
            onPressed: onSwap,
            tooltip: texts.swapCurrencies,
            icon: const Icon(Icons.swap_horiz),
          ),
        ),
      ],
    );
  }
}

class _UnitName extends StatelessWidget {
  const _UnitName(this.name, {required this.maxWidth});

  final String name;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
  );
}
