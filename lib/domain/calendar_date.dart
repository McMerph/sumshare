/// Dart has only [DateTime], whose time can move it to another day in another
/// time zone.
extension type CalendarDate._(DateTime _midnightUtc) {
  CalendarDate(int year, int month, int day)
    : this._(DateTime.utc(year, month, day));

  CalendarDate.of(DateTime time) : this(time.year, time.month, time.day);

  CalendarDate.parse(String isoText) : this.of(DateTime.parse(isoText));

  int get year => _midnightUtc.year;
  int get month => _midnightUtc.month;
  int get day => _midnightUtc.day;

  String get isoText => _midnightUtc.toIso8601String().substring(0, 10);

  CalendarDate get dayBefore => CalendarDate(year, month, day - 1);

  int compareTo(CalendarDate other) =>
      _midnightUtc.compareTo(other._midnightUtc);
}
