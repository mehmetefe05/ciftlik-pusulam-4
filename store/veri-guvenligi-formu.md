# Play Console › Uygulama içeriği › Veri güvenliği – cevaplar (sürüm 0.17)

Bu cevaplar uygulamanın şu anki hâline göredir: reklam yok, ortak hesap isteğe bağlı (Firebase), App Check (Play Integrity) açık.
Reklam eklenirse ya da yeni bir veri toplanırsa form güncellenmelidir.

**Reklamlı sürüm çıkarsa** (AdMob deneme derlemesi tablette çalışırsa) şunlar değişir:
- "Cihaz veya diğer kimlikler" satırına **Reklam kimliği** eklenir: Toplanıyor **Evet**, Paylaşılıyor **Evet** (Google AdMob), amaç **Reklam veya pazarlama** ve **Analiz**.
- "Uygulama etkileşimleri" ve "Tanılama (çökme kayıtları, performans)": AdMob topladığı için **Evet**, paylaşılıyor **Evet**.
- Uygulama içeriği › Reklamlar: **Evet**. Gizlilik politikasının 5. maddesi de "reklam yok" yerine AdMob'u anlatacak şekilde güncellenmeli.

## Genel sorular
- Uygulama gerekli kullanıcı veri türlerini topluyor veya paylaşıyor mu? **Evet** (yalnızca isteğe bağlı ortak hesap için).
- Toplanan bütün veriler aktarım sırasında şifreleniyor mu? **Evet** (Firebase bağlantıları HTTPS/TLS).
- Kullanıcılar verilerinin silinmesini isteyebilir mi? **Evet** – uygulama içinde Ayarlar › Ortak hesap › "Hesabımı ve buluttaki verilerimi sil"; web: hesap-silme.html.
- Hesap oluşturma: **Evet, Google ile giriş ve e-posta/şifre** (yalnızca ortak hesap için; uygulamanın geri kalanı hesapsız kullanılır).
- Hesap silme bağlantısı: https://mehmetefe05.github.io/ciftlik-pusulam-4/hesap-silme.html

## Toplanan veri türleri
| Veri türü | Toplanıyor | Paylaşılıyor | İsteğe bağlı mı | Amaç |
|---|---|---|---|---|
| Kişisel bilgiler › Ad | Evet | Hayır | İsteğe bağlı | Hesap yönetimi, uygulama işlevi (çiftlik üyeleri listesi) |
| Kişisel bilgiler › E-posta adresi | Evet | Hayır | İsteğe bağlı | Hesap yönetimi, uygulama işlevi |
| Kişisel bilgiler › Kullanıcı kimlikleri | Evet | Hayır | İsteğe bağlı | Hesap yönetimi, uygulama işlevi |
| Uygulama etkinliği › Kullanıcının oluşturduğu diğer içerik (çiftlik kayıtları) | Evet | Hayır | İsteğe bağlı | Uygulama işlevi (eşitleme) |
| Cihaz veya diğer kimlikler | Evet (eşitleme için uygulamanın kendi ürettiği cihaz kimliği) | Hayır | İsteğe bağlı | Uygulama işlevi |
| Finansal bilgiler › Satın alma geçmişi | Hayır (Google Play işler; uygulama yalnızca abonelik durumunu sorar) | – | – | – |
| Konum, kişiler, fotoğraf, ses, sağlık, mesajlar | Hayır | – | – | – |

Not: App Check (Play Integrity) çiftlik kaydı ya da kişisel bilgi göndermez; uygulamanın gerçek olduğunu kanıtlayan bir doğrulama sonucu üretir.
Benim okumama göre ayrıca beyan edilecek bir veri türü eklemez; formu göndermeden önce Firebase belgelerindeki
"Google Play veri açıklama gereksinimleri" sayfasında App Check satırına bir kez bakın.

Not: Kamerayla küpe okuma fotoğrafı telefonda işler, saklamaz ve göndermez. Sesle kayıtta uygulama mikrofonu kendisi dinlemez (mikrofon izni yok); telefonun konuşma tanıma hizmeti (Google) yazıya çevirir ve uygulama yalnızca yazıyı alır. Bu yüzden "fotoğraf" ve "ses kaydı" toplanmıyor olarak işaretlenir.

"Paylaşılıyor" cevabı Hayır: Google Firebase, uygulama adına veri işleyen hizmet sağlayıcıdır (Play'in tanımına göre paylaşım sayılmaz).
Veriler satılmaz, reklam veya analiz için kullanılmaz.

## Diğer Play formları
- **Reklam içeriyor mu:** Hayır (reklam eklenirse Evet yapılmalı).
- **Hedef kitle:** 18 yaş ve üstü; çocuklara yönelik değil.
- **İçerik derecelendirme (IARC):** şiddet, kan, kumar, uyuşturucu yok; kullanıcılar arası etkileşim: ortak hesap yalnızca onaylanan kişilerle kayıt paylaşımı (sohbet yok).
- **Kategori:** İş.
- **Tacir beyanı:** Tacir (Premium satıldığı için); adres ve telefon mağazada görünür.
- **Gizlilik politikası:** https://mehmetefe05.github.io/ciftlik-pusulam-4/gizlilik.html

## Yayından önce doldurulacak yer tutucular
Yasal metinlerde (docs klasörü) sarı işaretli: **[AD SOYAD]**, **[ADRES]**, **[E-POSTA ADRESİNİZ]**, Impressum'da **[TELEFON]**.
