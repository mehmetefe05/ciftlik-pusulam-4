// Veri kaynakları: uygulamanın kullandığı her verinin ve modelin kaynağı (atıf).
// Kaynak adları ve künyeler çevrilmez; başlıklar ve açıklamalar çevrilir.
import 'package:flutter/material.dart';

import '../logic/i18n.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class DataSourcesScreen extends StatelessWidget {
  const DataSourcesScreen({super.key});

  Widget _section(String title, String? note, List<(String, String)> items) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              if (note != null) ...[
                const SizedBox(height: 4),
                Text(note, style: const TextStyle(fontSize: 12.5, color: C.muted)),
              ],
              const SizedBox(height: 8),
              for (final (what, src) in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (what.isNotEmpty) Text(what, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      Text(src, style: const TextStyle(fontSize: 13, color: C.ink2)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('Veri kaynakları'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Text(
            t('Uygulamadaki varsayılan fiyatlar, hesap modelleri ve referans değerler aşağıdaki kaynaklardan alındı. Bütün hesaplar tahmindir; kendi fiyatlarınızı ve tartılarınızı girdikçe sonuçlar size özel hale gelir.'),
            style: const TextStyle(fontSize: 13.5, color: C.ink2),
          ),
          const SizedBox(height: 14),
          _section(t('Piyasa fiyatları'), t('Bölge seçimine göre varsayılan süt ve karkas fiyatı. Uygulama internete bağlanınca güncellenir; kendi fiyatınızı her zaman girebilirsiniz.'), [
            (t('Türkiye'), 'Süt: Ulusal Süt Konseyi (USK) tavsiye çiğ süt fiyatı · Karkas: Ulusal Kırmızı Et Konseyi (UKON) dana karkas fiyatı'),
            (t('Almanya'), 'Milch: AMI – Agrarmarkt Informations-Gesellschaft, Erzeugerpreise · Schlachtrinder: top agrar, Jungbullen R3'),
            (t('İspanya'), 'Leche: Ministerio de Agricultura, Pesca y Alimentación (MAPA) · Vacuno: Lonja de Salamanca'),
            (t('Brezilya'), 'Leite e boi gordo: Cepea – Esalq/USP'),
            (t('Birleşik Krallık'), 'Milk: Defra, farmgate milk prices · Cattle: AHDB, GB deadweight prices (R4L steers)'),
            (t('Avustralya'), 'Milk: processor opening prices for the season (estimate). ${t('Karkas için hazır fiyat yok; kendi fiyatınızı girersiniz.')}'),
          ]),
          _section(t('Döviz kurları'), null, [
            ('', 'Frankfurter (api.frankfurter.dev) – European Central Bank reference rates'),
          ]),
          _section(t('Besleme ve büyüme hesapları'), null, [
            ('', 'NRC (2000) Nutrient Requirements of Beef Cattle, 7th rev. ed. National Academies Press'),
            ('', 'NRC (2001) Nutrient Requirements of Dairy Cattle, 7th rev. ed. National Academies Press'),
            ('', 'NRC (2007) Nutrient Requirements of Small Ruminants. National Academies Press'),
            ('', 'Luo J. ve ark. (2004) Small Ruminant Research 53: keçi enerji ve protein eşitlikleri'),
            ('', 'NASEM (2021) Nutrient Requirements of Dairy Cattle, 8th rev. ed. (düve gelişim hedefleri)'),
            ('', 'Wood P.D.P. (1967) Nature 216: laktasyon eğrisi'),
            ('', 'von Bertalanffy büyüme eğrisi'),
            ('', 'Feedipedia – INRAE, CIRAD, AFZ, FAO: yem besin değerleri'),
          ]),
          _section(t('Irk referansları'), null, [
            ('', 'TAGEM (2009) Türkiye Evcil Hayvan Genetik Kaynakları. GTHB, Ankara'),
            ('', 'Ondokuz Mayıs Üniversitesi, Genel Zootekni ders notu – Sığır Yetiştiriciliği'),
            ('', 'Yüksel (2019) Lalahan Hayvancılık Araştırma Enstitüsü Dergisi 59(2): 64–71'),
            ('', 'FAO DAD-IS – Domestic Animal Diversity Information System'),
          ]),
          _section(t('Karkas randımanı'), null, [
            (t('Sığır'), 'Koçak ve ark. (2025) Kocatepe Veteriner Dergisi'),
            (t('Manda'), 'Rasyonlardaki farklı protein düzeylerinin mandalarda besi performansı ve karkas özelliklerine etkisi'),
            (t('Koyun'), 'Esen ve Yıldız (2000) Turkish Journal of Veterinary and Animal Sciences 24: 215'),
            (t('Keçi'), 'Akbaş ve Saatcı (2016) Erciyes Üniversitesi Veteriner Fakültesi Dergisi 13(2)'),
          ]),
          _section(t('Üreme süreleri'), null, [
            ('', t('Kızgınlık döngüsü, gebelik süresi ve doğum sonrası bekleme: genel zootekni kaynaklarındaki tür ortalamaları. Irka ve hayvana göre birkaç gün değişebilir.')),
          ]),
          _section(t('Kullanılan teknolojiler'), null, [
            (t('Kamerayla küpe okuma'), 'Google ML Kit (telefonda çalışır, fotoğraf gönderilmez)'),
            (t('Sesle kayıt'), 'Android / Google konuşma tanıma hizmeti'),
            (t('Ortak hesap'), 'Google Firebase (Firestore, Authentication, App Check)'),
          ]),
        ],
      ),
    );
  }
}
