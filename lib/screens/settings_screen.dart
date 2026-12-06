import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
import '../logic/notifications.dart';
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
    _price = TextEditingController(text: s.defaultCarcassPrice.round().toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Field(
            label: 'Adınız',
            controller: _name,
            action: TextInputAction.done,
            onChanged: (v) => s.setSetting('farmerName', v.trim()),
          ),
          const SizedBox(height: 16),
          const Text('İşletme türü', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: s.farmType,
            isExpanded: true,
            items: [for (final t in FarmType.all) DropdownMenuItem(value: t, child: Text(FarmType.label(t)))],
            onChanged: (v) {
              if (v != null) s.setSetting('farmType', v);
            },
          ),
          const SizedBox(height: 16),
          Field(
            label: 'Varsayılan karkas satış fiyatı (₺/kg)',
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
                  title: const Text('Büyük yazı', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Tüm yazıları biraz büyütür'),
                ),
                const Divider(),
                SwitchListTile(
                  value: s.advancedMode,
                  onChanged: (v) => s.setSetting('advanced', v ? '1' : '0'),
                  title: const Text('Gelişmiş mod', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Kesim hesabı, yıllık yem planı ve kârlılık ana ekranda görünür'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionTitle('Günlük iş hatırlatmaları'),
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
                  title: const Text('Bildirim gönder', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Saatli işler için telefona hatırlatma gelir'),
                ),
                for (final slot in ['Sabah', 'Öğle', 'Akşam']) ...[
                  const Divider(),
                  ListTile(
                    title: Text(slot, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('"$slot" seçilen işler bu saatte hatırlatılır'),
                    trailing: OutlinedButton.icon(
                      onPressed: () async {
                        final cur = s.slotTime(slot).split(':');
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(hour: int.tryParse(cur[0]) ?? 7, minute: cur.length > 1 ? int.tryParse(cur[1]) ?? 0 : 0),
                          builder: (ctx, child) => MediaQuery(data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
                        );
                        if (picked != null) {
                          await s.setSlotTime(slot, '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                        }
                      },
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
          const Text('Telefonun pil tasarrufu bazı bildirimleri birkaç dakika geciktirebilir.', style: TextStyle(fontSize: 12, color: C.muted)),
          const SizedBox(height: 20),
          const InfoBanner(
            'Bütün kayıtlarınız bu telefonda tutulur, internet gerekmez. '
            'Telefon değiştirirseniz veya uygulamayı silerseniz kayıtlar da silinir; bulut yedekleme sonraki sürümde gelecek.',
            kind: BannerKind.info,
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: C.red, side: const BorderSide(color: C.red, width: 1.5)),
            onPressed: () async {
              final ok = await confirm(
                context,
                title: 'Her şeyi sil',
                message: 'Bütün hayvanlar, tartımlar, yem, sağlık kayıtları ve ayarlar silinecek. Bu işlem geri alınamaz.',
                ok: 'Hepsini sil',
                danger: true,
              );
              if (!ok || !context.mounted) return;
              await StoreScope.read(context).eraseEverything();
              if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            },
            child: const Text('Tüm verileri sil ve baştan başla'),
          ),
          const SizedBox(height: 24),
          const Text(
            'Çiftlik Pusulam 0.1 (deneme sürümü)\n'
            'Uygulama veteriner teşhisi koymaz, ilaç veya doz önermez. Rasyon, randıman ve kârlılık rakamları tahmindir; '
            'kesin kararlar için veteriner ve hayvan besleme uzmanına danışın.',
            style: TextStyle(fontSize: 12.5, color: C.muted, height: 1.45),
          ),
        ],
      ),
    );
  }
}
