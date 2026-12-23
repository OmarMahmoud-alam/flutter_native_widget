/// `{key}` and `{key:format}` placeholders. Mirrors `Fnw.format` (Kotlin)
/// and `FNW.formatted` (Swift).
library;

final _placeholder = RegExp(r'\{([A-Za-z_][A-Za-z0-9_#]*)(?::([^{}]+))?\}');
final _numberFormat = RegExp(r'^(,)?(?:0(?:\.(0+))?)?(%)?$');

String resolveTemplate(String template, String Function(String key) value) =>
    template.replaceAllMapped(_placeholder, (m) {
      final format = m.group(2);
      final text = value(m.group(1)!);
      return format == null ? text : formatValue(text, format);
    });

String formatValue(String value, String format) {
  final match = _numberFormat.firstMatch(format);
  if (match == null) {
    final millis = int.tryParse(value);
    return millis == null
        ? value
        : formatDate(DateTime.fromMillisecondsSinceEpoch(millis), format);
  }
  var number = double.tryParse(value);
  if (number == null || !number.isFinite) return value;
  final percent = match.group(3) != null;
  if (percent) number *= 100;
  final flexible = format == ',';
  var text = number.toStringAsFixed(
    match.group(2)?.length ?? (flexible ? 2 : 0),
  );
  if (flexible) text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  if (match.group(1) != null) {
    final dot = text.indexOf('.');
    final whole = dot < 0 ? text : text.substring(0, dot);
    text =
        whole.replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => ',') +
        (dot < 0 ? '' : text.substring(dot));
  }
  return percent ? '$text%' : text;
}

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];
const _days = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
  'Sunday',
];

/// The common letters of an ICU date pattern, in English. Only used by the
/// preview: the real widgets format dates natively, in the device language.
String formatDate(DateTime date, String pattern) => pattern.replaceAllMapped(
  RegExp(r"'([^']*)'|y+|M+|L+|d+|E+|H+|h+|m+|s+|a+"),
  (m) {
    if (m.group(1) case final quoted?) return quoted.isEmpty ? "'" : quoted;
    final token = m.group(0)!;
    final length = token.length;
    String number(int n) => '$n'.padLeft(length, '0');
    String name(String full) => length > 3 ? full : full.substring(0, 3);
    final hour12 = date.hour % 12 == 0 ? 12 : date.hour % 12;
    return switch (token[0]) {
      'y' => length == 2 ? '${date.year}'.substring(2) : '${date.year}',
      'M' ||
      'L' => length < 3 ? number(date.month) : name(_months[date.month - 1]),
      'd' => number(date.day),
      'E' => name(_days[date.weekday - 1]),
      'H' => number(date.hour),
      'h' => number(hour12),
      'm' => number(date.minute),
      's' => number(date.second),
      _ => date.hour < 12 ? 'AM' : 'PM',
    };
  },
);
