# Kasabanın Galericisi

Godot 4.3 (Mobile, Android) ile küçük bir kasabada geçen oto galeri işletme oyunu. Bu dal yalnızca oyuna aittir; Çiftlik Pusulam `main` dalındadır.

## Aşama 1 (temel yapı ve performans)
- Sürülebilir mini kasaba (~600x600 m): galeri, benzinlik ve oto yıkama, yedek parça dükkânı, oto pazarı, meydan ve çeşme, 4 ev (tepedeki villa dahil), 132 bina, 300 ağaç
- Oyuncunun eski pikabıyla kolay sürüş; iki kontrol tipi (oklar + pedallar, direksiyon + pedallar); çarpınca ses ve sarsıntı
- Galerinin önünde "Park et ve galeriye gir" ile sabit kameralı galeri görünümleri (saha, giriş, ofis), "Arabaya bin" ile geri dönüş
- Akan oyun saati, sabah/akşam ışığı, mini harita, ayarlar (grafik kalitesi, FPS göstergesi, performans testi)
- 5 araç modeli (eski pikap, Klio, Gulf, Korolla, Şahan): gerçek markalardan esinlenmiş, isimleri ve tasarımları değiştirilmiş; her biri 3 detay seviyeli, tek ortak boya shader'ı (renk, kir, pas)

## Aşama 2 (çekirdek alım satım)
- Araç veri sistemi: 24 model (Ucuz, Orta, İyi, Lüks, Klasik), yıl, km, 5 parça için durum puanı, görünür ve gizli kusurlar, piyasa değeri
- Satıcı gelir (4 tip): araç sahaya gelir, parça parça göz kontrolü (kaporta, boya, lastik, iç, motor; kamera yaklaşır), ofiste pazarlık, kasadan tam tutar ödeme (para üstü yok), parmakla imza
- Araç sergi yerine geçer, önüne fiyat panosu asılır; "Araçlarım"dan fiyat değiştirme ve yıkama
- Alıcı gelir (8 tip): kusur sorusu (dürüst ol ya da sakla, itibar), pazarlık, parayı makinede tek tek sayma (dolandırıcı eksik ya da sahte verebilir), imza, kâr ve zarar
- İtibar, "Müşteri bekle" ile zamanı hızlandırma, gün sonu, kayıt (para, gün, sahadaki araçlar)
- Galeri baştan modellendi (`tools/galeri.py`): çakıl saha, tuğla duvar ve tel çit, gölgelikli sergi yerleri, ışıklı tabela, prefabrik ofis ve içi (masa, deri koltuk, kanepe, kasa, para sayma makinesi, çay köşesi)
- Oyuncunun pikabı daha ayrıntılı yeniden modellendi

## Klasörler
- `galeri/` Godot projesi (`scripts/`: oyun, kasaba, arac_surus, arac_model, kamera_takip, kontroller, hud, mini_harita, ortam, ses, test)
- `tools/` modelleri, dokuları ve sesleri üreten betikler: `arac.py` ve `kasaba.py` (Blender 5 `bpy` modülü), `palet.py`, `doku.py`, `ses.py`
- Her gönderimde GitHub Actions oyunu kendi kendine sürdürür (otomatik test), APK derler ve ekran görüntüsü alır; çıktılar `galeri-oyunu-cikti` dalındadır

## Kaynaklar ve lisans
Ayrıntılar `LISANSLAR.md` dosyasında: Poly Haven dokuları ve Kenney karakterleri CC0, yazı tipi Montserrat (OFL); geri kalan her şey bu depodaki betiklerle üretildi.
