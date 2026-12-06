"""`flutter create` sonrası Android manifestini uygulamaya göre düzenler.

- Uygulama adını "Çiftlik Pusulam" yapar.
- Sesli kayıt için mikrofon iznini ekler.
- Android 11+ için konuşma tanıma servisini görünür kılar.
Birden fazla çalıştırılsa da aynı satırları iki kez eklemez.
"""
import pathlib
import re
import sys

manifest = pathlib.Path("android/app/src/main/AndroidManifest.xml")
if not manifest.exists():
    sys.exit("AndroidManifest.xml bulunamadı. Önce `flutter create .` çalıştırın.")

text = manifest.read_text(encoding="utf-8")

text = re.sub(r'android:label="[^"]*"', 'android:label="Çiftlik Pusulam"', text, count=1)

permission = '<uses-permission android:name="android.permission.RECORD_AUDIO"/>'
if permission not in text:
    text = re.sub(r"(<manifest[^>]*>)", r"\1\n    " + permission, text, count=1)

speech_query = (
    '<intent>\n'
    '            <action android:name="android.speech.RecognitionService"/>\n'
    '        </intent>'
)
if "android.speech.RecognitionService" not in text:
    if "<queries>" in text:
        text = text.replace("<queries>", "<queries>\n        " + speech_query, 1)
    else:
        text = text.replace(
            "</manifest>",
            "    <queries>\n        " + speech_query + "\n    </queries>\n</manifest>",
            1,
        )

manifest.write_text(text, encoding="utf-8")
print("AndroidManifest.xml güncellendi.")
