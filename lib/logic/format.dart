// Seçili bölgeye göre sayı, para ve tarih biçimleri. intl paketine ihtiyaç duymadan.
import 'i18n.dart';
import 'region.dart';

const Map<String, List<String>> _months = {
  'tr': ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'],
  'en': ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
  'de': ['Jan', 'Feb', 'Mär', 'Apr', 'Mai', 'Jun', 'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez'],
  'es': ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'],
  'pt': ['Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun', 'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez'],
};

List<String> get monthsShort => _months[Region.current.lang] ?? _months['tr']!;

/// Tam sayı kısmını bölgenin binlik ayracıyla gruplar: "100000" -> "100.000"
String groupDigits(String digits, String sep) {
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buf.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write(sep);
  }
  return buf.toString();
}

/// 12345.6 -> "12.345,6" (Türkiye) / "12,345.6" (İngiltere). Sondaki sıfırlar atılır.
String fmtNum(num value, {int decimals = 0}) {
  final r = Region.current;
  final negative = value < 0;
  final fixed = value.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  var result = groupDigits(parts[0], r.groupSep);
  if (parts.length > 1) {
    var dec = parts[1];
    while (dec.endsWith('0')) {
      dec = dec.substring(0, dec.length - 1);
    }
    if (dec.isNotEmpty) result = '$result${r.decSep}$dec';
  }
  return negative ? '−$result' : result;
}

String fmtKg(num value) => '${fmtNum(value, decimals: 1)} kg';

/// "+12,5 kg" / "−3 kg"
String fmtSignedKg(num value, {int decimals = 1}) => '${value >= 0 ? '+' : ''}${fmtNum(value, decimals: decimals)} kg';

String fmtTon(num kg) => '${fmtNum(kg / 1000, decimals: 1)} ${t('ton')}';

String fmtMoney(num value) {
  final r = Region.current;
  final negative = value < 0;
  final n = fmtNum(value.abs().round());
  final s = r.currencyBefore ? '${r.currency}$n' : '$n ${r.currency}';
  return negative ? '−$s' : s;
}

/// Kuruşlu para: "24,30 ₺", "£0.41"
String fmtMoneyExact(num value, {int decimals = 2}) {
  final r = Region.current;
  final n = fmtNum(value.abs(), decimals: decimals);
  final s = r.currencyBefore ? '${r.currency}$n' : '$n ${r.currency}';
  return value < 0 ? '−$s' : s;
}

String fmtSignedMoney(num value) => value >= 0 ? '+${fmtMoney(value)}' : fmtMoney(value);

/// Kullanıcının yazdığı sayıyı okur. Bölgenin ayraçlarını tanır; "12.5" ve "12,5" ikisini de kabul eder.
double? parseNum(String? text) {
  if (text == null) return null;
  final r = Region.current;
  final s = text.trim().replaceAll(' ', '').replaceAll('−', '-');
  if (s.isEmpty) return null;
  String normalized;
  if (s.contains(r.groupSep) && s.contains(r.decSep)) {
    normalized = s.replaceAll(r.groupSep, '').replaceAll(r.decSep, '.');
  } else if (s.contains(r.decSep)) {
    normalized = s.replaceAll(r.decSep, '.');
  } else if (RegExp('^-?\\d{1,3}(${RegExp.escape(r.groupSep)}\\d{3})+\$').hasMatch(s)) {
    normalized = s.replaceAll(r.groupSep, ''); // binlik ayraç
  } else {
    normalized = s.replaceAll(',', '.');
  }
  return double.tryParse(normalized);
}

/// Metin kutusuna yazılacak başlangıç değeri (yazarken kullanılan biçimle aynı).
String fmtInput(num value, {int decimals = 1}) => fmtNum(value, decimals: decimals);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime today() => dateOnly(DateTime.now());

String toIso(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

DateTime fromIso(String s) {
  final p = s.split('-');
  if (p.length != 3) return today();
  return DateTime(int.tryParse(p[0]) ?? 2000, int.tryParse(p[1]) ?? 1, int.tryParse(p[2]) ?? 1);
}

/// Gün-ay-yıl, bölgenin ayracıyla: 07.12.2026 veya 07/12/2026
String fmtDate(DateTime d) {
  final sep = Region.current.dateSep;
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$day$sep$m$sep${d.year}';
}

/// "07.12.2026", "7/12/2026", "07122026" gibi yazılanları okur. Geçersizse null.
DateTime? parseDate(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), ' ').trim().split(RegExp(r'\s+'));
  int? d, m, y;
  if (digits.length == 3) {
    d = int.tryParse(digits[0]);
    m = int.tryParse(digits[1]);
    y = int.tryParse(digits[2]);
  } else if (digits.length == 1 && digits[0].length == 8) {
    d = int.tryParse(digits[0].substring(0, 2));
    m = int.tryParse(digits[0].substring(2, 4));
    y = int.tryParse(digits[0].substring(4));
  }
  if (d == null || m == null || y == null) return null;
  if (y < 100) y += 2000;
  if (m < 1 || m > 12 || d < 1 || d > 31 || y < 1900 || y > 2200) return null;
  final date = DateTime(y, m, d);
  if (date.month != m || date.day != d) return null; // 31.02 gibi
  return date;
}

String fmtIsoDate(String? iso) => iso == null || iso.isEmpty ? '—' : fmtDate(fromIso(iso));

int daysBetween(DateTime from, DateTime to) => dateOnly(to).difference(dateOnly(from)).inDays;

/// "Bugün", "Yarın", "3 gün sonra", "2 gün önce"
String relativeDay(String iso) {
  final d = daysBetween(today(), fromIso(iso));
  if (d == 0) return t('Bugün');
  if (d == 1) return t('Yarın');
  if (d == -1) return t('Dün');
  if (d > 1) return t('{n} gün sonra').replaceAll('{n}', '$d');
  return t('{n} gün önce').replaceAll('{n}', '${-d}');
}

String nowClock() {
  final n = DateTime.now();
  return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
}
