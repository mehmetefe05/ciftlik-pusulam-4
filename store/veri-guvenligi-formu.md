# Play Console › Uygulama içeriği › Veri güvenliği – cevaplar (sürüm 0.13)

Bu cevaplar uygulamanın şu anki hâline göredir: reklam yok, ortak hesap isteğe bağlı (Firebase).
Reklam eklenirse ya da yeni bir veri toplanırsa form güncellenmelidir.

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
