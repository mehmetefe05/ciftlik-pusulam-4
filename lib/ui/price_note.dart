import 'package:flutter/material.dart';

import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/region.dart';
import 'theme.dart';

/// Bir fiyat kutusunun altında: fiyat kimin, ne zamanki; 60 günden eskiyse uyarı.
/// Eski bir fiyatı güncelmiş gibi göstermemek için.
class PriceFreshnessNote extends StatelessWidget {
  final String kind; // 'carcass' | 'milk'
  final bool userSet; // kullanıcı kendi girdi mi
  final String? date; // fiyatın tarihi (ISO); bilinmiyorsa null
  final int staleDays;

  const PriceFreshnessNote({super.key, required this.kind, required this.userSet, required this.date, this.staleDays = 60});

  @override
  Widget build(BuildContext context) {
    final d = date == null || date!.startsWith('0000') ? null : DateTime.tryParse(date!);
    final age = d == null ? null : daysBetween(d, today());
    final when = d == null ? '' : fmtDate(d);
    final src = Region.priceSource(kind);
    final line = userSet
        ? (d == null ? t('Sizin girdiğiniz fiyat.') : tf('Sizin girdiğiniz fiyat ({date}).', {'date': when}))
        : tf('Bölge varsayılanı: {src}{date}. Kendi fiyatınızı girin.', {'src': src ?? t('yakın tarihli piyasa ortalaması'), 'date': when.isEmpty ? '' : ', $when'});
    final noDefault = !userSet && (kind == 'carcass' ? Region.carcass == null : Region.milk == null);
    if (noDefault) {
      return Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: C.warnBg, borderRadius: BorderRadius.circular(10)),
        child: Text(t('Bölgeniz için hazır bir fiyat yok. Güncel fiyatınızı girin; hesaplar bu fiyatla yapılır.'),
            style: const TextStyle(fontSize: 12.5, color: C.warnInk)),
      );
    }
    final stale = age != null && age > staleDays;
    if (!stale) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(line, style: const TextStyle(fontSize: 12, color: C.muted)),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: C.warnBg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.schedule, size: 18, color: C.warnInk),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${tf('Bu fiyat {n} gün önceki.', {'n': age})} $line ${t('Hesaplar güncel fiyatla doğru çıkar.')}',
              style: const TextStyle(fontSize: 12.5, color: C.warnInk),
            ),
          ),
        ],
      ),
    );
  }
}
