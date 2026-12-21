class_name Dil
## Dil ve para birimi. Türkçe metin anahtardır; çeviriler res://dil/<kod>.json içinde.
## Seçilen dil user://dil.cfg'de saklanır, kayıttan bağımsızdır (yeni oyun dili sıfırlamaz).

const DILLER := ["tr", "en", "es", "pt", "de", "id"]
const AD := {"tr": "Türkçe", "en": "English", "es": "Español", "pt": "Português", "de": "Deutsch", "id": "Bahasa Indonesia"}
const ULKE := {"tr": "TL", "en": "US$", "es": "MX$", "pt": "R$", "de": "€", "id": "Rp"}
## adim: 25 kuruşun (oyunun en küçük adımı) yerel karşılığı, yerelin en küçük biriminde (cent, centavo, rupiah…)
## kupur: çekmecedeki paralar, yerel en küçük birimle; kagit: bu değer ve üstü kâğıt para
const PARA := {
	"tr": {"adim": 25, "ondalik": 2, "bin": ".", "kesir": ",", "on": "", "son": " TL", "kupur": [20000, 10000, 5000, 2000, 1000, 500, 100, 50, 25], "kagit": 500, "renk": ["a87d1f", "8d7430", "7f878c"]},
	"en": {"adim": 1, "ondalik": 2, "bin": ",", "kesir": ".", "on": "$", "son": "", "kupur": [2000, 1000, 500, 100, 25, 10, 5, 1], "kagit": 100, "renk": ["8a8f94", "8a8f94", "7f878c", "9a5a32"]},
	"es": {"adim": 20, "ondalik": 2, "bin": ",", "kesir": ".", "on": "$", "son": "", "kupur": [20000, 10000, 5000, 2000, 1000, 500, 200, 100, 20], "kagit": 2000, "renk": ["a87d1f", "8a8f94", "8a8f94", "8a8f94", "a8892f"]},
	"pt": {"adim": 5, "ondalik": 2, "bin": ".", "kesir": ",", "on": "R$ ", "son": "", "kupur": [5000, 2000, 1000, 500, 200, 100, 50, 10, 5], "kagit": 200, "renk": ["a87d1f", "8a8f94", "a8892f", "9a5a32"]},
	"de": {"adim": 1, "ondalik": 2, "bin": ".", "kesir": ",", "on": "", "son": " €", "kupur": [2000, 1000, 500, 200, 100, 50, 10, 5, 1], "kagit": 500, "renk": ["8a8f94", "a87d1f", "a8892f", "a8892f", "9a5a32"]},
	"id": {"adim": 100, "ondalik": 0, "bin": ".", "kesir": ",", "on": "Rp", "son": "", "kupur": [50000, 20000, 10000, 5000, 2000, 1000, 500, 200, 100], "kagit": 1000, "renk": ["9aa0a4", "9aa0a4", "9aa0a4"]},
}
const AYAR := "user://dil.cfg"

static var kod := "tr"
static var _s := {}
static var _tr: Translation
static var _asil := {}
static var _hazir := false
## Çevirisi bulunamayan metinler (test için)
static var eksik := {}
static var _ters := {}


static func basla() -> void:
	if _hazir:
		return
	_hazir = true
	var k := ""
	var c := ConfigFile.new()
	if c.load(AYAR) == OK:
		k = str(c.get_value("dil", "kod", ""))
	var e := OS.get_environment("DIL")
	if e != "":
		k = e
	else:
		# otomatik testler ve ekran görüntüleri DIL verilmezse Türkçe çalışır
		for a: String in ["selftest", "ekran", "kus", "portre", "pc"]:
			if a in OS.get_cmdline_user_args():
				k = "tr"
	if not k in DILLER:
		k = OS.get_locale_language()
		if not k in DILLER:
			k = "en"
	sec(k)


## Dili değiştirir ve kaydeder; ekranın yeniden kurulması çağırana kalır.
static func degistir(k: String) -> void:
	var c := ConfigFile.new()
	c.set_value("dil", "kod", k)
	c.save(AYAR)
	sec(k)


static func sec(k: String) -> void:
	kod = k
	_s = {}
	_ters = {}
	if k != "tr":
		var f := FileAccess.open("res://dil/%s.json" % k, FileAccess.READ)
		if f:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_s = j
	if _tr:
		TranslationServer.remove_translation(_tr)
		_tr = null
	if k != "tr":
		_tr = Translation.new()
		_tr.locale = k
		for a: String in _s:
			var v = _s[a]
			if v is String and not "{" in v:
				_tr.add_message(a, v)
				_ters[v] = a
		TranslationServer.add_translation(_tr)
	TranslationServer.set_locale(k)
	_agaclar()
	Veri.PARALAR = kupurler()


## Çevrilmiş metnin Türkçe aslı (bulunamazsa kendisi).
static func asil(s: String) -> String:
	return _ters.get(s, s)


## Türkçe metnin seçili dildeki karşılığı. {tl:N} yerine para yazılır.
static func t(s: String) -> String:
	if kod == "tr" or s == "":
		return s
	if not _s.has(s):
		if not eksik.has(s) and _turkce_mi(s):
			eksik[s] = true
		return s
	var v: String = _s[s]
	if "{tl:" in v:
		v = _tl_yerlestir(v)
	return v


## Çoğul biçim: çeviri "tekil||çoğul" yazılmışsa sayıya göre seçer.
static func tn(s: String, n: int) -> String:
	var v := t(s)
	if "||" in v:
		return v.get_slice("||", 0 if n == 1 else 1)
	return v


static func _tl_yerlestir(v: String) -> String:
	var r := ""
	var i := 0
	while true:
		var a := v.find("{tl:", i)
		if a < 0:
			break
		var b := v.find("}", a)
		r += v.substr(i, a - i) + Veri.tl(int(v.substr(a + 4, b - a - 4)))
		i = b + 1
	return r + v.substr(i)


static func _turkce_mi(s: String) -> bool:
	for c in "çğıöşüÇĞİÖŞÜ":
		if c in s:
			return true
	return false


## Cümle içindeki ürün adı: Almancada isim büyük harfle kalır.
static func ic(ad: String) -> String:
	if kod == "de":
		return ad
	if kod == "tr":
		return ad.to_lower().replace("i̇", "i")
	return ad.to_lower()


## Veri sabitleri yerinde çevrilir; Türkçe asılları saklanır ki dil değişince geri dönsün.
static func _agaclar() -> void:
	var l := agac_listesi()
	for i in l.size():
		var a = l[i]
		if not _asil.has(i):
			_asil[i] = a.duplicate(true)
		else:
			_geri(a, _asil[i])
		if kod != "tr":
			_cevir(a)


static func agac_listesi() -> Array:
	return [Diyalog.SELAM, Diyalog.HEP, Diyalog.SABAH, Diyalog.AKSAM, Diyalog.YENI, Diyalog.KESKE, Diyalog.TESEKKUR, Diyalog.KIZGIN, Diyalog.YOK, Diyalog.EKSIK, Diyalog.FAZLA_DURUST, Diyalog.VERESIYE, Diyalog.VERESIYE_OK, Diyalog.VERESIYE_RET, Diyalog.POSET, Diyalog.KART_YOK, Diyalog.POSET_UNUT, Diyalog.POSET_FAZLA, Diyalog.MARKET, Diyalog.GRUP, Diyalog.BULAMADIM, Diyalog.MUDUR_ILK, Diyalog.MUDUR_ONDE, Diyalog.MUDUR_GERIDE, Diyalog.MUDUR_ESIT, Diyalog.DEDE, Diyalog.DOSTLAR, Diyalog.DEDE_USTA, Diyalog.DEDE_TEKRAR, Diyalog.DEDIKODU_ZINCIR_IYI, Diyalog.DEDIKODU_ZINCIR_KOTU, Diyalog.DEDIKODU, Diyalog.YARIN, Diyalog.ELEKTRIK, Diyalog.JENERATOR, Diyalog.BAYRAM, Diyalog.PAHALI, Dukkan.MARKET_AD, Hikaye.ARK, Hikaye.MUDUR_ARK, Hikaye.AKSAM, Hikaye.MARKET_ACILIS, Holding.MAHALLE, Holding.GELIR_AD, Holding.KATEGORI, Holding.FIYAT_AD, Holding.MUDUR_AD, Holding.UNVANLAR, PC.OLCEK_AD, Personel.OZEL, Tablet.SEKME, Tablet.TOPLU_AD, Veri.URUN, Veri.BIRIM, Veri.BIRIM_M, Veri.GELISTIRME, Veri.PERSONEL, Veri.GOREV, Veri.TIPLER, Veri.KOZMETIK, Veri.SENARYO, Veri.ROZET, Veri.SUBE]


static func _cevir(a) -> void:
	if a is Dictionary:
		for k in a:
			var v = a[k]
			if v is String:
				a[k] = t(v)
			elif v is Array or v is Dictionary:
				_cevir(v)
	elif a is Array:
		for i in a.size():
			var v = a[i]
			if v is String:
				a[i] = t(v)
			elif v is Array or v is Dictionary:
				_cevir(v)


static func _geri(a, asil) -> void:
	if a is Dictionary:
		for k in asil:
			var v = asil[k]
			if v is String:
				a[k] = v
			elif v is Array or v is Dictionary:
				_geri(a[k], v)
	elif a is Array:
		for i in asil.size():
			var v = asil[i]
			if v is String:
				a[i] = v
			elif v is Array or v is Dictionary:
				_geri(a[i], v)


# ---------------------------------------------------------------- para

static func p() -> Dictionary:
	return PARA[kod]


## İç tutar (kuruş) -> yerel en küçük birim
static func yerel(k: int) -> int:
	return int(round(float(k) * p()["adim"] / 25.0))


## Yerel en küçük birim -> iç tutar (25 kuruşun katına yuvarlanır)
static func icten(y: int) -> int:
	return int(round(float(y) / p()["adim"])) * 25


## Çekmecedeki paralar, iç tutar olarak, büyükten küçüğe
static func kupurler() -> Array[int]:
	var l: Array[int] = []
	for y: int in p()["kupur"]:
		l.append(y * 25 / int(p()["adim"]))
	return l


static func kagit_mi(k: int) -> bool:
	return yerel(k) >= int(p()["kagit"])


static func kagit_sayisi() -> int:
	var n := 0
	for k: int in Veri.PARALAR:
		if kagit_mi(k):
			n += 1
	return n


## Para dokusu: Türkçede eski adlar, diğer dillerde yerel değerle
static func para_doku(k: int) -> String:
	if kod == "tr":
		return ("para_%d" % (k / 100)) if k >= 500 else ("madeni_%d" % k)
	return ("para_%d" % yerel(k)) if kagit_mi(k) else ("madeni_%d" % yerel(k))


static func _madeni_sira(k: int) -> int:
	return Veri.PARALAR.find(k) - kagit_sayisi()


## Madeni para yarıçapı: büyük değerli olan büyük
static func madeni_r(k: int) -> float:
	return maxf(.034, .050 - _madeni_sira(k) * .0045)


static func madeni_renk(k: int) -> Color:
	var l: Array = p()["renk"]
	return Color(l[clampi(_madeni_sira(k), 0, l.size() - 1)])


## Binlik ayraçlı sayı, para işareti olmadan
static func sayi(k: int) -> String:
	var d := p()
	var y := yerel(k)
	var eksi := y < 0
	y = absi(y)
	var bol := 100 if int(d["ondalik"]) == 2 else 1
	var tam := str(y / bol)
	var s := ""
	while tam.length() > 3:
		s = d["bin"] + tam.right(3) + s
		tam = tam.left(tam.length() - 3)
	s = tam + s
	if bol == 100 and y % 100 != 0:
		s += d["kesir"] + ("%02d" % (y % 100))
	return ("-" if eksi else "") + s


static func tl(k: int) -> String:
	var d := p()
	var s := sayi(absi(k))
	return ("-" if k < 0 else "") + d["on"] + s + d["son"]


## Elle girilen yazıya para işaretini ekler ("23,9" -> "23,9 TL")
static func isaretli(s: String) -> String:
	return p()["on"] + s + p()["son"]


static func kesir_isareti() -> String:
	return p()["kesir"]


## Elle girilen "23,9" -> iç tutar
static func elle(s: String) -> int:
	if s == "":
		return 0
	var ks: String = p()["kesir"]
	var a := s.get_slice(ks, 0).replace(p()["bin"], "")
	if int(p()["ondalik"]) == 0:
		return icten(int(a))
	var b := s.get_slice(ks, 1) if ks in s else ""
	b = (b + "00").left(2)
	return icten(int(a) * 100 + int(b))


## Doku yolu: dile özel sürüm varsa onu verir (res://dil/<kod>/tex/<ad>.png)
static func doku(ad: String) -> String:
	if kod != "tr":
		var y := "res://dil/%s/tex/%s.png" % [kod, ad]
		if ResourceLoader.exists(y):
			return y
	return "res://tex/%s.png" % ad
