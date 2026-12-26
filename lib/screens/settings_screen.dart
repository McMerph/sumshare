import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'choice_tile.dart';
import 'closes_with_escape.dart';
import 'column_page.dart';
import 'problem_text.dart';
import 'saved_data.dart';
import 'theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.savedData});

  final SavedData savedData;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  var _hasSaveFailed = false;

  Future<void> _choose(String? language) async {
    setState(() => _hasSaveFailed = false);
    try {
      await widget.savedData.chooseLanguage(language);
    } on Exception {
      if (mounted) setState(() => _hasSaveFailed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    return ClosesWithEscape(
      child: Scaffold(
        body: SafeArea(
          minimum: paddingWithoutStatusBar,
          child: ColumnPage(
            title: texts.appSettings,
            leading: const BackButton(),
            child: ListenableBuilder(
              listenable: widget.savedData,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      texts.language,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (_hasSaveFailed)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: ProblemText(texts.languageNotSaved),
                    ),
                  ChoiceTile(
                    name: texts.sameAsDevice,
                    isChosen: widget.savedData.language == null,
                    onTap: () => _choose(null),
                  ),
                  for (final locale in AppLocalizations.supportedLocales)
                    ChoiceTile(
                      name: lookupAppLocalizations(locale).languageName,
                      isChosen:
                          widget.savedData.language == locale.languageCode,
                      onTap: () => _choose(locale.languageCode),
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
