# Oyun örnekleri

Bu dal Çiftlik Pusulam'dan bağımsızdır; ana daldaki koda dokunmaz.

| Klasör | Motor | Ne yapar |
| --- | --- | --- |
| `doner-2d-flutter` | Flutter + Flame | 2D döner dükkânı: şişten et kes, dürüm hazırla, müşteriye ver |
| `doner-3d-godot` | Godot 4.3 | Aynı oyun 3D: tezgâh arkasından bakış, kapıdan gelen müşteri |

## APK nasıl indirilir

1. GitHub'da **Actions** sekmesine gir.
2. "Döner 2D" ya da "Döner 3D" iş akışının son yeşil çalışmasını aç.
3. Sayfanın altındaki **Artifacts** bölümünden `doner-2d-apk` ya da `doner-3d-apk` dosyasını indir, zipten çıkar, tablete kur.

Her derlemenin özeti `derleme-loglari/` klasörüne yazılır.

## Nasıl oynanır

- Şiş "Kıvamında" olunca şişe dokun (3D'de "Kes" butonu da var): et tepsiye düşer.
- Dürüm ya da Ekmek seç, "Et koy" de, müşterinin istediği malzemeleri seç.
- 2D'de müşteri kartına dokun, 3D'de "VER" butonuna bas.
- Gün 60 saniye; gün sonunda kira düşer.
