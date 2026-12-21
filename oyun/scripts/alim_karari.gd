class_name AlimKarari
## Müşteri raf önünde fiyata bakar: alır, daha uygun bir benzerini alır ya da vazgeçer.
## Ayarlar alim_ayar.gd'de. Hem oynanan günde (musteri.gd) hem atlanan günde (main.gd) aynı karar kullanılır.

static var _aday := {}   # ürün -> [[benzer ürün, isteklilik]]


static func profil(tip: Dictionary) -> Dictionary:
	return AlimAyar.PROFIL.get(str(tip.get("model", "")), AlimAyar.VARSAYILAN)


## Mahallede bilinen fiyat (liste fiyatının yüzdesi): zincir açıkken onun fiyatı
static func referans() -> int:
	if Durum.mekan != "market" and Durum.zincir() == "acik":
		return AlimAyar.ZINCIR_INDIRIM_REF if Durum.gun in [12, 13, 14] else AlimAyar.ZINCIR_REF
	return 100


## Ürünün mahalle fiyatına göre pahalılığı (1.0 = aynı)
static func oran(u: String) -> float:
	return Durum.fiyat_yuzde(u) / float(referans())


## Mahalle fiyatıyla ürünün tutarı (kuruş): müşterinin bütçesini bu belirler
static func ref_fiyat(u: String) -> int:
	return int(float(Veri.URUN[u]["satis"]) * Durum.zam / 100.0 * referans() / 100.0)


## Bu fiyata alma ihtimali
static func kabul(tip: Dictionary, u: String, r: float) -> float:
	var p := profil(tip)
	var h := float(p["hassas"])
	if (tip.get("hep", []) as Array).has(u):
		h *= 1.0 - float(p["sadakat"])
	var fazla := maxf(0.0, r - 1.0 - AlimAyar.TOLERANS)
	return clampf(1.0 - h * fazla * AlimAyar.EGIM, AlimAyar.EN_AZ_KABUL, 1.0)


## Müşterinin listesine göre cebindeki para (kuruş)
static func butce(tip: Dictionary, liste: Array, r: RandomNumberGenerator) -> int:
	var t := 0
	for u: String in liste:
		t += ref_fiyat(u) * (2 if Gorsel.kg(u) else 1)
	return int(t * float(profil(tip)["butce"]) * r.randf_range(.85, 1.15)) + 500


static func adaylar(u: String) -> Array:
	if _aday.is_empty():
		for g: Array in AlimAyar.GRUP:
			for a: String in g:
				for b: String in g:
					if a != b:
						var l: Array = _aday.get(a, [])
						if not l.any(func(x: Array) -> bool: return x[0] == b):
							l.append([b, 1.0])
						_aday[a] = l
		for a: String in AlimAyar.CAPRAZ:
			var l: Array = _aday.get(a, [])
			for x: Array in AlimAyar.CAPRAZ[a]:
				l.append(x)
			_aday[a] = l
	return _aday.get(u, [])


## Karar: {"ne": "al" | "ikame" | "vazgec", "u": alınacak ürün, "adet": 1-2, "neden": "pahali" | "butce"}
static func karar(tip: Dictionary, u: String, rng: RandomNumberGenerator, kalan: int) -> Dictionary:
	var r := oran(u)
	var f := Durum.satis(u)
	if f <= kalan and rng.randf() < kabul(tip, u, r):
		var n := 1
		# ucuzsa bir tane daha alır
		if r < AlimAyar.UCUZ_ESIK and not Gorsel.kg(u) and f * 2 <= kalan and rng.randf() < (AlimAyar.UCUZ_ESIK - r) * AlimAyar.UCUZ_IKI:
			n = 2
		return {"ne": "al", "u": u, "adet": n}
	var neden := "butce" if f > kalan else "pahali"
	if rng.randf() < float(profil(tip)["esneklik"]):
		var en := ""
		var en_p := 0.0
		for x: Array in adaylar(u):
			var v: String = x[0]
			var i := Durum.yuva_bul(v)
			if i < 0 or int(Durum.yuvalar[i]["adet"]) <= 0 or Gorsel.kg(v) != Gorsel.kg(u):
				continue
			var fv := Durum.satis(v)
			var rv := oran(v)
			if fv > kalan or (rv > r - AlimAyar.IKAME_FARK and fv > f * (1.0 - AlimAyar.IKAME_FARK)):
				continue
			var puan := float(x[1]) * kabul(tip, v, rv)
			if puan > en_p:
				en_p = puan
				en = v
		if en != "" and rng.randf() < en_p:
			return {"ne": "ikame", "u": en, "adet": 1, "neden": neden}
	return {"ne": "vazgec", "u": u, "adet": 0, "neden": neden}


## Fiyat ününe göre müşteri aralığı çarpanı
static func ara_carpan() -> float:
	return lerpf(AlimAyar.UN_ARA_PAHALI, AlimAyar.UN_ARA_UCUZ, Durum.fiyat_un / 100.0)


## Akşam: fiyat ünü fiyat ortalamasına ve fiyat yüzünden alınmayan ürünlere göre yavaşça değişir
static func un_guncelle(alinan: int, vazgec: int) -> int:
	var once := Durum.fiyat_un
	var oran_v := float(vazgec) / maxf(1.0, alinan + vazgec)
	var hedef := AlimAyar.UN_BASLANGIC + (100.0 - Durum.fiyat_endeksi()) * AlimAyar.UN_FIYAT - oran_v * AlimAyar.UN_VAZGEC
	Durum.fiyat_un = clampi(int(round(Durum.fiyat_un + (hedef - Durum.fiyat_un) * AlimAyar.UN_HIZ)), 0, 100)
	return Durum.fiyat_un - once
