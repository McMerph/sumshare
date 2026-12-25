import 'package:clock/clock.dart';
import 'package:intl/intl.dart';

import '../domain/calendar_date.dart';
import '../l10n/app_localizations.dart';

CalendarDate get today => CalendarDate.of(clock.now());

String shownDate(CalendarDate date, AppLocalizations texts) {
  if (date == today) return texts.today;
  if (date == today.dayBefore) return texts.yesterday;
  final format = date.year == today.year
      ? DateFormat.MMMEd(texts.localeName)
      : DateFormat.yMMMEd(texts.localeName);
  return format.format(DateTime(date.year, date.month, date.day));
}
