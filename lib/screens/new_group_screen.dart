import 'package:material_ui/material_ui.dart';

import '../domain/group.dart';
import '../domain/group_currency.dart';
import '../l10n/app_localizations.dart';
import 'confirm_conversion.dart';
import 'group_form.dart';
import 'group_screen.dart';
import 'region_currency.dart';
import 'saved_data.dart';
import 'shown_date.dart';
import 'typed_group.dart';

typedef ContinuedGroup = ({int oldGroupId, int withoutId, String archiveNote});

class NewGroupScreen extends StatefulWidget {
  const NewGroupScreen({super.key, required this.savedData, this.continued});

  final SavedData savedData;

  final ContinuedGroup? continued;

  @override
  State<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends State<NewGroupScreen> {
  late final _typed = switch (widget.continued) {
    null => TypedGroup.withEmptyRows(
      Group(
        id: widget.savedData.nextGroupId,
        name: '',
        currency: regionCurrency?.forGroup ?? noCurrency,
      ),
      yourName: widget.savedData.lastYouName ?? '',
    ),
    (:final oldGroupId, :final withoutId, archiveNote: _) => _continue(
      widget.savedData.groupWithId(oldGroupId),
      withoutId: withoutId,
    ),
  };
  var _hasSaveFailed = false;
  var _isSaving = false;

  TypedGroup _continue(Group group, {required int withoutId}) => TypedGroup(
    group.continueWithout(withoutId, newGroupId: widget.savedData.nextGroupId),
    nextForLeftoverId: group.shareOfBalance(withoutId).nextForLeftoverId,
  );

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _change([VoidCallback? change]) => setState(() {
    change?.call();
    _typed.update();
    _hasSaveFailed = false;
  });

  Future<void> _create() async {
    if (_isSaving) return;
    _change();
    final checked = _typed.check(_typed.start);
    if (checked == null) return;
    final converts = await confirmConversion(
      context,
      checked.unconverted,
      typed: _typed,
    );
    if (!converts || !mounted || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.savedData.saveGroups([
        checked.converted,
        if (widget.continued case (
          :final oldGroupId,
          withoutId: _,
          :final archiveNote,
        ))
          widget.savedData
              .groupWithId(oldGroupId)
              .archive(on: today, note: archiveNote),
      ]);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _hasSaveFailed = true;
        _isSaving = false;
      });
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) => GroupScreen(
          savedData: widget.savedData,
          groupId: checked.converted.id,
        ),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return GroupForm(
      typed: _typed,
      title: texts.newGroup,
      saveLabel: texts.create,
      onSave: _create,
      isSaving: _isSaving,
      discardQuestion: texts.discardGroup,
      problem: _hasSaveFailed ? texts.groupNotSaved : null,
      onChanged: _change,
      onRemove: (participant) =>
          _change(() => _typed.removeParticipant(participant)),
      isNew: true,
      focusesName: widget.continued == null,
    );
  }
}
