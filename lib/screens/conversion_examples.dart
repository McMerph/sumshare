import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_record.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'amount_text.dart';
import 'record_title.dart';

class ConversionExamples extends StatelessWidget {
  const ConversionExamples({
    super.key,
    required this.before,
    required this.after,
    required this.keepsNumbers,
  });

  static const _count = 3;

  final Group before;
  final Group after;
  final bool keepsNumbers;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final amountsBefore = AmountFormat(before.currency);
    final amountsAfter = AmountFormat(after.currency);
    final recordsAfter = after.recordsNewestFirst.take(_count).toList();

    Widget example(GroupRecord record, GroupRecord converted) => MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(
            recordTitle(record, group: before, texts: texts),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          AmountText(
            '${amountsBefore.format(record.recordedAmount)} → '
            '${amountsAfter.format(converted.recordedAmount)}',
            maxWidth: double.infinity,
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final (index, record)
              in before.recordsNewestFirst.take(_count).indexed)
            example(record, recordsAfter[index]),
          if (keepsNumbers)
            Text(
              texts.sameNumbers,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
