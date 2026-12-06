// Türkçe sayı, para ve tarih biçimleri. intl paketine ihtiyaç duymadan.

const List<String> monthsShort = [
  'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
  'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
];

/// 12345.6 -> "12.345,6" (decimals kadar ondalık, sondaki sıfırlar atılır)
String fmtNum(num value, {int decimals = 0}) {
  final negative = value < 0;
  final abs = value.abs();
  final fixed = abs.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < intPart.length; i++) {
    final fromEnd = intPart.length - i;
    buf.write(intPart[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  var result = buf.toString();
  if (parts.length > 1) {
    var dec = parts[1];
    while (dec.endsWith('0')) {
      dec = dec.substring(0, dec.length - 1);
    }
    if (dec.isNotEmpty) result = '$result,$dec';
  }
  return negative ? '−$result' : result;
}

String fmtKg(num value) => '${fmtNum(value, decimals: 1)} kg';

String fmtTon(num kg) => '${fmtNum(kg / 1000, decimals: 1)} ton';

String fmtMoney(num value) => '${fmtNum(value.round())} ₺';

String fmtSignedMoney(num value) => value >= 0 ? '+${fmtMoney(value)}' : fmtMoney(value);

/// "12,5" veya "12.5" -> 12.5 ; boş/yanlışsa null
double? parseNum(String? text) {
  if (text == null) return null;
  final t = text.trim().replaceAll(' ', '');
  if (t.isEmpty) return null;
  // "12.345,6" gibi binlik ayraçlı girişleri de kabul et
  String normalized;
  if (t.contains(',') && t.contains('.')) {
    normalized = t.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t)) {
    normalized = t.replaceAll('.', ''); // "1.200" -> 1200 (binlik ayraç)
  } else {
    normalized = t.replaceAll(',', '.');
  }
  return double.tryParse(normalized);
}

/// Metin kutularına yazılacak sayı: binlik ayraç yok, ondalık virgül. 1200.5 -> "1200,5"
String fmtInput(num value, {int decimals = 1}) {
  var s = value.toStringAsFixed(decimals);
  if (s.contains('.')) {
    while (s.endsWith('0')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s.replaceAll('.', ',');
}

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

String fmtDate(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$day.$m.${d.year}';
}

String fmtIsoDate(String? iso) => iso == null || iso.isEmpty ? '—' : fmtDate(fromIso(iso));

int daysBetween(DateTime from, DateTime to) => dateOnly(to).difference(dateOnly(from)).inDays;

/// "Bugün", "Yarın", "3 gün sonra", "2 gün önce"
String relativeDay(String iso) {
  final d = daysBetween(today(), fromIso(iso));
  if (d == 0) return 'Bugün';
  if (d == 1) return 'Yarın';
  if (d == -1) return 'Dün';
  if (d > 1) return '$d gün sonra';
  return '${-d} gün önce';
}

String nowClock() {
  final n = DateTime.now();
  return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
}
