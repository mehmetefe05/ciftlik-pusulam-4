import 'package:flutter/material.dart';

import '../data/backup.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/notifications.dart';
import '../logic/online.dart';
import '../logic/premium.dart';
import '../logic/region.dart';
import 'premium_screen.dart';
import 'cloud_screen.dart';
import '../ui/theme.dart';
import '../ui/price_note.dart';
import '../logic/app_info.dart';
import 'terms_screen.dart';
import '../ui/widgets.dart';
import '../platform/feedback.dart';
import 'data_sources_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _name;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    final s = StoreScope.read(context);
    _name = TextEditingController(text: s.farmerName);
    final p = s.defaultCarcassPrice;
    _price = TextEditingController(text: p > 0 ? fmtInput(p, decimals: 2) : '');
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pickSlot(AppStore s, String slot) async {
    final parts = s.slotTime(slot).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 7,
        minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      ),
      builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked != null) {
      await s.setSlotTime(slot, '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
    }
  }

  /// true: çevir, false: olduğu gibi bırak, null: vazgeç
  Future<bool?> _askConvert(String from, String to) {
    final r = Online.rate(from, to);
    final rateText = r >= 1 ? '1 $from = ${fmtNum(r, decimals: 2)} $to' : '1 $to = ${fmtNum(1 / r, decimals: 2)} $from';
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Tutarlar çevrilsin mi?')),
        content: Text(tf(
          'Kayıtlı tutarlarınız (alış ve satış fiyatları, yem fiyatları, giderler) {from} cinsinden. Yeni para birimine ({to}) çevrilsin mi?\n\nKur: {rate} ({src})',
          {
            'from': from,
            'to': to,
            'rate': rateText,
            'src': '${Online.fxLive ? t('Avrupa Merkez Bankası') : t('uygulamadaki kur')}, ${fmtIsoDate(Online.fxDate)}',
          },
        )),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(t('Vazgeç'))),
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(t('Olduğu gibi bırak'))),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(t('Çevir'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t('Ayarlar'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          // ------------------------------------------------ Bölge ve dil
          ListenableBuilder(
            listenable: Premium.instance,
            builder: (context, _) {
              final on = Premium.instance.isPremium;
              return Material(
                color: on ? C.leafBg : C.green,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: Icon(Icons.workspace_premium, color: on ? C.green : C.gold, size: 32),
                  title: Text(on ? t('Premium etkin') : t('Premium'),
                      style: TextStyle(fontWeight: FontWeight.w800, color: on ? C.green : C.cream)),
                  subtitle: Text(on ? t('Bütün özellikler açık, reklam yok') : t('Sınırsız hayvan, tahminler, kâr/zarar, raporlar, reklamsız'),
                      style: TextStyle(color: on ? C.ink2 : C.mint)),
                  trailing: Icon(Icons.chevron_right, color: on ? C.green : C.cream),
                  onTap: () => PremiumScreen.open(context),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          SectionTitle(t('Ortak hesap')),
          const SizedBox(height: 6),
          const CloudCard(),
          const SizedBox(height: 20),
          SectionTitle(t('Bölge ve dil')),
          const SizedBox(height: 6),
          RegionPicker(
            selected: s.regionCode,
            onSelect: (code) async {
              if (code == s.regionCode) return;
              final from = Region.current.currencyCode;
              final to = Region.byCode(code).currencyCode;
              if (from != to && s.hasMoneyData) {
                final convert = await _askConvert(from, to);
                if (convert == null) return; // vazgeçti
                if (convert) await s.convertAllMoney(from, to);
              }
              await s.setSetting('region', code);
              // Para birimi değişince varsayılan fiyat alanını tazele
              final p = s.defaultCarcassPrice;
              _price.text = p > 0 ? fmtInput(p, decimals: 2) : '';
            },
          ),
          const SizedBox(height: 6),
          Text(t('Bölge seçilince dil, para birimi, sayı ve tarih biçimi değişir.'), style: const TextStyle(fontSize: 12.5, color: C.muted)),
          const SizedBox(height: 12),
          _OnlineCard(store: s),
          const SizedBox(height: 20),

          Field(
            label: t('Adınız'),
            controller: _name,
            action: TextInputAction.done,
            onChanged: (v) => s.setSetting('farmerName', v.trim()),
          ),
          const SizedBox(height: 16),
          Text(t('İşletme türü'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: s.farmType,
            isExpanded: true,
            items: [for (final ft in FarmType.all) DropdownMenuItem(value: ft, child: Text(FarmType.label(ft)))],
            onChanged: (v) {
              if (v != null) s.setSetting('farmType', v);
            },
          ),
          const SizedBox(height: 16),
          Field(
            label: tf('Varsayılan karkas satış fiyatı ({cur}/kg)', {'cur': cur}),
            controller: _price,
            number: true,
            onChanged: (v) {
              final n = parseNum(v);
              if (n != null && n > 0) s.setCarcassPrice(n);
            },
          ),
          PriceFreshnessNote(kind: 'carcass', userSet: s.userCarcassPrice, date: s.carcassPriceDate),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Column(
              children: [
                SwitchListTile(
                  value: s.settings['bigText'] == '1',
                  onChanged: (v) => s.setSetting('bigText', v ? '1' : '0'),
                  title: Text(t('Büyük yazı'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(t('Tüm yazıları biraz büyütür')),
                ),
                const Divider(),
                SwitchListTile(
                  value: AppFeedback.hapticsOn(s.settings),
                  onChanged: (v) async {
                    await s.setSetting(AppFeedback.hapticsKey, v ? '1' : '0');
                    if (v) await AppFeedback.preview();
                  },
                  title: Text(t('Hafif titreşim'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(t('Kayıt kaydedilince ve yeni bir uyarı çıkınca klavye tıkı gibi tek, kısa bir titreşim')),
                ),
                const Divider(),
                SwitchListTile(
                  value: AppFeedback.soundOn(s.settings),
                  onChanged: (v) async {
                    await s.setSetting(AppFeedback.soundKey, v ? '1' : '0');
                    if (v) await AppFeedback.tone();
                  },
                  title: Text(t('Onay sesi'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(t('Kayıt kaydedilince kısa bir ses. Telefon sessizdeyse çalmaz.')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ------------------------------------------------ Bildirimler
          SectionTitle(t('Günlük iş hatırlatmaları')),
          const SizedBox(height: 6),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Column(
              children: [
                SwitchListTile(
                  value: s.notificationsOn,
                  onChanged: (v) async {
                    if (v) await Notifier.requestPermission();
                    await s.setSetting('notifications', v ? '1' : '0');
                    await s.rescheduleNotifications();
                  },
                  title: Text(t('Bildirim gönder'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(t('Saatli işler için telefona hatırlatma gelir')),
                ),
                for (final slot in ['Sabah', 'Öğle', 'Akşam']) ...[
                  const Divider(),
                  ListTile(
                    title: Text(t(slot), style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(tf('"{slot}" seçilen işler bu saatte hatırlatılır', {'slot': t(slot)})),
                    trailing: OutlinedButton.icon(
                      onPressed: () => _pickSlot(s, slot),
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(s.slotTime(slot)),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(100, 44)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(t('Telefonun pil tasarrufu bazı bildirimleri birkaç dakika geciktirebilir.'),
              style: const TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 20),
          SectionTitle(t('Yedekleme')),
          const SizedBox(height: 6),
          _BackupCard(store: s),
          const SizedBox(height: 20),
          SectionTitle(t('Yardım ve yasal')),
          const SizedBox(height: 6),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: ListTile(
              leading: const Icon(Icons.school_outlined, color: C.green),
              title: Text(t('Uygulama rehberini tekrar göster'), style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                StoreScope.read(context).setSetting('tour_done', '');
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: ListTile(
              leading: const Icon(Icons.menu_book_outlined, color: C.green),
              title: Text(t('Veri kaynakları'), style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(t('Fiyatların, hesap modellerinin ve referans değerlerin kaynağı')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DataSourcesScreen())),
            ),
          ),
          const SizedBox(height: 8),
          const LegalLinks(),
          const SizedBox(height: 20),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: C.red, side: const BorderSide(color: C.red, width: 1.5)),
            onPressed: () async {
              final ok = await confirm(
                context,
                title: t('Her şeyi sil'),
                message: t('Bütün hayvanlar, tartımlar, yem, sağlık kayıtları ve ayarlar silinecek. Bu işlem geri alınamaz.'),
                ok: t('Hepsini sil'),
                danger: true,
              );
              if (!ok || !context.mounted) return;
              await StoreScope.read(context).eraseEverything();
              if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            },
            child: Text(t('Tüm verileri sil ve baştan başla')),
          ),
          const SizedBox(height: 24),
          Text(
            'Çiftlik Pusulam $appVersion\n'
            '${t('Uygulama veteriner teşhisi koymaz, ilaç veya doz önermez. Rasyon, randıman ve kârlılık rakamları tahmindir; kesin kararlar için veteriner ve hayvan besleme uzmanına danışın.')}',
            style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// Yedeği dışa aktarma ve geri yükleme.
class _BackupCard extends StatefulWidget {
  final AppStore store;
  const _BackupCard({required this.store});

  @override
  State<_BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<_BackupCard> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    final r = await Backup.export(widget.store);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, tf(r.message, r.args));
  }

  Future<void> _restore() async {
    final (data, err) = await Backup.pick();
    if (!mounted) return;
    if (err != null) {
      showSnack(context, t(err.message));
      return;
    }
    if (data == null) return;
    final created = DateTime.tryParse(data['created']?.toString() ?? '');
    final ok = await confirm(
      context,
      title: t('Yedek geri yüklensin mi?'),
      message: tf('Yedek tarihi: {date} · {n} hayvan.\n\nTelefondaki mevcut kayıtların yerine yedektekiler yazılacak. Önce mevcut kayıtların yedeğini almanızı öneririz.',
          {'date': created == null ? '—' : fmtDate(created), 'n': Backup.animalCount(data)}),
      ok: t('Geri yükle'),
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final r = await Backup.restore(widget.store, data);
    if (!mounted) return;
    setState(() => _busy = false);
    showSnack(context, tf(r.message, r.args));
  }

  @override
  Widget build(BuildContext context) {
    final last = DateTime.tryParse(widget.store.settings['lastBackup'] ?? '');
    final days = last == null ? null : daysBetween(last, today());
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t('Kayıtlarınız bu telefonda tutulur. Telefon değişir, kaybolur veya uygulama silinirse kayıtlar da gider. Düzenli yedek alıp Google Drive\'a veya e-postanıza kaydedin.'),
            style: const TextStyle(fontSize: 13, color: C.ink2, height: 1.4),
          ),
          const SizedBox(height: 8),
          Text(
            last == null ? t('Henüz yedek alınmadı.') : tf('Son yedek: {date} ({n} gün önce)', {'date': fmtDate(last), 'n': days!}),
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: last == null || days! > 30 ? C.red : C.green),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy ? null : _export,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.cream))
                : const Icon(Icons.upload_file),
            label: Text(t('Yedek al ve paylaş')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.restore),
            label: Text(t('Yedekten geri yükle')),
          ),
        ],
      ),
    );
  }
}

/// İnternetten gelen kur ve bölge fiyatlarının durumu, elle güncelleme düğmesi.
class _OnlineCard extends StatelessWidget {
  final AppStore store;
  const _OnlineCard({required this.store});

  @override
  Widget build(BuildContext context) {
    final s = store;
    final at = s.onlineUpdatedAt == null ? null : DateTime.tryParse(s.onlineUpdatedAt!);
    final src = Online.priceSources[s.regionCode];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(at == null ? Icons.cloud_off_outlined : Icons.cloud_done_outlined, color: at == null ? C.muted : C.green),
              const SizedBox(width: 8),
              Expanded(child: Text(t('Güncel fiyat ve kur'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800))),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            at == null
                ? t('Henüz internetten güncellenmedi; uygulamadaki değerler kullanılıyor. İnternet açıkken uygulama kendisi günceller.')
                : tf('Son güncelleme: {date}. İnternet açıkken günde iki kez kendiliğinden yenilenir.', {'date': '${fmtDate(at)} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}'}),
            style: const TextStyle(fontSize: 12.5, color: C.ink2, height: 1.35),
          ),
          const SizedBox(height: 6),
          if (Region.carcass != null)
            Text('• ${tf('Karkas: {p}/kg', {'p': fmtMoneyExact(Region.carcass!)})}${src?['carcass'] == null ? '' : ' — ${src!['carcass']}'}',
                style: const TextStyle(fontSize: 12.5, color: C.muted)),
          if (Region.milk != null)
            Text('• ${tf('İnek sütü: {p}/litre', {'p': fmtMoneyExact(Region.milk!)})}${src?['milk'] == null ? '' : ' — ${src!['milk']}'}',
                style: const TextStyle(fontSize: 12.5, color: C.muted)),
          Text('• ${tf('Döviz kuru: {src}, {date}', {'src': t('Avrupa Merkez Bankası'), 'date': fmtIsoDate(Online.fxDate)})}',
              style: const TextStyle(fontSize: 12.5, color: C.muted)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: s.refreshing
                ? null
                : () async {
                    final ok = await s.refreshOnline(force: true);
                    if (context.mounted) {
                      showSnack(context, ok ? t('Fiyatlar ve kur güncellendi.') : t('İnternete bağlanılamadı. Kayıtlı değerler kullanılmaya devam ediyor.'));
                    }
                  },
            icon: s.refreshing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.refresh),
            label: Text(t('Şimdi güncelle')),
          ),
        ],
      ),
    );
  }
}

/// Bölge seçimi: bayrak yerine ülke kodu, ülke adı ve para birimi.
class RegionPicker extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const RegionPicker({super.key, required this.selected, required this.onSelect});

  /// Ülke kodundan bayrak (🇹🇷): iki harf, Unicode bölgesel gösterge harflerine çevrilir.
  static String flag(String code) => String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));

  static String _langName(String lang) => switch (lang) {
        'tr' => 'Türkçe',
        'de' => 'Deutsch',
        'es' => 'Español',
        'pt' => 'Português',
        _ => 'English',
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final r in Region.all)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: r.code == selected ? C.leafBg : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: r.code == selected ? C.green : C.border, width: r.code == selected ? 2 : 1),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelect(r.code),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Text(flag(r.code), style: const TextStyle(fontSize: 30)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                            Text('${_langName(r.lang)} · ${r.currency} ${r.currencyCode}', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                          ],
                        ),
                      ),
                      if (r.code == selected) const Icon(Icons.check_circle, color: C.green),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
