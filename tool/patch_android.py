"""`flutter create` sonrası Android ayarlarını uygulamaya göre düzenler.

- Uygulama adını "Çiftlik Pusulam" yapar.
- Günlük iş hatırlatmaları için bildirim izinlerini ve alıcıları ekler.
- flutter_local_notifications'ın istediği Java kütüphane uyumluluğunu (desugaring) açar.
Birden fazla çalıştırılsa da aynı satırları iki kez eklemez.
"""
import base64
import shutil
import os
import pathlib
import re
import sys

manifest = pathlib.Path("android/app/src/main/AndroidManifest.xml")
gradle = pathlib.Path("android/app/build.gradle.kts")
if not manifest.exists():
    sys.exit("AndroidManifest.xml bulunamadi. Once `flutter create .` calistirin.")

# ---------------------------------------------------------------- Manifest
text = manifest.read_text(encoding="utf-8")
text = re.sub(r'android:label="[^"]*"', 'android:label="Çiftlik Pusulam"', text, count=1)

for perm in ("android.permission.INTERNET", "android.permission.POST_NOTIFICATIONS", "android.permission.RECEIVE_BOOT_COMPLETED"):
    line = f'<uses-permission android:name="{perm}"/>'
    if perm not in text:
        text = re.sub(r"(<manifest[^>]*>)", r"\1\n    " + line, text, count=1)

receivers = """
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>"""
if "ScheduledNotificationReceiver" not in text:
    text = text.replace("</application>", receivers + "\n    </application>", 1)

# Uygulama simgesi: tool/icon/res altındaki hazır simgeleri Android'e kopyala (uyarlanabilir simge dahil)
icon_src = pathlib.Path("tool/icon/res")
if icon_src.exists():
    res = pathlib.Path("android/app/src/main/res")
    for d in icon_src.iterdir():
        if d.is_dir():
            (res / d.name).mkdir(parents=True, exist_ok=True)
            for f in d.iterdir():
                shutil.copy(f, res / d.name / f.name)
    print("Uygulama simgesi kopyalandi.")

# Reklam paketi varsa (sadece deneme-reklam dalı) AdMob uygulama kimliği şart; yoksa reklam SDK'sı açılışta çöker.
pubspec = pathlib.Path("pubspec.yaml").read_text(encoding="utf-8")
ADMOB_APP_ID = "ca-app-pub-3940256099942544~3347511713"  # Google'ın deneme kimliği; yayından önce kendi kimliğinizle değiştirin
if "google_mobile_ads" in pubspec and "com.google.android.gms.ads.APPLICATION_ID" not in text:
    meta = f'<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{ADMOB_APP_ID}"/>'
    text = re.sub(r"(<application[^>]*>)", lambda m: m.group(1) + "\n        " + meta, text, count=1)
    print("AdMob kimligi eklendi.")

# DENEME B: reklam SDK'sının uygulama açılırken kendi kendine başlamasını engelle (çökme açılış sağlayıcısında mı?)
if "google_mobile_ads" in pubspec and "MobileAdsInitProvider" not in text:
    if "xmlns:tools" not in text:
        text = text.replace("<manifest ", '<manifest xmlns:tools="http://schemas.android.com/tools" ', 1)
    prov = '<provider android:name="com.google.android.gms.ads.MobileAdsInitProvider" android:authorities="${applicationId}.mobileadsinitprovider" tools:node="remove"/>'
    text = text.replace("</application>", "    " + prov + "\n    </application>", 1)
    print("MobileAdsInitProvider kaldirildi.")

manifest.write_text(text, encoding="utf-8")
print("AndroidManifest.xml guncellendi.")

# Satın alma / reklam paketi varsa (deneme dalları): sürüm derlemesindeki "lintVital" kontrolü
# bu eklentilerle Java 17'de çöküyor; uygulamayı etkilemez, kapatılır.
root_gradle = pathlib.Path("android/build.gradle.kts")
if ("in_app_purchase" in pubspec or "google_mobile_ads" in pubspec) and root_gradle.exists():
    rg = root_gradle.read_text(encoding="utf-8")
    if "lintVital" not in rg:
        rg += '\nsubprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n'
        root_gradle.write_text(rg, encoding="utf-8")
        print("lintVital kapatildi.")

# ---------------------------------------------------------------- Gradle (desugaring)
if gradle.exists():
    g = gradle.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in g:
        g, n = re.subn(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
        if n == 0:
            sys.exit("build.gradle.kts icinde compileOptions bulunamadi.")
    if "desugar_jdk_libs" not in g:
        g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    # Sabit imza: her derleme aynı anahtarla imzalanırsa yeni sürüm eskisinin üzerine kurulabilir.
    # GitHub sunucusu her seferinde yeni bir "debug" anahtarı üretir; onunla imzalanan APK güncellenemez.
    # Anahtar ve parolası depoda değil, GitHub Secrets'ta durur (KEYSTORE_BASE64, KEYSTORE_PASSWORD).
    ks_b64 = os.environ.get("KEYSTORE_BASE64", "").strip()
    ks_pw = os.environ.get("KEYSTORE_PASSWORD", "").strip()
    if ks_b64 and ks_pw and 'create("release")' not in g:
        pathlib.Path("android/app/upload.jks").write_bytes(base64.b64decode(ks_b64))
        signing = (
            "    signingConfigs {\n"
            "        create(\"release\") {\n"
            "            storeFile = file(\"upload.jks\")\n"
            "            storePassword = System.getenv(\"KEYSTORE_PASSWORD\")\n"
            "            keyAlias = \"ciftlik\"\n"
            "            keyPassword = System.getenv(\"KEYSTORE_PASSWORD\")\n"
            "        }\n"
            "    }\n\n"
            "    buildTypes {"
        )
        g, n = re.subn(r"\n    buildTypes \{", lambda m: "\n" + signing, g, count=1)
        if n == 0:
            sys.exit("build.gradle.kts icinde buildTypes bulunamadi.")
        g = g.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
        print("Sabit imza anahtari kullaniliyor.")
    elif not ks_b64:
        print("UYARI: KEYSTORE_BASE64 yok; APK gecici anahtarla imzalanacak ve eski surumun uzerine kurulamayacak.")
    gradle.write_text(g, encoding="utf-8")
    print("build.gradle.kts guncellendi.")
else:
    old = pathlib.Path("android/app/build.gradle")
    if old.exists():
        g = old.read_text(encoding="utf-8")
        if "coreLibraryDesugaringEnabled" not in g:
            g = re.sub(r"compileOptions\s*\{", "compileOptions {\n        coreLibraryDesugaringEnabled true", g, count=1)
        if "desugar_jdk_libs" not in g:
            g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
        old.write_text(g, encoding="utf-8")
        print("build.gradle guncellendi.")
