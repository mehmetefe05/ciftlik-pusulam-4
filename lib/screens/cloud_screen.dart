// Ortak hesap: Google ile giriş, çiftliği ad + şifre ile paylaşma veya katılma, kişiler, eşitleme durumu.
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../cloud/cloud.dart';
import '../data/store.dart';
import '../logic/i18n.dart';
import '../logic/monetization_config.dart';
import '../logic/region.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';
import 'premium_screen.dart';
import 'terms_screen.dart';

String roleLabel(String r) => r == FarmRole.owner ? t('Sahip') : (r == FarmRole.pending ? t('Onay bekliyor') : t('Üye'));

class CloudScreen extends StatefulWidget {
  const CloudScreen({super.key});

  @override
  State<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends State<CloudScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _emailOpen = false;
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
    for (final x in [_email, _pass, _name]) {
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
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: Text(t('Ortak hesap'))),
        body: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
              children: [
                if (!c.ready && c.initError == null)
                  const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
                if (c.initError != null) InfoBanner(t(c.initError!), kind: BannerKind.error),
                if (c.ready && !c.inFarm && !cloudAllowedIn(Region.current.code)) ...[
                  InfoBanner(
                    t('Ortak hesap bu bölgede henüz kullanılamıyor. Kayıtlarınız yalnızca bu telefonda tutulur; Ayarlar › Yedekleme ile yedek alabilirsiniz.'),
                    kind: BannerKind.info,
                  ),
                  if (c.user != null) ...[const SizedBox(height: 12), _step(1, t('Hesabınız'), true, _account())],
                ] else if (c.ready) ...[
                  if (c.rejected) ...[
                    InfoBanner(t('Çiftliğin sahibi katılma isteğinizi onaylamadı.'), kind: BannerKind.warn),
                    const SizedBox(height: 12),
                  ],
                  if (c.removed) ...[
                    InfoBanner(t('Çiftliğin sahibi sizi ortak çiftlikten çıkardı. Telefonunuzdaki kayıtlar duruyor ama artık eşitlenmiyor.')),
                    const SizedBox(height: 12),
                  ],
                  if (!c.inFarm) _intro(),
                  _step(1, t('Hesabınız'), c.user != null, c.user == null ? _signIn() : _account()),
                  if (c.user != null && !c.inFarm && c.pendingFarmId != null) _pendingCard(),
                  if (c.user != null && !c.inFarm && c.pendingFarmId == null) ...[
                    _step(2, t('Çiftliğinizi paylaşın'), false, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const PremiumLock(PremiumFeature.share),
                      const SizedBox(height: 6),
                      _ShareForm(busy: _busy, onSubmit: _create),
                    ])),
                    _orDivider(),
                    _step(2, t('Ya da bir çiftliğe katılın'), false, _JoinForm(busy: _busy, onSubmit: _join)),
                  ],
                  if (c.user != null && c.inFarm) ..._farm(),
                  if (_msg != null) ...[const SizedBox(height: 12), InfoBanner(t(_msg!), kind: BannerKind.error)],
                ],
              ],
            ),
            if (_busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 3)),
          ],
        ),
      ),
    );
  }

  Widget _intro() => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('Çiftliğinizi ortağınız, çobanınız veya veterinerinizle paylaşın. Herkes kendi telefonundan aynı kayıtları görür ve kayıt girer; kayıtlar bulutta da saklanır. İnternet yokken çalışmaya devam edersiniz, bağlantı gelince eşitlenir.'),
              style: const TextStyle(fontSize: 14, color: C.ink2, height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              t('Ortak hesabı açınca adınız, e-postanız ve çiftlik kayıtlarınız Google Firebase\'in Avrupa\'daki sunucularında saklanır. Hesabınızı istediğiniz an silebilirsiniz.'),
              style: const TextStyle(fontSize: 12.5, color: C.muted, height: 1.35),
            ),
            TextButton(
              onPressed: () => openLink(context, privacyUrl()),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: Text(t('Gizlilik politikası ve aydınlatma metni')),
            ),
          ],
        ),
      );

  Widget _step(int n, String title, bool done, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: done ? C.green : C.sand,
                    child: done
                        ? const Icon(Icons.check, size: 16, color: C.cream)
                        : Text('$n', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: C.ink2)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                ],
              ),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      );

  Widget _orDivider() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          const Expanded(child: Divider()),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text(t('veya'), style: const TextStyle(color: C.muted))),
          const Expanded(child: Divider()),
        ]),
      );

  // ------------------------------------------------------------ Giriş
  Widget _signIn() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(c.signInGoogle),
            icon: const Icon(Icons.account_circle_outlined),
            label: Text(t('Google ile giriş yap')),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => setState(() => _emailOpen = !_emailOpen),
            child: Text(_emailOpen ? t('E-posta ile girişi gizle') : t('Google hesabım yok, e-posta ile gir')),
          ),
          if (_emailOpen) ...[
            if (_register) ...[Field(label: t('Adınız'), controller: _name), const SizedBox(height: 10)],
            Field(label: t('E-posta'), controller: _email),
            const SizedBox(height: 10),
            _PasswordField(label: t('Şifre'), controller: _pass),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _run(() => _register ? c.registerEmail(_email.text, _pass.text, _name.text) : c.signInEmail(_email.text, _pass.text)),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: Text(_register ? t('Hesap oluştur') : t('Giriş yap')),
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => setState(() => _register = !_register),
                  child: Text(_register ? t('Hesabım var, giriş yap') : t('Hesabım yok, oluştur')),
                ),
                if (!_register)
                  TextButton(
                    onPressed: _busy || _email.text.trim().isEmpty
                        ? null
                        : () => _run(() => c.resetPassword(_email.text), ok: t('Şifre sıfırlama bağlantısı e-postanıza gönderildi.')),
                    child: Text(t('Şifremi unuttum')),
                  ),
              ],
            ),
          ],
        ],
      );

  Widget _account() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _accountRow(),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _busy ? null : _deleteAccount,
              icon: const Icon(Icons.delete_forever_outlined, size: 18),
              label: Text(t('Hesabımı ve buluttaki verilerimi sil')),
              style: TextButton.styleFrom(foregroundColor: C.red, padding: EdgeInsets.zero),
            ),
          ),
        ],
      );

  Future<void> _deleteAccount() async {
    final owner = c.inFarm && c.isOwner;
    final ok = await confirm(
      context,
      title: t('Hesabı sil'),
      message: [
        owner
            ? tf('"{farm}" çiftliğinin buluttaki bütün kayıtları, üyelikleri, adı ve şifresi kalıcı olarak silinir. Diğer kişiler artık eşitleme yapamaz.', {'farm': c.farmName})
            : (c.inFarm ? t('Ortak çiftlikteki üyeliğiniz silinir.') : ''),
        t('Giriş hesabınız silinir. Bu işlem geri alınamaz.'),
        t('Bu telefondaki kayıtlar silinmez; onları da silmek isterseniz uygulamayı kaldırabilirsiniz.'),
      ].where((e) => e.isNotEmpty).join('\n\n'),
      ok: t('Kalıcı olarak sil'),
      danger: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _msg = null;
    });
    var err = await c.deleteAccount();
    if (err == 'yeniden-giris' && mounted) {
      // Güvenlik için yakın zamanda giriş gerekiyor: Google ile yeniden doğrula ve tekrar dene.
      final again = await confirm(context,
          title: t('Kimliğinizi doğrulayın'),
          message: t('Güvenlik için hesabı silmeden önce yeniden giriş yapmanız gerekiyor.'),
          ok: t('Giriş yap ve sil'));
      if (again) {
        final e2 = c.user?.providerData.any((p) => p.providerId == 'google.com') == true ? await c.signInGoogle() : t('Çıkış yapıp e-posta ve şifrenizle tekrar giriş yapın, sonra yeniden deneyin.');
        err = e2 ?? await c.deleteAccount();
        if (err == 'yeniden-giris') err = t('Hesap silinemedi. Çıkış yapıp tekrar giriş yapın ve yeniden deneyin.');
      } else {
        err = null;
      }
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = err;
    });
    if (err == null && c.user == null) showSnack(context, t('Hesabınız ve buluttaki verileriniz silindi.'));
  }

  Widget _pendingCard() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          color: C.warnBg,
          borderColor: C.warnBorder,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(tf('"{farm}" sahibinin onayı bekleniyor', {'farm': c.pendingFarmName}),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.warnInk)),
                ),
              ]),
              const SizedBox(height: 6),
              Text(
                t('İsteğiniz gönderildi. Çiftliğin sahibi kendi telefonunda Ayarlar › Ortak hesap ekranından onaylayınca kayıtlar bu telefona iner. Onaylanana kadar bu telefondaki kayıtlarınız olduğu gibi kalır.'),
                style: const TextStyle(fontSize: 13, color: C.warnInk, height: 1.35),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: _busy ? null : () => _run(() async {
                  await c.cancelJoin();
                  return null;
                }), child: Text(t('İsteği geri çek'))),
              ),
            ],
          ),
        ),
      );

  Widget _accountRow() => Row(
        children: [
          const Icon(Icons.account_circle, color: C.green, size: 34),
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
          if (!c.inFarm) TextButton(onPressed: _busy ? null : () => c.signOut(), child: Text(t('Çıkış'))),
        ],
      );

  // ------------------------------------------------------------ Paylaş / katıl
  Future<void> _create(String name, String pass) async {
    if (!await ensureFeature(context, PremiumFeature.share) || !mounted) return;
    await _run(() => c.createFarm(name, pass), ok: t('Çiftlik paylaşıma açıldı; kayıtlar yükleniyor.'));
  }

  Future<void> _join(String name, String pass) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    final err = await c.checkFarm(name, pass);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _msg = err);
      return;
    }
    final ok = await confirm(
      context,
      title: tf('"{farm}" çiftliğine katıl', {'farm': name.trim()}),
      message: c.inFarm
          ? t('Bu telefon şimdiki çiftlikten ayrılacak; telefondaki kayıtlar silinip yeni çiftliğin kayıtları indirilecek. Gerekirse önce Ayarlar › Yedekleme ile yedek alın.')
          : t('Çiftliğin sahibi onaylayınca bu telefondaki mevcut çiftlik kayıtları silinecek ve ortak çiftliğin kayıtları indirilecek. Gerekirse önce Ayarlar › Yedekleme ile yedek alın.'),
      ok: t('İstek gönder'),
      danger: true,
    );
    if (!ok) return;
    await _run(() => c.joinFarm(name, pass), ok: t('Katılma isteği gönderildi; sahibin onayı bekleniyor.'));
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
            Row(
              children: [
                if (c.syncing) const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                if (c.syncing) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    c.syncing
                        ? t('Eşitleniyor…')
                        : c.pending > 0
                            ? tf('{n} değişiklik yüklenmeyi bekliyor', {'n': c.pending})
                            : c.lastSync == null
                                ? t('Eşitleme bekleniyor')
                                : tf('Son eşitleme: {t}', {
                                    't': '${c.lastSync!.hour.toString().padLeft(2, '0')}:${c.lastSync!.minute.toString().padLeft(2, '0')}'
                                  }),
                    style: const TextStyle(fontSize: 13, color: C.ink2),
                  ),
                ),
              ],
            ),
            if (c.error != null) Text(t(c.error!), style: const TextStyle(fontSize: 12.5, color: C.red)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(onPressed: c.syncing ? null : c.syncNow, icon: const Icon(Icons.sync), label: Text(t('Şimdi eşitle'))),
            ),
          ],
        ),
      ),
      if (c.conflicts.isNotEmpty) ...[
        const SizedBox(height: 12),
        AppCard(
          color: C.warnBg,
          borderColor: C.warnBorder,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tf('{n} kayıt iki telefonda aynı anda değiştirildi', {'n': c.conflicts.length}),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: C.warnInk)),
              const SizedBox(height: 4),
              Text(t('Bu kayıtların bu telefondaki hâli korundu ve diğer telefonlara gönderildi. Diğer telefondaki değişiklik gerekiyorsa kaydı tekrar düzenleyin.'),
                  style: const TextStyle(fontSize: 12.5, color: C.warnInk, height: 1.35)),
              const SizedBox(height: 6),
              for (final e in c.conflicts.take(5))
                Text('• ${_conflictText(e)}', style: const TextStyle(fontSize: 12.5, color: C.ink2)),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: c.clearConflicts, child: Text(t('Anladım'))),
              ),
            ],
          ),
        ),
      ],
      if (c.isOwner && c.pendingJoins > 0) ...[
        const SizedBox(height: 12),
        InfoBanner(tf('{n} kişi çiftliğe katılmak için onayınızı bekliyor. Aşağıdaki Kişiler listesinden onaylayın.', {'n': c.pendingJoins}),
            kind: BannerKind.warn),
      ],
      const SizedBox(height: 12),
      _step(1, t('Hesabınız'), true, _account()),
      if (c.isOwner) _ownerCard(),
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
          title: Text(t('Başka bir çiftliğe katıl'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          children: [_JoinForm(busy: _busy, onSubmit: _join)],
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

  String _conflictText(String e) {
    final p = e.split('|');
    if (p.length < 3) return e;
    final at = DateTime.tryParse(p[0]);
    final time = at == null ? '' : '${at.day}.${at.month} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    final what = p[1].split(' ');
    final label = [t(what.first), ...what.skip(1)].join(' ');
    return p[2] == '1' ? tf('{what} ({time}): diğer telefonda silinmişti, burada tutuldu', {'what': label, 'time': time}) : '$label ($time)';
  }

  Widget _ownerCard() {
    final has = c.hasPassword;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t('Çiftliğe kişi ekleme'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              has
                  ? t('Eklemek istediğiniz kişi uygulamada Ayarlar › Ortak hesap\'a girip Google ile giriş yapar, sonra çiftlik adını ve şifresini yazar. İsteği burada siz onaylarsınız.')
                  : t('Bu çiftliğin henüz şifresi yok. Kişilerin katılabilmesi için bir şifre belirleyin.'),
              style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35),
            ),
            const SizedBox(height: 10),
            if (has) ...[
              KeyValueRow(t('Çiftlik adı'), c.farmName, bold: true),
              if (c.savedPassword.isNotEmpty) KeyValueRow(t('Şifre'), c.savedPassword, bold: true),
              if (c.savedPassword.isNotEmpty && c.savedPassword.length < minFarmPassword)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: InfoBanner(tf('Şifreniz kısa. En az {n} karakterlik bir şifreye geçmenizi öneririz.', {'n': minFarmPassword}), kind: BannerKind.warn),
                ),
              const SizedBox(height: 6),
              FilledButton.icon(
                onPressed: () => SharePlus.instance.share(ShareParams(
                    text: tf('Çiftlik Pusulam\'da ortak çiftliğimize katılmak için: Ayarlar › Ortak hesap › Google ile giriş yap › Çiftliğe katıl.\nÇiftlik adı: {farm}\nŞifre: {pass}',
                        {'farm': c.farmName, 'pass': c.savedPassword}))),
                icon: const Icon(Icons.share),
                label: Text(t('Adı ve şifreyi gönder')),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
              const SizedBox(height: 6),
            ],
            OutlinedButton.icon(
              onPressed: _busy ? null : _editKeys,
              icon: Icon(has ? Icons.edit_outlined : Icons.lock_outline),
              label: Text(has ? t('Adı veya şifreyi değiştir') : t('Şifre belirle')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editKeys() async {
    await showAppSheet<void>(
      context,
      title: c.hasPassword ? t('Adı veya şifreyi değiştir') : t('Şifre belirle'),
      builder: (ctx) => _ShareForm(
        busy: false,
        initialName: c.farmName,
        button: t('Kaydet'),
        note: c.hasPassword ? t('Şifreyi değiştirirseniz eski şifreyle artık kimse katılamaz; mevcut kişiler çiftlikte kalır.') : null,
        onSubmit: (name, pass) async {
          Navigator.of(ctx).pop();
          await _run(() => c.updateNameAndPassword(name, pass), ok: t('Kaydedildi.'));
        },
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
            CircleAvatar(
              radius: 17,
              backgroundColor: m.role == FarmRole.owner ? C.green : C.sand,
              child: Icon(m.role == FarmRole.owner ? Icons.star : Icons.person, size: 18, color: m.role == FarmRole.owner ? C.cream : C.ink2),
            ),
            const SizedBox(width: 10),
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
            if (c.isOwner && m.role == FarmRole.pending)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: FilledButton(
                  onPressed: _busy ? null : () => _run(() => c.approveMember(m.uid), ok: t('Onaylandı; kişi artık kayıt girebilir.')),
                  child: Text(t('Onayla')),
                ),
              ),
            if (c.isOwner && m.role != FarmRole.owner)
              IconButton(
                tooltip: m.role == FarmRole.pending ? t('Reddet') : t('Çiftlikten çıkar'),
                icon: const Icon(Icons.person_remove_outlined, color: C.red),
                onPressed: () async {
                  final ok = m.role == FarmRole.pending ||
                      await confirm(context, title: t('Kişiyi çıkar'), message: t('Bu kişi artık çiftliği göremez.'), ok: t('Çıkar'), danger: true);
                  if (ok) await _run(() => c.removeMember(m.uid));
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Şifre alanı (göster/gizle).
class _PasswordField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? error;
  const _PasswordField({required this.label, required this.controller, this.error});

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          TextField(
            controller: widget.controller,
            obscureText: !_show,
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(fontSize: 17),
            decoration: InputDecoration(
              errorText: widget.error,
              suffixIcon: IconButton(
                tooltip: _show ? t('Gizle') : t('Göster'),
                icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _show = !_show),
              ),
            ),
          ),
        ],
      );
}

/// Çiftlik adı + şifre (+ tekrar) formu: paylaşıma açma ve ad/şifre değiştirme.
class _ShareForm extends StatefulWidget {
  final bool busy;
  final String? initialName;
  final String? button;
  final String? note;
  final Future<void> Function(String name, String pass) onSubmit;
  const _ShareForm({required this.busy, required this.onSubmit, this.initialName, this.button, this.note});

  @override
  State<_ShareForm> createState() => _ShareFormState();
}

class _ShareFormState extends State<_ShareForm> {
  late final TextEditingController _name;
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  String? _nameErr, _passErr, _pass2Err;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName ?? '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_name.text.isEmpty && mounted) {
        final n = StoreScope.read(context).farmerName;
        if (n.isNotEmpty) _name.text = n;
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    setState(() {
      _nameErr = CloudService.normName(name).length < 3 ? t('Çiftlik adı en az 3 harf olmalı.') : null;
      _passErr = _pass.text.length < minFarmPassword ? tf('Şifre en az {n} karakter olmalı.', {'n': minFarmPassword}) : null;
      _pass2Err = _pass2.text != _pass.text ? t('Şifreler aynı değil.') : null;
    });
    if (_nameErr != null || _passErr != null || _pass2Err != null) return;
    widget.onSubmit(name, _pass.text);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.initialName == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(t('Siz çiftliğin sahibi olursunuz ve bütün kayıtlarınız buluta yüklenir. Kişiler çiftlik adı ve şifresiyle katılır.'),
                  style: const TextStyle(fontSize: 13, color: C.muted, height: 1.35)),
            ),
          Field(label: t('Çiftlik adı'), controller: _name, error: _nameErr, hint: t('Örn. Yılmaz Çiftliği - Akyurt')),
          const SizedBox(height: 4),
          Text(t('Bu ad başka bir çiftlikte kullanılıyorsa kabul edilmez.'), style: const TextStyle(fontSize: 11.5, color: C.muted)),
          const SizedBox(height: 10),
          _PasswordField(label: t('Çiftlik şifresi'), controller: _pass, error: _passErr),
          const SizedBox(height: 10),
          _PasswordField(label: t('Şifre (tekrar)'), controller: _pass2, error: _pass2Err),
          if (widget.note != null) ...[const SizedBox(height: 8), Text(widget.note!, style: const TextStyle(fontSize: 12, color: C.warnInk))],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: widget.busy ? null : _submit,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(widget.button ?? t('Çiftliği paylaşıma aç')),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ],
      );
}

/// Çiftlik adı + şifre ile katılma formu.
class _JoinForm extends StatefulWidget {
  final bool busy;
  final Future<void> Function(String name, String pass) onSubmit;
  const _JoinForm({required this.busy, required this.onSubmit});

  @override
  State<_JoinForm> createState() => _JoinFormState();
}

class _JoinFormState extends State<_JoinForm> {
  final _name = TextEditingController();
  final _pass = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t('Çiftlik sahibinin size verdiği çiftlik adını ve şifresini yazın.'), style: const TextStyle(fontSize: 13, color: C.muted)),
          const SizedBox(height: 10),
          Field(label: t('Çiftlik adı'), controller: _name),
          const SizedBox(height: 10),
          _PasswordField(label: t('Çiftlik şifresi'), controller: _pass),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: widget.busy ? null : () => widget.onSubmit(_name.text.trim(), _pass.text),
            icon: const Icon(Icons.login),
            label: Text(t('Çiftliğe katıl')),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ],
      );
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
                Text(inFarm ? (s.settings['farm_name'] ?? t('Ortak çiftlik')) : t('Çiftliği paylaş veya katıl'),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                Text(
                  inFarm
                      ? tf('Ortak çiftlik · {role}', {'role': roleLabel(s.settings['farm_role'] ?? '')})
                      : (s.settings['join_farm'] ?? '').isNotEmpty
                          ? tf('"{farm}" sahibinin onayı bekleniyor', {'farm': s.settings['join_name'] ?? ''})
                          : t('Ortağınız, çobanınız veya veterinerinizle aynı çiftliği görün'),
                  style: const TextStyle(fontSize: 12.5, color: C.muted),
                ),
                ListenableBuilder(
                  listenable: CloudService.instance,
                  builder: (_, __) => CloudService.instance.pendingJoins > 0
                      ? Text(tf('{n} kişi onay bekliyor', {'n': CloudService.instance.pendingJoins}),
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: C.warnInk))
                      : const SizedBox.shrink(),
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
