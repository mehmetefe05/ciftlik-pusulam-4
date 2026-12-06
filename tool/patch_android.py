"""`flutter create` sonrası Android ayarlarını uygulamaya göre düzenler.

- Uygulama adını "Çiftlik Pusulam" yapar.
- Günlük iş hatırlatmaları için bildirim izinlerini ve alıcıları ekler.
- flutter_local_notifications'ın istediği Java kütüphane uyumluluğunu (desugaring) açar.
Birden fazla çalıştırılsa da aynı satırları iki kez eklemez.
"""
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

manifest.write_text(text, encoding="utf-8")
print("AndroidManifest.xml guncellendi.")

# ---------------------------------------------------------------- Gradle (desugaring)
if gradle.exists():
    g = gradle.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in g:
        g, n = re.subn(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
        if n == 0:
            sys.exit("build.gradle.kts icinde compileOptions bulunamadi.")
    if "desugar_jdk_libs" not in g:
        g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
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
