import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// İlk açılış: ad, işletme türü, örnek veriyle mi boş mu başlanacağı.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _name = TextEditingController();
  String _type = FarmType.besi;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start(bool demo) async {
    setState(() => _busy = true);
    await StoreScope.read(context).completeOnboarding(name: _name.text.trim(), type: _type, demo: demo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: C.green,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Row(
                      children: [
                        AppIcon(Ic.compass, size: 36, color: C.cream),
                        SizedBox(width: 10),
                        Text('Çiftlik Pusulam', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: C.cream)),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
                    child: Text('Hayvanlarınız, yeminiz ve kazancınız tek yerde.',
                        style: TextStyle(fontSize: 15, color: C.mint)),
                  ),
                  SizedBox(height: 110, width: double.infinity, child: SvgPicture.string(farmLandscapeSvg, fit: BoxFit.cover)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Field(label: 'Adınız (isteğe bağlı)', controller: _name, hint: 'Örn. Mehmet', action: TextInputAction.done),
                  const SizedBox(height: 18),
                  const Text('Ne yapıyorsunuz?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Menüleri işinize göre düzenleriz. Sonra değiştirebilirsiniz.',
                      style: TextStyle(fontSize: 13, color: C.muted)),
                  const SizedBox(height: 10),
                  for (final t in FarmType.all)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        borderColor: _type == t ? C.green : C.border,
                        borderWidth: 2,
                        color: _type == t ? C.leafBg : Colors.white,
                        onTap: () => setState(() => _type = t),
                        child: Row(
                          children: [
                            AppIcon(
                              t == FarmType.koyun ? Ic.sheep : (t == FarmType.keci ? Ic.goat : Ic.cow),
                              size: 30,
                              color: C.green,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(FarmType.label(t), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700))),
                            if (_type == t) const Icon(Icons.check_circle, color: C.green),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : () => _start(false),
                    child: const Text('Boş başla (kendi hayvanlarım)'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _busy ? null : () => _start(true),
                    child: const Text('Örnek verilerle dene'),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Bütün kayıtlar telefonunuzda tutulur; internet gerekmez. Örnek veriler Ayarlar\'dan silinebilir.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: C.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
