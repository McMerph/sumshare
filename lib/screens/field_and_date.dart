import 'package:material_ui/material_ui.dart';

import '../domain/calendar_date.dart';
import '../l10n/app_localizations.dart';
import 'shown_date.dart';

class FieldAndDate extends StatelessWidget {
  const FieldAndDate({
    super.key,
    required this.field,
    required this.date,
    required this.onDateChosen,
  });

  final Widget field;
  final CalendarDate date;
  final ValueChanged<CalendarDate> onDateChosen;

  Future<void> _chooseDate(BuildContext context) async {
    final choice = await showDatePicker(
      context: context,
      initialDate: DateTime(date.year, date.month, date.day),
      currentDate: DateTime(today.year, today.month, today.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (choice != null && context.mounted) {
      onDateChosen(CalendarDate.of(choice));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final fieldColor = Theme.of(context).colorScheme.surfaceContainerHighest;
    final styledDate = TextButtonTheme(
      data: TextButtonThemeData(
        style: TextButton.styleFrom(
          backgroundColor: fieldColor,
          minimumSize: const Size(0, 56),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: const TextStyle(fontSize: 16),
        ).merge(TextButtonTheme.of(context).style),
      ),
      child: Tooltip(
        message: texts.date,
        child: TextButton(
          onPressed: () => _chooseDate(context),
          child: Text(shownDate(date, texts)),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final fitsBeside =
            constraints.maxWidth >= MediaQuery.textScalerOf(context).scale(280);
        return Flex(
          direction: fitsBeside ? Axis.horizontal : Axis.vertical,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Flexible(
              flex: fitsBeside ? 1 : 0,
              fit: fitsBeside ? FlexFit.tight : FlexFit.loose,
              child: field,
            ),
            styledDate,
          ],
        );
      },
    );
  }
}
