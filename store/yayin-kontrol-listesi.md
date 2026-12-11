# Play Store yayın kontrol listesi

## Bir kez yapılacaklar
1. Play Console geliştirici hesabı (25 $, kimlik doğrulama).
2. AdMob hesabı → "Uygulama ekle" (Android, Çiftlik Pusulam) → bir **banner** ve bir **ödüllü** reklam birimi oluşturun.
   - Uygulama kimliğini `tool/patch_android.py` içindeki `ADMOB_APP_ID`'ye,
   - reklam birimi kimliklerini `lib/logic/monetization_config.dart` içindeki `bannerId` ve `rewardedId`'ye yazın (veya bana gönderin).
3. GitHub deposu › Settings › Pages › "Deploy from a branch" › `main` / `docs` → gizlilik politikası adresi:
   https://mehmetefe05.github.io/ciftlik-pusulam-4/gizlilik.html
   (`docs/gizlilik.html` içindeki [E-POSTA ADRESİNİZ] yerine iletişim e-postanızı yazın.)
4. Play Console › Uygulama oluştur: ad "Çiftlik Pusulam", varsayılan dil Türkçe, uygulama, ücretsiz.

## Play Console › Uygulama içeriği
- Gizlilik politikası: yukarıdaki adres
- Reklamlar: reklamsız çıkarsa **Hayır**, AdMob eklenirse **Evet**
- Uygulama erişimi: tüm işlevler kısıtlamasız (Premium testi için deneme hesabı gerekmez)
- İçerik derecelendirmesi: anketi doldurun (şiddet, kumar vb. yok) → "Herkes / 3+" çıkması beklenir
- Hedef kitle: 18 yaş ve üzeri
- Veri güvenliği formu: cevapların tamamı `store/veri-guvenligi-formu.md` dosyasında (reklamsız ve reklamlı sürüm için ayrı ayrı).
- Haber uygulaması: Hayır · Devlet uygulaması: Hayır · Finans özellikleri: Hayır

## Abonelikler (Play Console › Para kazanma › Abonelikler)
- `premium_aylik` – temel plan: aylık, otomatik yenilenen, Türkiye 79 ₺
- `premium_yillik` – temel plan: yıllık, otomatik yenilenen, Türkiye 599 ₺
- Diğer ülkeler: Play'in önerdiği yerel fiyatlar (veya ör. 3,49 € / 24,99 €)
- Not: abonelikleri tanımlamak için önce en az bir AAB yüklemiş olmak gerekir.

## Yayına çıkmadan önce kodda
- [ ] `MonetConfig.testMode = false` (deneme reklamları ve "Test: Premium" anahtarı kalkar)
- [ ] Gerçek AdMob kimlikleri yazıldı
- [ ] pubspec.yaml sürüm adı güncellendi (sürüm kodu her derlemede otomatik artar)

## Test ve yayın sırası
1. **Dahili test**: ciftlik-pusulam.aab dosyasını yükleyin, kendinizi test kullanıcısı yapın.
2. **Kapalı test**: en az 12 test kullanıcısı, aralıksız en az 14 gün (yeni kişisel hesaplar için zorunlu).
3. **Üretim (yayın)**: kapalı test sonrası "Üretime erişim başvurusu" → inceleme (birkaç gün sürebilir).

## Saklanması gerekenler
- ciftlik-pusulam.jks ve imza-anahtari.txt (yükleme anahtarı). Kaybolursa Play Console'dan "yükleme anahtarı sıfırlama" istenmesi gerekir.

## KVKK (yayından önce, sizin yapacağınız)
- [ ] `docs/gizlilik.html`, `kullanim-kosullari.html`, `hesap-silme.html`, `impressum.html` içindeki sarı yer tutucular: **[AD SOYAD]**, **[ADRES]**, **[E-POSTA ADRESİNİZ]**, **[TELEFON]**.
- [ ] **Yurt dışına aktarım (KVKK m.9):** Ortak hesap verisi Google Firebase'in Avrupa sunucularında durduğu için bu bir yurt dışı aktarımdır.
  2024 değişikliğinden sonra sürekli aktarımda açık rıza yeterli değil; Kurul'un ilan ettiği **standart sözleşme** imzalanmalı ve
  imzadan sonra **5 iş günü içinde Kurum'a bildirilmelidir**. Google'ın Firebase / Google Cloud için Türkiye standart sözleşmesi sunup sunmadığını
  Firebase konsolu › Proje ayarları › veri işleme şartları bölümünden ve kvkk.gov.tr'den kontrol edin. Bu yapılınca
  gizlilik metnindeki **[AKTARIM DAYANAĞI …]** yer tutucusu silinir.
- [ ] **VERBİS:** Çalışan sayısı ve yıllık mali bilanço toplamı Kurul'un belirlediği eşiklerin altında kalan ve ana faaliyeti özel nitelikli
  veri işlemek olmayan veri sorumluları VERBİS kaydından muaftır. Güncel eşikleri yayın öncesi kvkk.gov.tr'den kontrol edin.
- [ ] Emin olmak için yayından önce metinleri bir KVKK avukatına bir kez okutmanız önerilir (bu dosya hukuki görüş değildir).
