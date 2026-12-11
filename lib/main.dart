import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'cloud/cloud.dart';
import 'data/database.dart';
import 'data/store.dart';
import 'logic/i18n.dart';
import 'logic/premium.dart';
import 'logic/region.dart';
import 'platform/ads.dart';
import 'platform/feedback.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/terms_screen.dart';
import 'ui/theme.dart';

/// Uygulamanın her yerinden kısa bilgi göstermek için.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Ortak çiftlikte "sadece görüntüleme" yetkisi olan kişi kayıt değiştirmeye çalışırsa uygulama çökmesin, uyarsın.
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error is ReadOnlyException) {
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t('Sadece görüntüleme yetkiniz var; kayıt değiştiremezsiniz.'))));
      return true;
    }
    return false;
  };
  final store = AppStore();
  // Kayıt kaydedilince tek, hafif bir tık (ayarlardan kapatılabilir).
  store.onRecordSaved = (warning) => AppFeedback.saved(store.settings, warning: warning);
  Object? startupError;
  try {
    await store.init();
  } catch (e) {
    startupError = e;
  }
  runApp(CiftlikPusulamApp(store: store, startupError: startupError));
  // Satın alma ve reklam altyapısı ilk ekran çizildikten sonra, hata verirse uygulamayı etkilemeden başlar.
  if (startupError == null) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await Premium.instance.init(store);
      } catch (_) {}
      // Ortak çiftliğe bağlıysa bulut eşitlemesini başlat
      if ((store.settings['farm_id'] ?? '').isNotEmpty || (store.settings['join_farm'] ?? '').isNotEmpty) {
        try {
          await CloudService.instance.init(store);
        } catch (_) {}
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      try {
        await Ads.init();
      } catch (_) {}
    });
  }
}

class CiftlikPusulamApp extends StatelessWidget {
  final AppStore store;
  final Object? startupError;
  const CiftlikPusulamApp({super.key, required this.store, this.startupError});

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: Builder(
        builder: (context) {
          final s = StoreScope.of(context);
          final big = s.settings['bigText'] == '1';
          return MaterialApp(
            title: 'Çiftlik Pusulam',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: messengerKey,
            theme: buildTheme(),
            locale: Region.current.locale,
            supportedLocales: [for (final r in Region.all) r.locale],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(textScaler: big ? const TextScaler.linear(1.15) : mq.textScaler),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: startupError != null
                ? _StartupError(error: startupError!)
                : (!s.termsAccepted ? const TermsScreen() : (s.onboarded ? const HomeScreen() : const OnboardingScreen())),
          );
        },
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  final Object error;
  const _StartupError({required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Uygulama açılırken bir sorun oldu.', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text('$error', style: const TextStyle(color: C.muted)),
            ],
          ),
        ),
      ),
    );
  }
}
