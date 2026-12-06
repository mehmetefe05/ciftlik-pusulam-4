import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/i18n.dart';
import '../logic/notifications.dart';
import '../logic/region.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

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

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t('Ayarlar'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          // ------------------------------------------------ Bölge ve dil
          SectionTitle(t('Bölge ve dil')),
          const SizedBox(height: 6),
          RegionPicker(
            selected: s.regionCode,
            onSelect: (code) async {
              await s.setSetting('region', code);
              // Para birimi değişince varsayılan fiyat alanını tazele
              final p = s.defaultCarcassPrice;
              _price.text = p > 0 ? fmtInput(p, decimals: 2) : '';
            },
          ),
          const SizedBox(height: 6),
          Text(t('Bölge seçilince dil, para birimi, sayı ve tarih biçimi değişir.'), style: const TextStyle(fontSize: 12.5, color: C.muted)),
          if (partialTranslation) ...[
            const SizedBox(height: 8),
            InfoBanner(
              t('Çeviri devam ediyor: şimdilik ana ekran, Hayvanlarım ve Ayarlar çevrildi; diğer ekranlar Türkçe görünebilir.'),
              kind: BannerKind.info,
            ),
          ],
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
              if (n != null && n > 0) s.setSetting('carcassPrice', n.toString());
            },
          ),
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
                  value: s.advancedMode,
                  onChanged: (v) => s.setSetting('advanced', v ? '1' : '0'),
                  title: Text(t('Gelişmiş mod'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(t('Kesim hesabı, yıllık yem planı ve kârlılık ana ekranda görünür')),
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
          InfoBanner(
            t('Bütün kayıtlarınız bu telefonda tutulur, internet gerekmez. Telefon değiştirirseniz veya uygulamayı silerseniz kayıtlar da silinir; bulut yedekleme sonraki sürümde gelecek.'),
            kind: BannerKind.info,
          ),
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
            'Çiftlik Pusulam 0.3\n'
            '${t('Uygulama veteriner teşhisi koymaz, ilaç veya doz önermez. Rasyon, randıman ve kârlılık rakamları tahmindir; kesin kararlar için veteriner ve hayvan besleme uzmanına danışın.')}',
            style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.45),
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

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final r in Region.all)
          ChoiceChip(
            avatar: CircleAvatar(
              backgroundColor: r.code == selected ? C.green : C.sand,
              child: Text(r.code, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: r.code == selected ? C.cream : C.ink2)),
            ),
            label: Text('${r.name} · ${r.currency}'),
            selected: r.code == selected,
            showCheckmark: false,
            selectedColor: C.leafBg,
            backgroundColor: Colors.white,
            side: BorderSide(color: r.code == selected ? C.green : C.border, width: 1.5),
            labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: C.ink),
            onSelected: (_) => onSelect(r.code),
          ),
      ],
    );
  }
}
