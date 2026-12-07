# Ortak hesap (Firebase) kurulumu: sizin yapacağınız adımlar

Ortak hesap ve bulut eşitlemesi için Google Firebase projesi sizin Google hesabınızda açılmalı. Aşağıdakileri bitirip
`google-services.json` dosyasını gönderdiğinizde kod tarafını ben eklerim.

1. https://console.firebase.google.com adresine girin › **Proje ekle** › ad: `ciftlik-pusulam` › Google Analytics isteğe bağlı (kapatabilirsiniz).
2. Proje açılınca **Android uygulaması ekle** (Android simgesi):
   - Android paket adı: `com.ciftlikpusulam.ciftlik_pusulam`
   - Uygulama takma adı: `Çiftlik Pusulam`
   - İmza sertifikası SHA-1 (uygulamanın yükleme anahtarı):
     `C6:E0:83:5C:B0:DC:66:8D:E6:46:0D:15:7F:C1:43:C8:1F:17:C5:2B`
3. **google-services.json** dosyasını indirin (bu dosyayı sohbete ekleyin; depoya herkese açık koymayın).
4. Sol menü › **Build › Authentication** › Başlayın › Oturum açma yöntemleri:
   - **E-posta/Şifre**: Etkinleştir
   - **Google**: Etkinleştir (destek e-postası olarak kendi adresinizi seçin)
5. Sol menü › **Build › Firestore Database** › Veritabanı oluştur › konum: `eur3 (europe-west)` › **Üretim modunda başlat**.
6. Play Console'a yüklediğinizde Google Play kendi imza anahtarını kullanır: Play Console › Uygulama bütünlüğü › Uygulama imzalama
   sayfasındaki **SHA-1**'i de Firebase › Proje ayarları › Android uygulaması › Parmak izi ekle ile ekleyin
   (yoksa Play'den indirilen sürümde Google ile giriş çalışmaz).

Not: Firebase'in ücretsiz (Spark) planı başlangıç için yeterlidir; kredi kartı gerekmez.
