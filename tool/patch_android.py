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

# AdMob uygulama kimliği (yoksa reklam SDK'sı açılışta çöker). YAYINDAN ÖNCE kendi kimliğinizle değiştirin.
ADMOB_APP_ID = "ca-app-pub-3940256099942544~3347511713"  # Google'ın deneme kimliği
if "com.google.android.gms.ads.APPLICATION_ID" not in text:
    meta = f'<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{ADMOB_APP_ID}"/>'
    text = re.sub(r"(<application[^>]*>)", lambda m: m.group(1) + "\n        " + meta, text, count=1)

# Bağlantı açabilmek için (gizlilik politikası) Android 11+ paket görünürlüğü
if 'android:scheme="https"' not in text:
    q = ('<queries>\n        <intent>\n            <action android:name="android.intent.action.VIEW"/>\n'
         '            <data android:scheme="https"/>\n        </intent>\n    </queries>\n')
    text = text.replace("</manifest>", "    " + q + "</manifest>", 1)

# Çökme raporu: uygulama açılırken Java/Kotlin tarafında çökerse hata metnini ayrı bir ekranda gösterir.
pkg_dir = pathlib.Path("android/app/src/main/kotlin/com/ciftlikpusulam/ciftlik_pusulam")
pkg_dir.mkdir(parents=True, exist_ok=True)
(pkg_dir / "CrashApp.kt").write_text("""package com.ciftlikpusulam.ciftlik_pusulam

import android.app.Application
import android.content.Context
import android.content.Intent
import java.io.File
import java.io.PrintWriter
import java.io.StringWriter

/** Yakalanmayan hatayı dosyaya yazar ve hata ekranını (ayrı süreçte) açar. */
class CrashApp : Application() {
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        if (isCrashProcess()) return
        Thread.setDefaultUncaughtExceptionHandler { _, e ->
            try {
                val sw = StringWriter()
                e.printStackTrace(PrintWriter(sw))
                val text = sw.toString()
                File(base.filesDir, "son_cokme.txt").writeText(text)
                val i = Intent(base, CrashActivity::class.java)
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
                i.putExtra("trace", text.take(60000))
                base.startActivity(i)
            } catch (_: Throwable) {
            }
            android.os.Process.killProcess(android.os.Process.myPid())
            System.exit(10)
        }
    }

    private fun isCrashProcess(): Boolean = try {
        File("/proc/self/cmdline").readText().trim { it <= ' ' || it == '\\u0000' }.endsWith(":crash")
    } catch (_: Throwable) {
        false
    }
}
""", encoding="utf-8")
(pkg_dir / "CrashActivity.kt").write_text("""package com.ciftlikpusulam.ciftlik_pusulam

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Bundle
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast

/** Çökme ekranı: hata metnini gösterir, kopyalanabilir. */
class CrashActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val trace = intent.getStringExtra("trace") ?: ""
        val pad = (16 * resources.displayMetrics.density).toInt()
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(pad, pad * 2, pad, pad) }
        root.addView(TextView(this).apply {
            text = "Uygulama bir hata nedeniyle kapandı.\\nLütfen 'Hatayı kopyala'ya basıp metni geliştiriciye gönderin."
            textSize = 17f
        })
        root.addView(Button(this).apply {
            text = "Hatayı kopyala"
            setOnClickListener {
                val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                cm.setPrimaryClip(ClipData.newPlainText("hata", trace))
                Toast.makeText(this@CrashActivity, "Kopyalandı", Toast.LENGTH_SHORT).show()
            }
        })
        val tv = TextView(this).apply { text = trace; textSize = 11f; setTextIsSelectable(true) }
        root.addView(ScrollView(this).apply { addView(tv) }, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f))
        setContentView(root)
    }
}
""", encoding="utf-8")
text = text.replace('android:name="${applicationName}"', 'android:name=".CrashApp"', 1)
if "CrashActivity" not in text:
    text = text.replace("</application>", '    <activity android:name=".CrashActivity" android:process=":crash" android:exported="false" android:theme="@android:style/Theme.Material.Light"/>\n    </application>', 1)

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

# Sürüm derlemesindeki "lintVital" kontrolü bazı eklentilerde (in_app_purchase_android) Java 17 ile çöküyor.
# Bu kontrol uygulamanın çalışmasını etkilemez; derlemeyi durdurmaması için kapatılır.
root_gradle = pathlib.Path("android/build.gradle.kts")
if root_gradle.exists():
    rg = root_gradle.read_text(encoding="utf-8")
    if "lintVital" not in rg:
        rg += """
subprojects {
    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }
}
"""
        root_gradle.write_text(rg, encoding="utf-8")
        print("lintVital kapatildi.")
