import 'package:icu4x/icu4x.dart' as icu;

final _timeFormatters = <(String, bool), icu.TimeFormatter>{};

/// Format the time of day using the locale's preferred hour cycle.
String formatLocaleTime(DateTime dateTime, String localeName, {bool includeSeconds = false}) {
  final formatter = _timeFormatters.putIfAbsent((localeName, includeSeconds), () =>
    icu.TimeFormatter(icu.Locale.fromString(localeName.replaceAll('_', '-')),
      timePrecision: includeSeconds ? icu.TimePrecision.second : icu.TimePrecision.minute));
  return formatter.format(icu.Time(dateTime.hour, dateTime.minute, dateTime.second, 0));
}
