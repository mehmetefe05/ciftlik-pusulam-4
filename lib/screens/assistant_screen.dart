// Asistan sekmesi: soru-cevap ekranı. Cevaplar lib/logic/assistant.dart'tan, internetsiz.
import 'package:flutter/material.dart';

import '../data/store.dart';
import '../logic/assistant.dart';
import '../platform/speech.dart';
import '../ui/icons.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'animal_detail_screen.dart';
import 'animals_screen.dart';
import 'cloud_screen.dart';
import 'data_sources_screen.dart';
import 'feed_screen.dart';
import 'health_screen.dart';
import 'milk_screen.dart';
import 'premium_screen.dart';
import 'profit_screen.dart';
import 'quick_entry.dart';
import 'repro_screen.dart';
import 'settings_screen.dart';
import 'slaughter_screen.dart';
import 'tools_screen.dart';
import 'voice_entry.dart';
import 'weight_screen.dart';

class _Msg {
  final bool mine;
  final String text;
  final List<AssistantAction> actions;
  final List<String> suggestions;
  const _Msg(this.mine, this.text, {this.actions = const [], this.suggestions = const []});
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[
    const _Msg(false, 'Merhaba! Çiftliğinizle ilgili sorun; cevabı telefonunuzdaki kayıtlardan hesaplarım. İnternet gerekmez.',
        suggestions: assistantStarters),
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _ask(String q) {
    final text = q.trim();
    if (text.isEmpty) return;
    final a = answerQuestion(StoreScope.read(context), text);
    setState(() {
      _msgs.add(_Msg(true, text));
      _msgs.add(_Msg(false, a.text, actions: a.actions, suggestions: a.suggestions));
      _input.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _listen() async {
    try {
      final heard = await Speech.listen(prompt: 'Sorunuzu söyleyin');
      if (heard != null && heard.isNotEmpty && mounted) _ask(heard.first);
    } on SpeechUnavailable {
      if (mounted) showSnack(context, 'Bu cihazda konuşma tanıma yok. Sorunuzu yazabilirsiniz.');
    }
  }

  void _open(AssistantAction a) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    switch (a.target) {
      case AssistantTarget.animals:
        push(const AnimalsScreen());
      case AssistantTarget.animal:
        push(AnimalDetailScreen(animalId: a.id!));
      case AssistantTarget.feed:
      case AssistantTarget.ration:
        push(const FeedScreen());
      case AssistantTarget.slaughter:
        push(const SlaughterScreen());
      case AssistantTarget.profit:
        push(const ProfitScreen());
      case AssistantTarget.health:
        push(const HealthScreen());
      case AssistantTarget.repro:
        push(const ReproHerdScreen());
      case AssistantTarget.milk:
        push(const MilkScreen());
      case AssistantTarget.weight:
        push(const WeightScreen());
      case AssistantTarget.settings:
      case AssistantTarget.backup:
        push(const SettingsScreen());
      case AssistantTarget.cloud:
        push(const CloudScreen());
      case AssistantTarget.premium:
        push(const PremiumScreen());
      case AssistantTarget.import:
        push(const ImportScreen());
      case AssistantTarget.quickEntry:
        showQuickEntry(context);
      case AssistantTarget.voice:
        startVoiceEntry(context);
      case AssistantTarget.dataSources:
        push(const DataSourcesScreen());
    }
  }

  Widget _bubble(_Msg m, bool last) {
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: m.mine ? C.green : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(m.mine ? 18 : 4),
          bottomRight: Radius.circular(m.mine ? 4 : 18),
        ),
        border: m.mine ? null : Border.all(color: C.border),
      ),
      child: Text(m.text, style: TextStyle(fontSize: 15, height: 1.35, color: m.mine ? Colors.white : C.ink, fontWeight: FontWeight.w500)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          bubble,
          if (m.actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final a in m.actions)
                    FilledButton.tonalIcon(
                      onPressed: () => _open(a),
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(a.label),
                    ),
                ],
              ),
            ),
          if (last && m.suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (final q in m.suggestions) ActionChip(label: Text(q), onPressed: () => _ask(q))],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Asistan'),
            Text('İnternetsiz · kayıtlarınızdan cevaplar', style: TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              itemCount: _msgs.length,
              itemBuilder: (_, i) => _bubble(_msgs[i], i == _msgs.length - 1),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.border))),
              child: Row(
                children: [
                  if (voiceEntryAvailable)
                    IconButton(
                      tooltip: 'Sesle sor',
                      onPressed: _listen,
                      icon: const AppIcon(Ic.mic, size: 24, color: C.green),
                    ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(hintText: 'Sorunuzu yazın…', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: 'Gönder',
                    onPressed: () => _ask(_input.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
