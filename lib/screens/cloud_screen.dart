// Ortak hesap: giriş, çiftliği paylaşma, davet kodu, kişiler ve yetkiler, eşitleme durumu.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../cloud/cloud.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/monetization_config.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'premium_screen.dart';

String roleLabel(String r) => switch (r) {
      FarmRole.owner => t('Sahip'),
      FarmRole.editor => t('Kayıt girebilir'),
      _ => t('Sadece görüntüler'),
    };

String roleHint(String r) => switch (r) {
      FarmRole.owner => t('Her şeyi yapar, kişileri ve yetkileri yönetir.'),
      FarmRole.editor => t('Hayvan, tartım, yemleme, süt, sağlık kaydı girer ve düzenler.'),
      _ => t('Bütün kayıtları görür, değiştiremez.'),
    };

class CloudScreen extends StatefulWidget {
  const CloudScreen({super.key});

  @override
  State<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends State<CloudScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _farmName = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _msg;
  List<FarmMember>? _members;

  CloudService get c => CloudService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await c.init(StoreScope.read(context));
      if (mounted) _loadMembers();
    });
  }

  @override
  void dispose() {
    for (final x in [_email, _pass, _name, _code, _farmName]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _loadMembers() async {
    if (!c.inFarm || c.user == null) return;
    try {
      final m = await c.members();
      if (mounted) setState(() => _members = m);
    } catch (_) {}
  }

  Future<void> _run(Future<String?> Function() job, {String? ok}) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final err = await job();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = err;
    });
    if (err == null && ok != null) showSnack(context, ok);
    _loadMembers();
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(t('Ortak hesap'))),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
          children: [
            if (!c.ready && c.initError == null) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
            if (c.initError != null) InfoBanner(t(c.initError!), kind: BannerKind.error),
            if (c.ready) ...[
              if (c.removed) ...[
                InfoBanner(t('Çiftliğin sahibi sizi ortak çiftlikten çıkardı. Telefonunuzdaki kayıtlar duruyor ama artık eşitlenmiyor.')),
                const SizedBox(height: 12),
              ],
              if (c.user == null) ..._signIn() else ...[
                _account(),
                const SizedBox(height: 14),
                if (!c.inFarm) ..._noFarm(s) else ..._farm(),
              ],
              if (_msg != null) ...[const SizedBox(height: 12), InfoBanner(t(_msg!), kind: BannerKind.error)],
            ],
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ Giriş
  List<Widget> _signIn() => [
        Text(t('Çiftliğinizi ortağınız, çobanınız veya veterinerinizle paylaşın. Herkes kendi telefonundan görür; kimin kayıt girebileceğini siz belirlersiniz. Kayıtlar bulutta da saklanır.'),
            style: const TextStyle(fontSize: 14, color: C.ink2, height: 1.4)),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : () => _run(c.signInGoogle),
          icon: const Icon(Icons.account_circle_outlined),
          label: Text(t('Google ile giriş yap')),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
        ),
        const SizedBox(height: 18),
        Row(children: [
          const Expanded(child: Divider()),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text(t('veya e-posta ile'), style: const TextStyle(color: C.muted))),
          const Expanded(child: Divider()),
        ]),
        const SizedBox(height: 12),
        if (_register) ...[Field(label: t('Adınız'), controller: _name), const SizedBox(height: 10)],
        Field(label: t('E-posta'), controller: _email),
        const SizedBox(height: 10),
        Text(t('Şifre'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        TextField(controller: _pass, obscureText: true, style: const TextStyle(fontSize: 17), decoration: const InputDecoration()),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _busy
              ? null
              : () => _run(() => _register ? c.registerEmail(_email.text, _pass.text, _name.text) : c.signInEmail(_email.text, _pass.text)),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: Text(_register ? t('Hesap oluştur') : t('Giriş yap')),
        ),
        Row(
          children: [
            TextButton(
              onPressed: () => setState(() => _register = !_register),
              child: Text(_register ? t('Hesabım var, giriş yap') : t('Hesabım yok, oluştur')),
            ),
            const Spacer(),
            if (!_register)
              TextButton(
                onPressed: _busy || _email.text.trim().isEmpty
                    ? null
                    : () => _run(() => c.resetPassword(_email.text), ok: t('Şifre sıfırlama bağlantısı e-postanıza gönderildi.')),
                child: Text(t('Şifremi unuttum')),
              ),
          ],
        ),
      ];

  Widget _account() => AppCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.account_circle, color: C.green, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.displayName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  if (c.user?.email != null && c.user!.email != c.displayName)
                    Text(c.user!.email!, style: const TextStyle(fontSize: 12.5, color: C.muted)),
                ],
              ),
            ),
            TextButton(onPressed: _busy ? null : () => c.signOut(), child: Text(t('Çıkış'))),
          ],
        ),
      );

  // ------------------------------------------------------------ Çiftlik yok
  List<Widget> _noFarm(AppStore s) {
    if (_farmName.text.isEmpty) _farmName.text = s.farmerName.isEmpty ? t('Çiftliğim') : s.farmerName;
    return [
      SectionTitle(t('Bu telefondaki çiftliği paylaş')),
      Text(t('Siz çiftliğin sahibi olursunuz. Bütün kayıtlarınız buluta yüklenir; sonra davet koduyla kişi eklersiniz.'),
          style: const TextStyle(fontSize: 13, color: C.muted)),
      const SizedBox(height: 8),
      Field(label: t('Çiftlik adı'), controller: _farmName),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: _busy
            ? null
            : () async {
                if (!await ensureFeature(context, PremiumFeature.share) || !mounted) return;
                await _run(() => c.createFarm(_farmName.text.trim().isEmpty ? t('Çiftliğim') : _farmName.text.trim()),
                    ok: t('Çiftlik paylaşıma açıldı; kayıtlar yükleniyor.'));
              },
        icon: const Icon(Icons.cloud_upload_outlined),
        label: Text(t('Çiftliği paylaşıma aç')),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
      const SizedBox(height: 22),
      SectionTitle(t('Davet koduyla katıl')),
      Text(t('Size verilen 6 haneli kodu yazın.'), style: const TextStyle(fontSize: 13, color: C.muted)),
      const SizedBox(height: 8),
      Field(label: t('Davet kodu'), controller: _code, upper: true),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _busy ? null : _join,
        icon: const Icon(Icons.group_add_outlined),
        label: Text(t('Çiftliğe katıl')),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      ),
    ];
  }

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final (name, role, err) = await c.checkInvite(_code.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _msg = err);
      return;
    }
    final ok = await confirm(
      context,
      title: tf('"{farm}" çiftliğine katıl', {'farm': name ?? ''}),
      message: tf('Yetkiniz: {role}. Bu telefondaki mevcut çiftlik kayıtları silinecek ve ortak çiftliğin kayıtları indirilecek. Gerekirse önce Ayarlar › Yedekleme ile yedek alın.',
          {'role': roleLabel(role ?? '')}),
      ok: t('Katıl'),
      danger: true,
    );
    if (!ok) return;
    await _run(() => c.joinFarm(_code.text), ok: t('Çiftliğe katıldınız; kayıtlar iniyor.'));
  }

  // ------------------------------------------------------------ Çiftlikte
  List<Widget> _farm() {
    return [
      AppCard(
        color: C.leafBg,
        borderColor: C.leafBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cloud_done_outlined, color: C.green),
                const SizedBox(width: 8),
                Expanded(child: Text(c.farmName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                Pill(roleLabel(c.role)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              c.syncing
                  ? t('Eşitleniyor…')
                  : c.pending > 0
                      ? tf('{n} değişiklik yüklenmeyi bekliyor', {'n': c.pending})
                      : c.lastSync == null
                          ? t('Eşitleme bekleniyor')
                          : tf('Son eşitleme: {t}', {'t': '${c.lastSync!.hour.toString().padLeft(2, '0')}:${c.lastSync!.minute.toString().padLeft(2, '0')}'}),
              style: const TextStyle(fontSize: 13, color: C.ink2),
            ),
            if (c.error != null) Text(t(c.error!), style: const TextStyle(fontSize: 12.5, color: C.red)),
            if (!c.canWrite) Text(t('Sadece görüntüleme yetkiniz var; kayıt değiştiremezsiniz.'), style: const TextStyle(fontSize: 12.5, color: C.warnInk)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(onPressed: c.syncing ? null : c.syncNow, icon: const Icon(Icons.sync), label: Text(t('Şimdi eşitle'))),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (c.isOwner) ...[
        SectionTitle(t('Kişi davet et')),
        Text(t('Yetkiyi seçin, kodu oluşturup kişiye gönderin. Kişi uygulamada Ayarlar › Ortak hesap › Davet koduyla katıl.'),
            style: const TextStyle(fontSize: 13, color: C.muted)),
        const SizedBox(height: 8),
        for (final r in [FarmRole.editor, FarmRole.viewer])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: _busy ? null : () => _invite(r),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56), alignment: Alignment.centerLeft),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tf('Davet kodu: {role}', {'role': roleLabel(r)}), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(roleHint(r), style: const TextStyle(fontSize: 12, color: C.muted, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
      ],
      SectionTitle(t('Kişiler'), trailing: IconButton(onPressed: _loadMembers, icon: const Icon(Icons.refresh), tooltip: t('Yenile'))),
      if (_members == null)
        const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
      else
        for (final m in _members!) _memberRow(m),
      const SizedBox(height: 14),
      AppCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          leading: const Icon(Icons.group_add_outlined, color: C.green),
          title: Text(t('Davet koduyla başka çiftliğe katıl'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          children: [
            Text(t('Katılırsanız bu telefon şimdiki çiftlikten ayrılır; kayıtların yerine yeni çiftliğin kayıtları iner.'),
                style: const TextStyle(fontSize: 12.5, color: C.muted)),
            const SizedBox(height: 8),
            Field(label: t('Davet kodu'), controller: _code, upper: true),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _join,
              icon: const Icon(Icons.login),
              label: Text(t('Çiftliğe katıl')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: _busy
            ? null
            : () async {
                final ok = await confirm(
                  context,
                  title: c.isOwner ? t('Paylaşımı kapat') : t('Çiftlikten ayrıl'),
                  message: c.isOwner
                      ? t('Bu telefon artık eşitlenmez. Diğer kişiler son eşitlenen kayıtları görmeye devam eder. Kayıtlarınız telefonda kalır.')
                      : t('Bu telefon ortak çiftlikten ayrılır ve artık eşitlenmez. İnen kayıtlar telefonda kalır.'),
                  ok: t('Evet'),
                  danger: true,
                );
                if (ok) await c.leaveFarm();
              },
        icon: const Icon(Icons.logout),
        label: Text(c.isOwner ? t('Paylaşımı kapat') : t('Çiftlikten ayrıl')),
        style: OutlinedButton.styleFrom(foregroundColor: C.red, minimumSize: const Size.fromHeight(48)),
      ),
    ];
  }

  Future<void> _invite(String role) async {
    setState(() => _busy = true);
    final (code, err) = await c.createInvite(role);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = err;
    });
    if (code == null) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Davet kodu')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(code, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 4, color: C.green)),
            const SizedBox(height: 8),
            Text(tf('Yetki: {role}', {'role': roleLabel(role)}), style: const TextStyle(color: C.muted)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: code));
              Navigator.pop(ctx);
            },
            child: Text(t('Kopyala')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              SharePlus.instance.share(ShareParams(
                  text: tf('Çiftlik Pusulam\'da "{farm}" çiftliğine katılmak için: Ayarlar › Ortak hesap › Davet koduyla katıl. Kod: {code}',
                      {'farm': c.farmName, 'code': code})));
            },
            child: Text(t('Paylaş')),
          ),
        ],
      ),
    );
  }

  Widget _memberRow(FarmMember m) {
    final me = m.uid == c.user?.uid;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name.isNotEmpty ? m.name : (m.email.isNotEmpty ? m.email : t('İsimsiz')),
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                  Text('${roleLabel(m.role)}${me ? ' · ${t('siz')}' : ''}', style: const TextStyle(fontSize: 12.5, color: C.muted)),
                ],
              ),
            ),
            if (c.isOwner && m.role != FarmRole.owner)
              PopupMenuButton<String>(
                tooltip: t('Yetkiyi değiştir'),
                onSelected: (v) async {
                  if (v == 'remove') {
                    final ok = await confirm(context, title: t('Kişiyi çıkar'), message: t('Bu kişi artık çiftliği göremez.'), ok: t('Çıkar'), danger: true);
                    if (ok) await _run(() => c.removeMember(m.uid));
                  } else {
                    await _run(() => c.setMemberRole(m.uid, v));
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: FarmRole.editor, child: Text(roleLabel(FarmRole.editor))),
                  PopupMenuItem(value: FarmRole.viewer, child: Text(roleLabel(FarmRole.viewer))),
                  PopupMenuItem(value: 'remove', child: Text(t('Çiftlikten çıkar'), style: const TextStyle(color: C.red))),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Ayarlar'daki giriş kartı.
class CloudCard extends StatelessWidget {
  const CloudCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final inFarm = (s.settings['farm_id'] ?? '').isNotEmpty;
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CloudScreen())),
      child: Row(
        children: [
          Icon(inFarm ? Icons.cloud_done_outlined : Icons.group_outlined, color: C.green, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inFarm ? (s.settings['farm_name'] ?? t('Ortak çiftlik')) : t('Çiftliği paylaş'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                Text(
                  inFarm
                      ? tf('Ortak çiftlik · {role}', {'role': roleLabel(s.settings['farm_role'] ?? '')})
                      : t('Ortağınız, çobanınız veya veterinerinizle aynı çiftliği görün'),
                  style: const TextStyle(fontSize: 12.5, color: C.muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: C.muted),
        ],
      ),
    );
  }
}
