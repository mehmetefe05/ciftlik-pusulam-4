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

# Bağlantıları tarayıcıda açabilmek için (url_launcher, Android 11+)
view_q = '<intent><action android:name="android.intent.action.VIEW" /><data android:scheme="https" /></intent>'
if 'android:scheme="https"' not in text:
    if "<queries>" in text:
        text = text.replace("<queries>", "<queries>\n        " + view_q, 1)
    else:
        text = text.replace("</manifest>", "    <queries>\n        " + view_q + "\n    </queries>\n</manifest>", 1)

manifest.write_text(text, encoding="utf-8")
print("AndroidManifest.xml guncellendi.")

# Sesle kayıt: Android'in kendi konuşma penceresini açan kanal (ciftlik/speech).
# Uygulama mikrofonu kendisi dinlemez; Google'ın tanıyıcısı açılır ve yazıya çevrilmiş cümleleri döndürür.
acts = list(pathlib.Path("android/app/src/main").rglob("MainActivity.kt"))
if acts:
    act = acts[0]
    old_act = act.read_text(encoding="utf-8")
    if "ciftlik/speech" not in old_act:
        pkg = re.search(r"^package\s+([\w.]+)", old_act, re.M).group(1)
        act.write_text(f"""package {pkg}

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import android.speech.RecognizerIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {{
    private val speechRequest = 7301
    private var pendingSpeech: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {{
        super.configureFlutterEngine(flutterEngine)
        // Isteğe bağlı onay sesi: bildirim ses düzeyinde, kısa ve kısık tek bip. Telefon sessizdeyse duyulmaz.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ciftlik/feedback").setMethodCallHandler {{ call, result ->
            if (call.method != "tone") {{
                result.notImplemented()
                return@setMethodCallHandler
            }}
            try {{
                val tg = ToneGenerator(AudioManager.STREAM_NOTIFICATION, 35)
                tg.startTone(ToneGenerator.TONE_PROP_BEEP, 80)
                Handler(Looper.getMainLooper()).postDelayed({{ tg.release() }}, 400)
            }} catch (e: Exception) {{
                // Ses çalınamazsa sessiz geç
            }}
            result.success(null)
        }}
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ciftlik/speech").setMethodCallHandler {{ call, result ->
            if (call.method != "listen") {{
                result.notImplemented()
                return@setMethodCallHandler
            }}
            if (pendingSpeech != null) {{
                result.error("mesgul", "Zaten dinleniyor", null)
                return@setMethodCallHandler
            }}
            val lang = call.argument<String>("lang") ?: "tr-TR"
            val prompt = call.argument<String>("prompt") ?: ""
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {{
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, lang)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, lang)
                putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
                if (prompt.isNotEmpty()) putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
            }}
            try {{
                pendingSpeech = result
                startActivityForResult(intent, speechRequest)
            }} catch (e: ActivityNotFoundException) {{
                pendingSpeech = null
                result.error("yok", e.message, null)
            }} catch (e: Exception) {{
                pendingSpeech = null
                result.error("hata", e.message, null)
            }}
        }}
    }}

    @Deprecated("Flutter eklentileri de bu yolu kullanır")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {{
        if (requestCode == speechRequest) {{
            val r = pendingSpeech
            pendingSpeech = null
            when (resultCode) {{
                Activity.RESULT_OK -> r?.success(data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS) ?: arrayListOf<String>())
                Activity.RESULT_CANCELED -> r?.success(null)
                else -> r?.success(arrayListOf<String>())
            }}
            return
        }}
        super.onActivityResult(requestCode, resultCode, data)
    }}
}}
""", encoding="utf-8")
        print("MainActivity: sesle kayit ve onay sesi kanallari eklendi.")
else:
    print("UYARI: MainActivity.kt bulunamadi; sesle kayit calismayacak.")

# R8: ML Kit metin tanıma eklentisi Latin dışındaki alfabelerin sınıflarına da atıf yapar;
# onları kullanmıyoruz (uygulama küçük kalsın diye eklenmedi), R8 eksik sınıf diye durmasın.
pro = pathlib.Path("android/app/proguard-rules.pro")
rules = """
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
"""
old = pro.read_text(encoding="utf-8") if pro.exists() else ""
if "mlkit.vision.text.chinese" not in old:
    pro.write_text(old + rules, encoding="utf-8")
    print("proguard-rules.pro guncellendi.")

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
    # Sürüm derlemesinde proguard-rules.pro dosyası da kullanılsın (Flutter çoğu sürümde zaten ekler)
    if '"proguard-rules.pro"' not in g:
        g = re.sub(r'(signingConfig = signingConfigs\.getByName\("(?:release|debug)"\))',
                   r'\1\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")', g, count=1)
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
