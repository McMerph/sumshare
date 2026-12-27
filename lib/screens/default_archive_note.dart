import 'package:intl/intl.dart';

import '../domain/calendar_date.dart';
import '../l10n/app_localizations.dart';

String defaultArchiveNote(CalendarDate archivedOn, AppLocalizations texts) =>
    texts.archivedOn(
      DateFormat(
        'd MMMM y',
        texts.localeName,
      ).format(DateTime(archivedOn.year, archivedOn.month, archivedOn.day)),
    );
