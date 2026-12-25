import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../storage/storage.dart';
import 'group_list_screen.dart';
import 'saved_data.dart';
import 'theme.dart';

class SumShareApp extends StatefulWidget {
  const SumShareApp({super.key, required this.openStorage});

  final Future<Storage> Function() openStorage;

  @override
  State<SumShareApp> createState() => _SumShareAppState();
}

class _SumShareAppState extends State<SumShareApp> {
  late final _savedData = SavedData(widget.openStorage);

  @override
  void initState() {
    super.initState();
    _savedData.load();
  }

  @override
  void dispose() {
    _savedData.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _savedData,
    builder: (context, _) => MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: switch (_savedData.language) {
        final language? => Locale(language),
        null => null,
      },
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: child!,
      ),
      home: GroupListScreen(savedData: _savedData),
    ),
  );
}
