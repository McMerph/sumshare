import 'package:material_ui/material_ui.dart';

class TitleAndDate extends StatelessWidget {
  const TitleAndDate({super.key, required this.title, required this.date});

  final Widget title;
  final Widget date;

  @override
  Widget build(BuildContext context) {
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
      child: date,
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
              child: title,
            ),
            styledDate,
          ],
        );
      },
    );
  }
}
