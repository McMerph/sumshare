import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'participant_dot.dart';
import 'typed_participant.dart';
import 'you_button.dart';

const _roomForProblemAboveKeyboard = 80.0;
const _widthForOneLine = 300.0;

class TypedParticipantRow extends StatelessWidget {
  const TypedParticipantRow({
    super.key,
    required this.participant,
    required this.position,
    required this.isYou,
    required this.problem,
    required this.onChanged,
    required this.onSubmitted,
    required this.onRemove,
    required this.removeLooksDisabled,
    required this.onYouChanged,
  });

  final TypedParticipant participant;
  final int position;
  final bool isYou;
  final String? problem;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;
  final VoidCallback onRemove;
  final bool removeLooksDisabled;
  final ValueChanged<bool> onYouChanged;

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final nameField = TextField(
      controller: participant.controller,
      focusNode: participant.focus,
      textCapitalization: TextCapitalization.words,
      textInputAction: onSubmitted == null
          ? TextInputAction.done
          : TextInputAction.next,
      scrollPadding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.textScalerOf(context).scale(_roomForProblemAboveKeyboard),
      ),
      onChanged: (_) => onChanged(),
      onEditingComplete: onSubmitted,
      decoration: InputDecoration(
        labelText: texts.participantName,
        errorText: problem,
      ),
    );
    final youButton = YouButton(
      name: participant.name,
      isYou: isYou,
      onChanged: onYouChanged,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final fitsOneLine =
              constraints.maxWidth >=
              MediaQuery.textScalerOf(context).scale(_widthForOneLine);
          return Row(
            children: [
              ParticipantDot(name: participant.name, position: position),
              const SizedBox(width: 10),
              Expanded(
                child: Flex(
                  direction: fitsOneLine ? Axis.horizontal : Axis.vertical,
                  crossAxisAlignment: fitsOneLine
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Flexible(flex: fitsOneLine ? 1 : 0, child: nameField),
                    youButton,
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: onRemove,
                tooltip: participant.name.isEmpty
                    ? texts.removeParticipant
                    : texts.removeNamedParticipant(participant.name),
                color: removeLooksDisabled
                    ? Theme.of(context).disabledColor
                    : null,
                icon: const Icon(Icons.close),
              ),
            ],
          );
        },
      ),
    );
  }
}
