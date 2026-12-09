import 'package:flutter/material.dart';

import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/monetization_config.dart';
import '../logic/premium.dart';
import '../logic/region.dart';
import '../platform/ads.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// Premium tanıtımı ve abonelik.
class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PremiumScreen()));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Premium.instance,
      builder: (context, _) {
        final p = Premium.instance;
        final monthly = p.prices[MonetConfig.subMonthly];
        final yearly = p.prices[MonetConfig.subYearly];
        final tr = Region.current.code == 'TR';
        String fallback(int v) => tr ? '$v ₺' : '—';
        return Scaffold(
          appBar: AppBar(title: const Text('Çiftlik Pusulam Premium')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
            children: [
              Center(child: const AppLogo(size: 88)),
              const SizedBox(height: 12),
              Text(
                p.isPremium ? t('Premium etkin. Teşekkürler!') : t('Sürünüzü daha iyi yönetin'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Column(
                  children: [
                    _benefit(Icons.pets, t('Sınırsız hayvan'), tf('Ücretsiz sürümde en çok {n} aktif hayvan', {'n': MonetConfig.freeAnimalLimit})),
                    _benefit(Icons.insights, t('Gelişim ve süt tahmini'), t('Rasyona ve ırka göre beklenen / gerçekleşen karşılaştırması')),
                    _benefit(Icons.bar_chart, t('Dönemsel kâr / zarar'), t('Haftalık, aylık, yıllık; ahır ahır')),
                    _benefit(Icons.calendar_month, t('Yıllık yem planı'), t('12 aylık ihtiyaç ve satın alma takvimi')),
                    _benefit(Icons.insights_outlined, t('Grup panosu'), t('Rasyon işe yarıyor mu: beklenen / gerçek artış, kg başı maliyet')),
                    _benefit(Icons.picture_as_pdf_outlined, t('Raporlar'), t('Çiftlik raporu (PDF), bütün kayıtlar (Excel), hayvan karnesi')),
                    _benefit(Icons.block, t('Reklamsız'), t('Hiç reklam gösterilmez')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (!p.isPremium) ...[
                _PlanButton(
                  title: t('Yıllık'),
                  price: yearly ?? fallback(MonetConfig.fallbackYearlyTry),
                  note: t('En avantajlı: aylığa göre ~%37 daha ucuz'),
                  highlight: true,
                  onTap: p.busy ? null : () => p.buy(MonetConfig.subYearly),
                ),
                const SizedBox(height: 10),
                _PlanButton(
                  title: t('Aylık'),
                  price: monthly ?? fallback(MonetConfig.fallbackMonthlyTry),
                  note: t('İstediğiniz zaman iptal edin'),
                  onTap: p.busy ? null : () => p.buy(MonetConfig.subMonthly),
                ),
                if (p.lastError != null) ...[
                  const SizedBox(height: 10),
                  InfoBanner(t(p.lastError!), kind: BannerKind.warn),
                ],
                const SizedBox(height: 8),
                TextButton(onPressed: p.restore, child: Text(t('Satın alımları geri yükle'))),
                Text(
                  t('Abonelik Google Play hesabınız üzerinden ödenir ve dönem sonunda kendiliğinden yenilenir. İptal için Play Store › Ödemeler ve abonelikler.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11.5, color: C.muted),
                ),
              ],
              if (!p.enforced && !p.isPremium) ...[
                const SizedBox(height: 12),
                InfoBanner(t('Bu sürümde satın alma henüz açık değil; bütün özellikler ücretsiz kullanılabilir.'), kind: BannerKind.info),
              ],
              if (MonetConfig.testMode) ...[
                const SizedBox(height: 20),
                AppCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: StoreScope.of(context).settings['testFree'] == '1',
                        onChanged: (v) => p.setTest('testFree', v),
                        title: Text(t('Test: ücretsiz sürüm sınırlarını uygula'), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(tf('{n} hayvan sınırı ve kilitli analiz ekranları nasıl görünür, deneyin.', {'n': MonetConfig.freeAnimalLimit})),
                      ),
                      SwitchListTile(
                        value: StoreScope.of(context).settings['testPremium'] == '1',
                        onChanged: (v) => p.setTest('testPremium', v),
                        title: Text(t('Test: Premium açık'), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(t('Sadece deneme sürümünde görünür; yayında kaldırılacak.')),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _benefit(IconData icon, String title, String sub) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: C.leafBg, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: C.green, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  Text(sub, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PlanButton extends StatelessWidget {
  final String title, price, note;
  final bool highlight;
  final VoidCallback? onTap;
  const _PlanButton({required this.title, required this.price, required this.note, this.highlight = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlight ? C.green : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: highlight ? C.green : C.border, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: highlight ? C.cream : C.ink)),
                    Text(note, style: TextStyle(fontSize: 12.5, color: highlight ? C.mint : C.muted)),
                  ],
                ),
              ),
              Text(price, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: highlight ? C.gold : C.green)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Premium bölümü: açıksa içeriği gösterir, değilse kilit kartı (Premium'a geç / reklam izle).
class PremiumGate extends StatelessWidget {
  final String feature;
  final String title;
  final String description;
  final Widget child;

  /// Ekranın tamamını kaplayan (kendisi kaydırılabilir) içerik için true.
  final bool fullScreen;
  const PremiumGate(
      {super.key, required this.feature, required this.title, required this.description, required this.child, this.fullScreen = false});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Premium.instance,
      builder: (context, _) {
        final p = Premium.instance;
        if (p.can(feature)) {
          final until = p.isPremium ? null : p.unlockedUntil(feature);
          if (until == null || fullScreen) return child;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InfoBanner(
                  tf('Reklam izlediğiniz için {time} saatine kadar açık.', {
                    'time': '${fmtDate(until)} ${until.hour.toString().padLeft(2, '0')}:${until.minute.toString().padLeft(2, '0')}',
                  }),
                  kind: BannerKind.ok,
                ),
              ),
              child,
            ],
          );
        }
        final card = AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_outline, size: 40, color: C.green),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(description, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, color: C.ink2, height: 1.4)),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => PremiumScreen.open(context),
                icon: const Icon(Icons.workspace_premium),
                label: Text(t('Premium\'a geç')),
              ),
              if (Ads.available) const SizedBox(height: 8),
              if (Ads.available)
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await Ads.showRewarded();
                  if (ok) {
                    await p.unlockFor(feature);
                  } else if (context.mounted) {
                    showSnack(context, t('Reklam şu an yüklenemedi. Biraz sonra tekrar deneyin.'));
                  }
                },
                icon: const Icon(Icons.play_circle_outline),
                label: Text(tf('Reklam izle, {n} saat aç', {'n': MonetConfig.rewardHours})),
              ),
            ],
          ),
        );
        return fullScreen
            ? Scaffold(appBar: AppBar(title: Text(title)), body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: card))
            : card;
      },
    );
  }
}

/// Kilitli bir bölüm için: açıksa true, değilse Premium ekranını gösterir.
Future<bool> ensureFeature(BuildContext context, String feature) async {
  if (Premium.instance.can(feature)) return true;
  await PremiumScreen.open(context);
  return Premium.instance.can(feature);
}

/// Ücretsiz sürümde hayvan sınırı dolduysa uyarır. Eklenebiliyorsa true döner.
Future<bool> ensureCanAddAnimal(BuildContext context, [int adding = 1]) async {
  final s = StoreScope.read(context);
  if (Premium.instance.canAddAnimals(s.activeAnimals.length, adding)) return true;
  final go = await confirm(
    context,
    title: t('Hayvan sınırı doldu'),
    message: tf('Ücretsiz sürümde en çok {n} aktif hayvan kaydedilebilir. Sınırsız hayvan için Premium\'a geçebilirsiniz. Satılan veya kesilen hayvanları arşive taşırsanız yer açılır.',
        {'n': MonetConfig.freeAnimalLimit}),
    ok: t('Premium\'u gör'),
  );
  if (go && context.mounted) await PremiumScreen.open(context);
  return false;
}


/// Premium alınmamışken Premium özelliğin yanında görünen "kilit + Premium" etiketi.
/// Satın alınınca (ya da ödüllü reklamla geçici açılınca) kendiliğinden kaybolur.
class PremiumLock extends StatelessWidget {
  final String feature;
  final bool iconOnly;
  const PremiumLock(this.feature, {super.key, this.iconOnly = false});

  static bool locked(String feature) => !Premium.instance.can(feature);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Premium.instance,
        builder: (_, __) {
          if (!locked(feature)) return const SizedBox.shrink();
          if (iconOnly) {
            return Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(color: Color(0xFFE3B341), shape: BoxShape.circle),
              child: const Icon(Icons.lock, size: 12, color: Color(0xFF3D2A05)),
            );
          }
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(color: const Color(0xFFFCEFD0), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE3B341))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock, size: 13, color: Color(0xFF7A5A10)),
              const SizedBox(width: 3),
              Text(t('Premium'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF7A5A10))),
            ]),
          );
        },
      );
}
