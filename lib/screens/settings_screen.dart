import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../logic/format.dart';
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
