# Kasabanın Galericisi

Godot 4.3 (Mobile, Android) ile küçük bir kasabada geçen oto galeri işletme oyunu. Bu dal yalnızca oyuna aittir; Çiftlik Pusulam `main` dalındadır.

## Aşama 1 (temel yapı ve performans)
- Sürülebilir mini kasaba (~600x600 m): galeri, benzinlik ve oto yıkama, yedek parça dükkânı, oto pazarı, meydan ve çeşme, 4 ev (tepedeki villa dahil), 132 bina, 300 ağaç
- Oyuncunun eski pikabıyla kolay sürüş; iki kontrol tipi (oklar + pedallar, direksiyon + pedallar); çarpınca ses ve sarsıntı
- Galerinin önünde "Park et ve galeriye gir" ile sabit kameralı galeri görünümleri (saha, giriş, ofis), "Arabaya bin" ile geri dönüş
- Akan oyun saati, sabah/akşam ışığı, mini harita, ayarlar (grafik kalitesi, FPS göstergesi, performans testi)
- 5 araç modeli (eski pikap, Klio, Gulf, Korolla, Şahan): gerçek markalardan esinlenmiş, isimleri ve tasarımları değiştirilmiş; her biri 3 detay seviyeli, tek ortak boya shader'ı (renk, kir, pas)

## Klasörler
- `galeri/` Godot projesi (`scripts/`: oyun, kasaba, arac_surus, arac_model, kamera_takip, kontroller, hud, mini_harita, ortam, ses, test)
- `tools/` modelleri, dokuları ve sesleri üreten betikler: `arac.py` ve `kasaba.py` (Blender 5 `bpy` modülü), `palet.py`, `doku.py`, `ses.py`
- Her gönderimde GitHub Actions oyunu kendi kendine sürdürür (otomatik test), APK derler ve ekran görüntüsü alır; çıktılar `galeri-oyunu-cikti` dalındadır

## Kaynaklar ve lisans
Bütün modeller, dokular, sesler bu depodaki betiklerle üretildi; araç ve marka adları uydurmadır.
Asfalt, sıva ve ahşap dokuları Mahalle Bakkalı oyunundan gelir (kendi üretimimiz). Yazı tipi Montserrat, SIL Open Font License (`galeri/font/OFL.txt`).
