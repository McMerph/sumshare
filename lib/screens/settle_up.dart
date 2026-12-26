import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/suggested_repayments.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'section_heading.dart';

class SettleUp extends StatelessWidget {
  const SettleUp({
    super.key,
    required this.group,
    required this.amounts,
    required this.onRecord,
  });

  final Group group;
  final AmountFormat amounts;
  final ValueChanged<SuggestedRepayment?> onRecord;

  String _sentence(SuggestedRepayment suggestion, AppLocalizations texts) {
    final from = group.participantWithId(suggestion.fromId).name;
    final to = group.participantWithId(suggestion.toId).name;
    final amount = amounts.format(suggestion.amount);
    if (suggestion.fromId == group.youId) return texts.youPayOne(to, amount);
    if (suggestion.toId == group.youId) return texts.onePaysYou(from, amount);
    return texts.onePaysOne(from, to, amount);
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final suggestions = group.suggestedRepayments;
    final hasRecords = group.recordsNewestFirst.isNotEmpty;
    final suggestionList = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (suggestions.isNotEmpty)
            SectionHeading(title: texts.toSettleUp)
          else if (hasRecords)
            Text(
              texts.nobodyOwes,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 16),
            ),
          for (final suggestion in suggestions)
            _SuggestionRow(
              sentence: _sentence(suggestion, texts),
              onRecord: () => onRecord(suggestion),
            ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        suggestionList,
        if (group.participants.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
            child: TextButton(
              onPressed: () => onRecord(null),
              child: Text(texts.recordRepayment),
            ),
          ),
      ],
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({required this.sentence, required this.onRecord});

  final String sentence;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Row(
        spacing: 12,
        children: [
          Expanded(child: Text(sentence, style: const TextStyle(fontSize: 16))),
          FilledButton(
            onPressed: onRecord,
            style: FilledButton.styleFrom(
              backgroundColor: colors.surfaceContainerHighest,
              foregroundColor: colors.onSurface,
            ),
            child: Text(AppLocalizations.of(context).record),
          ),
        ],
      ),
    );
  }
}
