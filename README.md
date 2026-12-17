# Mahalle Bakkalı 3D

Godot 4.3 (Mobile) ile Android için mahalle bakkalı işletme oyunu. Bu dal yalnızca oyuna aittir; Çiftlik Pusulam `main` dalındadır.

- `oyun/` Godot projesi (`scripts/`: main, dukkan, kasa, raf, musteri, arayuz, durum, veri, ses, test)
- `tools/` modelleri, dokuları ve sesleri üreten betikler (`tools/hazirla.sh`, `tools/ses.py`); Blender 5 `bpy` modülü gerekir
- Her gönderimde GitHub Actions oyunu bir gün boyunca kendi kendine oynatır, APK derler ve ekran görüntüsü alır; çıktılar `mahalle-bakkali-cikti` dalındadır

## Kaynaklar ve lisans
Bütün modeller, dokular, banknotlar, ambalajlar, sesler ve müzik bu depodaki betiklerle üretildi; markalar uydurmadır.
Asfalt dokusu döner oyunundan gelir (kendi üretimimiz). Yazı tipi Montserrat, SIL Open Font License (`oyun/font/OFL.txt`).
