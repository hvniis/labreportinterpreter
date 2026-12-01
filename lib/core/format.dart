const _monthsEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _monthsMs = ['Januari', 'Februari', 'Mac', 'April', 'Mei', 'Jun', 'Julai', 'Ogos', 'September', 'Oktober', 'November', 'Disember'];

String formatDate(DateTime d, {String lang = 'en'}) {
  final months = lang == 'ms' ? _monthsMs : _monthsEn;
  return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
}

/// The report prints dates like 16/11/22 or 18/08/2021. Returns null if it cannot be understood.
DateTime? parseReportDate(String raw) {
  final m = RegExp(r'^\s*(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\s*$').firstMatch(raw);
  if (m == null) return null;
  final d = int.parse(m.group(1)!);
  final mo = int.parse(m.group(2)!);
  var y = int.parse(m.group(3)!);
  if (y < 100) y += 2000;
  if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
  return DateTime(y, mo, d);
}

/// "LDL cholesterol (\"bad\" cholesterol)" -> "LDL cholesterol"
String shortName(String name) {
  final i = name.indexOf(' (');
  return i > 0 ? name.substring(0, i) : name;
}
