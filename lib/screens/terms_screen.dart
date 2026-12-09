// Kullanım koşulları ve gizlilik: ilk açılışta (ve metin değişince) onay ekranı, bağlantılar.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/region.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Kullanım koşullarının sürümü. Metin önemli ölçüde değişince artırılır; uygulama yeniden onay ister.
const termsVersion = 1;

const legalBase = 'https://mehmetefe05.github.io/ciftlik-pusulam-4';

String _langAnchor() => switch (Region.current.code) { 'DE' => 'de', 'ES' => 'es', 'BR' => 'pt', 'GB' || 'AU' => 'en', _ => 'tr' };

String termsUrl() => '$legalBase/kullanim-kosullari.html#${_langAnchor()}';
String privacyUrl() => '$legalBase/gizlilik.html#${_langAnchor()}';
String deletionUrl() => '$legalBase/hesap-silme.html#${_langAnchor()}';
const impressumUrl = '$legalBase/impressum.html';

Future<void> openLink(BuildContext context, String url) async {
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!ok && context.mounted) showSnack(context, tf('Bağlantı açılamadı: {url}', {'url': url}));
}

extension TermsX on AppStore {
  bool get termsAccepted => (int.tryParse(settings['terms_accepted'] ?? '') ?? 0) >= termsVersion;

  Future<void> acceptTerms() async {
    await setSetting('terms_accepted', '$termsVersion');
    await setSetting('terms_at', DateTime.now().toIso8601String());
  }
}

class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  bool _ok = false;

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final updated = (s.settings['terms_accepted'] ?? '').isNotEmpty;
    Widget point(IconData icon, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: C.green, size: 24),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.4))),
          ]),
        );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 30),
          children: [
            Text(updated ? t('Kullanım koşulları güncellendi') : t('Başlamadan önce'),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: C.green)),
            const SizedBox(height: 6),
            Text(t('Lütfen şu kısa özeti okuyun:'), style: const TextStyle(fontSize: 15, color: C.ink2)),
            const SizedBox(height: 18),
            point(Icons.calculate_outlined,
                t('Kâr, maliyet, karkas, kilo, süt ve rasyon rakamları sizin girdiğiniz verilere ve genel bilimsel kaynaklara dayanan tahminlerdir; kesin sonuç garantisi vermez.')),
            point(Icons.how_to_reg_outlined, t('Alım, satım, kesim ve besleme kararları size aittir. Uygulama veteriner, zooteknist veya mali müşavir tavsiyesi yerine geçmez; ilaç ya da doz önermez.')),
            point(Icons.price_change_outlined, t('Hazır fiyatlar kaynağı ve tarihiyle gösterilir; doğru sonuç için kendi güncel fiyatlarınızı girin.')),
            point(Icons.phone_android, t('Kayıtlarınız telefonunuzda durur. İsteğe bağlı ortak hesabı açarsanız buluta (Google Firebase, Avrupa) yüklenir. Verileriniz satılmaz.')),
            const SizedBox(height: 4),
            Wrap(spacing: 4, children: [
              TextButton(onPressed: () => openLink(context, termsUrl()), child: Text(t('Kullanım koşullarının tamamı'))),
              TextButton(onPressed: () => openLink(context, privacyUrl()), child: Text(t('Gizlilik politikası ve aydınlatma metni'))),
            ]),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
              child: CheckboxListTile(
                value: _ok,
                onChanged: (v) => setState(() => _ok = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(t('Kullanım koşullarını okudum ve kabul ediyorum; gizlilik politikası hakkında bilgilendirildim.'),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _ok ? () => s.acceptTerms() : null,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: Text(t('Devam et')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Para hesabı gösteren ekranların altına konan kısa not.
class EstimateNote extends StatelessWidget {
  const EstimateNote({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(t('Rakamlar tahmindir; kararlarınızı kendi değerlendirmenizle verin.'),
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: C.muted)),
      );
}

/// Ayarlar'daki yasal bağlantılar.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  @override
  Widget build(BuildContext context) {
    Widget tile(IconData i, String label, String url) => ListTile(
          leading: Icon(i, color: C.green),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.open_in_new, size: 18, color: C.muted),
          onTap: () => openLink(context, url),
        );
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Column(children: [
        tile(Icons.description_outlined, t('Kullanım koşulları'), termsUrl()),
        tile(Icons.privacy_tip_outlined, t('Gizlilik politikası ve aydınlatma metni'), privacyUrl()),
        tile(Icons.person_remove_outlined, t('Hesap ve veri silme'), deletionUrl()),
        if (Region.current.code == 'DE') tile(Icons.info_outline, 'Impressum', impressumUrl),
      ]),
    );
  }
}
