import 'package:material_ui/material_ui.dart';

import '../domain/refusal.dart';
import '../l10n/app_localizations.dart';
import 'amount_format.dart';
import 'conversion_examples.dart';
import 'conversion_rate_field.dart';
import 'currency_field.dart';
import 'currency_panel.dart';
import 'form_page.dart';
import 'starting_balances_section.dart';
import 'typed_group.dart';
import 'typed_participant.dart';
import 'typed_participant_list.dart';

class GroupForm extends StatelessWidget {
  const GroupForm({
    super.key,
    required this.typed,
    required this.title,
    required this.saveLabel,
    required this.onSave,
    required this.isSaving,
    required this.discardQuestion,
    this.problem,
    required this.onChanged,
    required this.onRemove,
    this.cannotRemoveYet,
    this.isNew = false,
    this.focusesName = false,
    this.buttons = const [],
  });

  final TypedGroup typed;
  final String title;
  final String saveLabel;
  final VoidCallback onSave;
  final bool isSaving;
  final String discardQuestion;
  final String? problem;
  final void Function([VoidCallback? change]) onChanged;
  final ValueChanged<TypedParticipant> onRemove;

  final bool Function(TypedParticipant participant)? cannotRemoveYet;
  final bool isNew;
  final bool focusesName;
  final List<Widget> buttons;

  Future<void> _chooseCurrency(BuildContext context) async {
    if (isSaving) return;
    onChanged();
    // Starting balances can't be fixed after another currency is chosen.
    if (!typed.needsRate &&
        (typed.goToUnreadable() || typed.startingBalances.goToProblem())) {
      return;
    }
    final choice = await showCurrencyPanel(
      context,
      chosenCode: typed.currency.code,
    );
    if (choice == null || choice.code == typed.currency.code) return;
    if (!context.mounted) return;
    onChanged(() => typed.chooseCurrency(choice));
    if (typed.needsRate) typed.rate.focus.requestFocus();
  }

  void _addParticipant() {
    onChanged(typed.addParticipant);
    typed.participants.last.focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return FormPage(
      title: title,
      saveLabel: saveLabel,
      onSave: onSave,
      isSaving: isSaving,
      hasChanges: typed.hasChanges,
      discardQuestion: discardQuestion,
      problem: problem,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: typed.name,
            focusNode: typed.nameFocus,
            autofocus: focusesName,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: isNew ? TextInputAction.next : null,
            onChanged: (_) => onChanged(),
            onEditingComplete: isNew
                ? () => typed.participants.isEmpty
                      ? typed.nameFocus.nextFocus()
                      : typed.participants.first.focus.requestFocus()
                : null,
            decoration: InputDecoration(
              labelText: texts.groupName,
              hintText: isNew ? texts.groupNameExample : null,
              floatingLabelBehavior: isNew
                  ? FloatingLabelBehavior.always
                  : null,
              errorText: typed.isNameMissing ? texts.groupNameEmpty : null,
            ),
          ),
          const SizedBox(height: 16),
          CurrencyField(
            currency: typed.currency,
            onTap: () => _chooseCurrency(context),
          ),
          if (typed.needsRate) ...[
            const SizedBox(height: 16),
            ConversionRateField(
              controller: typed.rate.controller,
              focus: typed.rate.focus,
              unitNames: typed.rate.unitNames(
                texts,
                from: typed.currencyOfAmounts,
                to: typed.currency,
              ),
              problem: switch (typed.rateProblem) {
                null => null,
                RefusalReason.amountTooLarge => texts.rateTooLarge(
                  AmountFormat(typed.currency).largest,
                ),
                _ => texts.rateNotUsable(typed.rate.example),
              },
              onChanged: onChanged,
              onSwap: () => onChanged(typed.rate.swap),
            ),
            if (typed.convertedStart case final converted?
                when typed.start.hasRecords || typed.keepsNumbers)
              ConversionExamples(
                before: typed.start,
                after: converted,
                keepsNumbers: typed.keepsNumbers,
              ),
          ],
          const SizedBox(height: 24),
          TypedParticipantList(
            participants: typed.participants,
            you: typed.you,
            problem: typed.participantProblem,
            onChanged: onChanged,
            onAdd: _addParticipant,
            onRemove: onRemove,
            cannotRemoveYet: cannotRemoveYet,
            onYouChanged: (participant) =>
                onChanged(() => typed.you = participant),
          ),
          if (typed.namedParticipants.length > 1) ...[
            const SizedBox(height: 24),
            StartingBalancesSection(typed: typed, onChanged: onChanged),
          ],
          if (buttons.isNotEmpty) const SizedBox(height: 16),
          ...buttons,
        ],
      ),
    );
  }
}
