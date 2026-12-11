# Çiftlik Pusulam

Büyükbaş ve küçükbaş işletmeleri için kayıt, yem ve kârlılık uygulaması (Flutter, Android).
Bütün kayıtlar telefonda tutulur, internet gerekmez.

## İçindekiler

- **İlk kurulum:** ad, işletme türü, örnek verilerle deneme ya da boş başlama
- **Ana ekran:** sürü özeti, uyarılar (aşı, yem bitişi, ilaç arınma), Basit/Gelişmiş mod, bugünün işleri (saatli, her gün tekrar, telefon bildirimi), reklam alanı
- **Hayvanlarım:** küpe no ile ekleme/arama, tür ve besleme grubu filtresi, yaş ve yaş sınıfı (buzağı, dana, düve, kuzu, toklu, oğlak…), üretim amacı, arşiv
- **Süt takibi:** inek, manda, koyun, keçi; hayvan bazında ya da toplu (grup/ahır) giriş, 14 günlük grafik, süt kâr/zarar (yem sonrası süt geliri, litre maliyeti, başabaş fiyatı)
- **Hayvan detayı:** genel bilgiler, kilo, sağlık, kârlılık (gider ekleme), çıkış kaydı (kesim / satış / ölüm) ve gerçek kesim sonucu
- **Kilo takibi:** sürü özeti, aylık artış sıralaması, hayvan bazında grafik ve tartım girişi
- **Sağlık & aşı:** bekleyen aşılar, süren tedaviler, ilaç arınma süreleri, geçmiş
- **Yem & yemleme:** besleme grupları, rasyon (hayvan başı kg/gün), günlük yemleme (miktar değiştirilebilir, stoktan düşer), stok ekleme
- **12 aylık yem planı:** yıllık ihtiyaç, eksik ton, satın alma takvimi, bütçe ve fiyat artışı senaryosu
- **Kesim hesabı:** karkas tahmini, çiftliğe girişten beri yediği yemin tutarı, net kâr aralığı, başabaş fiyatı
- **Bölge ve dil:** Türkiye, Deutschland, España, Brasil, United Kingdom, Australia; bölge seçilince dil, para birimi, binlik/ondalık ayraç, tarih biçimi ve küpe no örneği değişir (çeviri şimdilik ana ekran, Hayvanlarım ve Ayarlar'da)
- **Giriş kolaylığı:** sayılar yazarken 100.000 biçiminde gruplanır; tarihler hem klavyeyle yazılır hem takvimden seçilir
- **Ayarlar:** büyük yazı, hafif titreşim ve isteğe bağlı onay sesi, gelişmiş mod, bildirimler ve Sabah/Öğle/Akşam saatleri, varsayılan karkas fiyatı, tüm verileri silme

> Randıman, soğutma firesi ve kemiksiz et oranları (lib/logic/calc.dart) **örnek değerlerdir**.
> Yayından önce bilimsel kaynaklarla ve hayvan besleme uzmanlarıyla doğrulanmalıdır.

## APK'yı GitHub ile derlemek (bilgisayara kurulum gerekmez)

1. github.com'da hesabınıza girin → sağ üstte **+** → **New repository**.
2. Ad: `ciftlik-pusulam`, **Private** seçin (kodu yalnızca siz görürsünüz) → **Create repository**.
3. Açılan sayfada **uploading an existing file** bağlantısına tıklayın.
4. Bu zip'in **içindeki** tüm dosya ve klasörleri sürükleyip bırakın (`.github` klasörü dahil) → **Commit changes**.
   - `.github` klasörü görünmüyorsa: bilgisayarınızda gizli dosyaları gösterin ya da depo sayfasında
     **Add file → Create new file** ile `.github/workflows/build-apk.yml` adında dosya açıp içeriğini yapıştırın.
5. Üstteki **Actions** sekmesine gidin. "APK derle" işi kendiliğinden başlar (yaklaşık 6–10 dakika).
   Başlamadıysa soldan **APK derle** → **Run workflow**.
6. Yeşil tik çıkınca işe tıklayın → en altta **Artifacts** → **ciftlik-pusulam-apk** dosyasını indirin.
7. Zip'i açın, içindeki `app-release.apk` dosyasını telefona atın ve açın
   (telefon "bilinmeyen kaynak" izni isteyebilir).

**Daha kolayı:** Deponun sağındaki **Releases** bölümünde en üstteki sürümü açın ve `ciftlik-pusulam.apk` dosyasını
telefonun tarayıcısından doğrudan indirin (zip yok).

Kırmızı çarpı çıkarsa: işe tıklayın, kırmızı adımı açın, hata yazısını kopyalayıp Claude'a yapıştırın.

## Android Studio ile (isteğe bağlı)

```
flutter create --platforms=android --org com.ciftlikpusulam --project-name ciftlik_pusulam .
python3 tool/patch_android.py
flutter pub get
flutter run
```

## Klasör yapısı

```
lib/
  main.dart               uygulama girişi, tema, Türkçe dil
  data/models.dart        veri modelleri
  data/database.dart      telefondaki SQLite veritabanı
  data/store.dart         tüm veri işlemleri + örnek veri
  logic/calc.dart         karkas ve kilo artışı hesapları
  logic/format.dart       Türkçe sayı/para/tarih biçimleri
  ui/                     tema, simgeler, ortak parçalar
  screens/                ekranlar
tool/patch_android.py     Android izinleri ve uygulama adı
.github/workflows/        GitHub'da otomatik APK derleme
```
