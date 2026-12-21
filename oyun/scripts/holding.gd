class_name Holding
## Halil Holding: Halil Market büyüyünce zincir kurulur. Şehir haritası, mahalleler,
## şube müdürleri, ürün yelpazesi, fiyat politikası, merkez depo ve lojistik,
## rakip MegaMart ile pazar payı kapışması, haftalık olaylar ve unvanlar.
## Bütün hesap gün sonunda bir kez yapılır: oyun sırasında işlemciye yük yok.

const ZINCIR_FIYAT := 5000000       # 50.000 TL
const ZINCIR_SUBE := 2               # önce zincirsiz 2 şube açılmış olmalı
const KRAL_PAY := 70                 # şehir payı hedefi (%)

## Mahalleler: harita üstündeki yer (0-1), nüfus, gelir düzeyi, ne çok satar
static var MAHALLE := {
	"bizim": {"ad": "Bizim Mahalle", "nufus": 1.0, "gelir": "orta", "talep": [], "harita": Vector2(.47, .50), "sube": ""},
	"yesilova": {"ad": "Yeşilova", "nufus": .8, "gelir": "orta", "talep": ["gida", "kahvalti"], "harita": Vector2(.20, .26), "sube": "cami"},
	"carsi": {"ad": "Eski Çarşı", "nufus": 1.0, "gelir": "orta", "talep": ["sarkuteri", "gida"], "harita": Vector2(.70, .30), "sube": "carsi"},
	"irmak": {"ad": "Irmak Kenarı", "nufus": .9, "gelir": "yuksek", "talep": ["icecek", "atistirmalik"], "harita": Vector2(.28, .74), "sube": "sahil"},
	"kampus": {"ad": "Üniversite", "nufus": 1.1, "gelir": "dusuk", "talep": ["atistirmalik", "icecek"], "harita": Vector2(.83, .62), "sube": "kampus"},
	"sanayi": {"ad": "Sanayi", "nufus": .9, "gelir": "dusuk", "talep": ["gida", "icecek"], "harita": Vector2(.12, .55), "sube": "sanayi"},
	"merkez": {"ad": "Şehir Merkezi", "nufus": 1.6, "gelir": "yuksek", "talep": ["kisisel", "temizlik"], "harita": Vector2(.58, .80), "sube": "merkez"},
}
static var GELIR_AD := {"dusuk": "düşük gelir", "orta": "orta gelir", "yuksek": "yüksek gelir"}
static var KATEGORI := {"gida": "Gıda", "kahvalti": "Kahvaltılık", "atistirmalik": "Atıştırmalık", "icecek": "İçecek", "sarkuteri": "Şarküteri", "temizlik": "Temizlik", "kisisel": "Kişisel bakım"}
static var FIYAT_AD := {"ucuz": "Ucuz", "normal": "Normal", "pahali": "Pahalı"}
static var MUDUR_AD := ["Selim", "Gülay", "Barış", "Nermin", "Tarık", "Sevgi", "Ozan", "Hülya", "Cengiz", "Aslı", "Erkan", "Filiz"]

## Holding yatırımları (kuruş)
const DEPO_FIYAT := [8000000, 16000000, 30000000]     # merkez depo seviye 1-3
const DEPO_INDIRIM := [0.0, .08, .12, .15]
const KAMYON_FIYAT := 2000000
const KURYE_FIYAT := 3000000
const MARKA_FIYAT := 40000000
const KAMPANYA_FIYAT := 1500000
const BROSUR_FIYAT := 300000


# ---------- durum
static func h() -> Dictionary:
	if Durum.holding.is_empty():
		Durum.holding = {"zincir": false, "depo": 0, "kamyon": 0, "kurye": false, "marka": false, "pay": {}, "mega": {}, "kampanya": {}, "mod": [], "kira_carpan": 1.0, "maas_carpan": 1.0, "nufus": {}, "son_olay": 0, "ay_kar": 0, "ay_bas": 0, "kral": false, "mega_sayac": 0, "guclu": {}}
	return Durum.holding


static func zincir() -> bool:
	return bool(h().get("zincir", false))


## Zincir kurmadan markette en fazla 2 şube açılabilir
const ZINCIRSIZ_SUBE := 2


static func sube_alinabilir() -> bool:
	return zincir() or (Durum.mekan == "market" and Durum.subeler.size() < ZINCIRSIZ_SUBE)


static func zincir_kurulabilir() -> String:
	if Durum.mekan != "market":
		if not Durum.hikaye_bitti:
			return Dil.t("Gün 30'u bekle.")
		return Dil.t("Önce 30. güne ulaşıp Halil Market'e taşınmalısın.")
	if Durum.subeler.size() < ZINCIR_SUBE:
		return Dil.t("Önce %d şube aç (şu an %d).") % [ZINCIR_SUBE, Durum.subeler.size()]
	if Durum.para < ZINCIR_FIYAT:
		return Dil.t("Kasada %s gerek.") % Veri.tl(ZINCIR_FIYAT)
	return ""


static func zincir_kur(main: Node) -> bool:
	if zincir() or zincir_kurulabilir() != "":
		return false
	Durum.para -= ZINCIR_FIYAT
	var d := h()
	d["zincir"] = true
	d["ay_bas"] = Durum.gun
	d["son_olay"] = Durum.gun
	d["mega_sayac"] = 0
	# zincir kurulunca rakip de şehre gelir: ilk mağazasını merkeze açar
	(d["mega"] as Dictionary)["merkez"] = true
	unvan_kontrol(main)
	Durum.kaydet()
	return true


static func mahalle_of(sube_id: String) -> String:
	for m: String in MAHALLE:
		if MAHALLE[m]["sube"] == sube_id:
			return m
	return ""


static func pay(m: String) -> int:
	if m == "bizim":
		return clampi(Durum.pay + 20, 50, 95)
	return int((h()["pay"] as Dictionary).get(m, 0))


static func mega_var(m: String) -> bool:
	return bool((h()["mega"] as Dictionary).get(m, false))


static func nufus(m: String) -> float:
	return float(MAHALLE[m]["nufus"]) * float((h()["nufus"] as Dictionary).get(m, 1.0))


## Şehir payı: mahallelerin nüfusa göre ağırlıklı ortalaması
static func sehir_payi() -> int:
	var t := 0.0
	var w := 0.0
	for m: String in MAHALLE:
		t += pay(m) * nufus(m)
		w += nufus(m)
	return int(round(t / maxf(.01, w)))


static func indirim() -> float:
	return float(DEPO_INDIRIM[clampi(int(h().get("depo", 0)), 0, 3)]) + (.05 if bool(h().get("marka", false)) else 0.0)


## Lojistik: kendi minibüsün 1 şubeyi besler, her kamyon 2 şube daha
static func tasima_kapasitesi() -> int:
	return 1 + 2 * int(h().get("kamyon", 0))


# ---------- şube hesapları
static func sube(id: String) -> Dictionary:
	var d: Dictionary = Durum.subeler[id]
	if not d.has("fiyat"):
		d["fiyat"] = "normal"
	if not d.has("yelpaze"):
		d["yelpaze"] = []
	if not d.has("mudur"):
		d["mudur"] = {}
	if not d.has("adaylar"):
		d["adaylar"] = []
	return d


static func yelpaze_carpan(id: String) -> float:
	var m := mahalle_of(id)
	var c := 1.0
	for k: String in sube(id)["yelpaze"]:
		c += .10 if k in MAHALLE[m]["talep"] else .02
	return c


static func fiyat_carpan(id: String) -> Array:
	# [ciro çarpanı, kâr çarpanı]
	var m := mahalle_of(id)
	var g: String = MAHALLE[m]["gelir"]
	match str(sube(id)["fiyat"]):
		"ucuz":
			return [1.25, .78] if g != "yuksek" else [1.12, .78]
		"pahali":
			return [.78 if g != "yuksek" else .95, 1.30]
	return [1.0, 1.0]


static func mod_carpan(id: String) -> float:
	var c := 1.0
	for x: Dictionary in h()["mod"]:
		if str(x.get("sube", "")) == id or (str(x.get("sube", "")) == "*" ):
			c *= float(x["carpan"])
	return c


## Bir şubenin günlük brüt kârı (kuruş), masraf düşülmeden
static func sube_brut(main: Node, id: String) -> int:
	var d := sube(id)
	var m := mahalle_of(id)
	var b: float = main.sube_ciro(id)
	b *= yelpaze_carpan(id)
	var fc := fiyat_carpan(id)
	b *= float(fc[0]) * float(fc[1])
	# çarpanlar üst üste binip patlamasın: pay ve nüfus yumuşak etkiler
	b *= clampf(pay(m) / 70.0, .45, 1.2) * (.7 + .3 * nufus(m))
	var md: Dictionary = d["mudur"]
	b *= float(md.get("hiz", .8)) if not md.is_empty() else .8
	b *= 1.0 + indirim() * .5
	b *= mod_carpan(id)
	return int(b)


static func sube_masraf(main: Node, id: String) -> int:
	var md: Dictionary = sube(id)["mudur"]
	return int((main.sube_masraf(id) + int(md.get("maas", 0))) * float(h()["kira_carpan"]) * (float(h()["maas_carpan"]) if not md.is_empty() else 1.0))


## Müdür adayları: hız (satış), dürüstlük, maaş
static func aday_uret(main: Node, id: String) -> void:
	var l: Array = []
	for i in 3:
		var hz: float = snappedf(main.rng.randf_range(.85, 1.25), .01)
		var du: float = snappedf(main.rng.randf_range(.3, 1.0), .01)
		var ms := int((hz * 22000 + du * 14000) * main.rng.randf_range(.8, 1.1)) / 100 * 100
		l.append({"ad": MUDUR_AD[main.rng.randi() % MUDUR_AD.size()], "hiz": hz, "durust": du, "maas": ms})
	sube(id)["adaylar"] = l


static func mudur_yildiz(x: float, alt: float, ust: float) -> String:
	var n := clampi(int(round((x - alt) / (ust - alt) * 4.0)) + 1, 1, 5)
	return "★".repeat(n) + "☆".repeat(5 - n)


# ---------- gün sonu
## Şube kârlarını, pazar payını, rakibi ve süreli etkileri işler. Rapor satırlarını döndürür.
static func gun_sonu(main: Node, olaylar: Array) -> int:
	var d := h()
	var t := 0
	var kap := tasima_kapasitesi()
	var sira := 0
	var ids: Array = Durum.subeler.keys()
	# kârlıdan başla: kamyon yetmezse en az kazandıran şube mal bekler
	ids.sort_custom(func(a: String, b: String) -> bool: return main.sube_ciro(a) > main.sube_ciro(b))
	var mal_yok := []
	for id: String in ids:
		var br := sube_brut(main, id)
		if zincir() and sira >= kap:
			br = int(br * .55)
			mal_yok.append(Veri.SUBE[id]["ad"])
		sira += 1
		var n := int(round((br * main.rng.randf_range(.88, 1.12) - sube_masraf(main, id)) / 100.0)) * 100
		var md: Dictionary = sube(id)["mudur"]
		if not md.is_empty() and n > 0 and main.rng.randf() > float(md["durust"]) + .35:
			var k := n * 3 / 10 / 100 * 100
			n -= k
			olaylar.append(Dil.t("%s: kasada %s açık çıktı. Müdür %s'e güvenin sarsıldı.") % [Veri.SUBE[id]["ad"], Veri.tl(k), md["ad"]])
		sube(id)["son"] = n
		t += n
	if not mal_yok.is_empty():
		olaylar.append(Dil.t("Kamyonlar yetmedi: %s yarım mal ile çalıştı. Kamyon al.") % ", ".join(mal_yok))
	if not zincir():
		return t
	d["ay_kar"] = int(d.get("ay_kar", 0)) + t
	_pay_isle(main, olaylar)
	_mega_isle(main, olaylar)
	# süreli etkiler
	var kalan := []
	for x: Dictionary in d["mod"]:
		if int(x["bitis"]) > Durum.gun:
			kalan.append(x)
	d["mod"] = kalan
	unvan_kontrol(main, olaylar)
	return t


static func _pay_isle(main: Node, olaylar: Array) -> void:
	var d := h()
	var p: Dictionary = d["pay"]
	for m: String in MAHALLE:
		if m == "bizim":
			continue
		var sid: String = MAHALLE[m]["sube"]
		var biz := Durum.subeler.has(sid)
		var v := int(p.get(m, 0))
		if not biz:
			p[m] = 0
			continue
		if v <= 0:
			v = 40 if mega_var(m) else 55
		var hedef := 85.0
		var dg := .8
		if mega_var(m):
			dg -= 2.6
			hedef = 62.0
		var s := sube(sid)
		match str(s["fiyat"]):
			"ucuz":
				dg += 1.1
			"pahali":
				dg -= 1.2 if MAHALLE[m]["gelir"] != "yuksek" else .4
		dg += .3 * int(s.get("dekor", 0))
		if int((d["kampanya"] as Dictionary).get(m, 0)) >= Durum.gun:
			dg += 3.5
			hedef += 15.0
		if v > hedef and dg > 0:
			dg = .3
		p[m] = clampi(int(round(v + dg + main.rng.randf_range(-.6, .6))), 5, 95)
		# rakibi satın alma fırsatı: payın 72'yi aşınca (kampanya şart)
		if mega_var(m) and int(p[m]) >= 72:
			(d["guclu"] as Dictionary)[m] = true


static func _mega_isle(main: Node, olaylar: Array) -> void:
	var d := h()
	d["mega_sayac"] = int(d.get("mega_sayac", 0)) + 1
	if int(d["mega_sayac"]) < 5:
		return
	d["mega_sayac"] = 0
	# en kârlı şubenin mahallesine, yoksa boş bir mahalleye açılır
	var aday := ""
	var en := -1
	var kalkan: Dictionary = d.get("kalkan", {})
	for id: String in Durum.subeler:
		var m := mahalle_of(id)
		if not mega_var(m) and int(kalkan.get(m, 0)) < Durum.gun and int(sube(id).get("son", 0)) > en:
			en = int(sube(id).get("son", 0))
			aday = m
	if aday == "":
		for m: String in MAHALLE:
			if m != "bizim" and not mega_var(m) and int(kalkan.get(m, 0)) < Durum.gun:
				aday = m
				break
	if aday == "":
		return
	(d["mega"] as Dictionary)[aday] = true
	if (d["pay"] as Dictionary).has(aday) and int(d["pay"][aday]) > 0:
		d["pay"][aday] = maxi(10, int(d["pay"][aday]) - 12)
	olaylar.append(Dil.t("MegaMart %s mahallesine mağaza açtı! Oradaki payın düştü.") % MAHALLE[aday]["ad"])


static func mega_satin_fiyat(m: String) -> int:
	var sid: String = MAHALLE[m]["sube"]
	return int(Veri.SUBE[sid]["fiyat"]) * 3 / 2 if sid != "" else 50000000


static func mega_satin_al(m: String) -> bool:
	var f := mega_satin_fiyat(m)
	if not mega_var(m) or not bool((h()["guclu"] as Dictionary).get(m, false)) or Durum.para < f:
		return false
	Durum.para -= f
	(h()["mega"] as Dictionary).erase(m)
	(h()["guclu"] as Dictionary).erase(m)
	# satın alınan mahalleye MegaMart uzun süre dönemez
	if not h().has("kalkan"):
		h()["kalkan"] = {}
	h()["kalkan"][m] = Durum.gun + 45
	h()["pay"][m] = mini(95, int(h()["pay"].get(m, 50)) + 20)
	Durum.kaydet()
	return true


static func kampanya(m: String) -> bool:
	if Durum.para < KAMPANYA_FIYAT:
		return false
	Durum.para -= KAMPANYA_FIYAT
	(h()["kampanya"] as Dictionary)[m] = Durum.gun + 5
	Durum.kaydet()
	return true


static func brosur(m: String) -> bool:
	if Durum.para < BROSUR_FIYAT or int((h()["pay"] as Dictionary).get(m, 0)) <= 0:
		return false
	Durum.para -= BROSUR_FIYAT
	h()["pay"][m] = mini(95, int(h()["pay"][m]) + 3)
	Durum.kaydet()
	return true


# ---------- unvanlar
static var UNVANLAR := [["Market Sahibi", "Halil Market'i açtın."], ["Zincir Sahibi", "Halil Zinciri'ni kurdun."], ["Bölge Patronu", "Dört şuben ve merkez deponla şehrin yarısı seni tanıyor."], ["Şehrin Perakende Kralı", "Şehir payı %70'i geçti."]]


static func unvan_kontrol(main: Node, olaylar: Array = []) -> void:
	var u := ""
	if Durum.mekan == "market":
		u = "Market Sahibi"
	if zincir():
		u = "Zincir Sahibi"
	if zincir() and Durum.subeler.size() >= 4 and int(h()["depo"]) >= 1:
		u = "Bölge Patronu"
	if zincir() and sehir_payi() >= KRAL_PAY:
		u = "Şehrin Perakende Kralı"
	var sira := ["", "Usta Bakkal", "Market Sahibi", "Zincir Sahibi", "Bölge Patronu", "Şehrin Perakende Kralı"]
	if u != "" and sira.find(u) > sira.find(Durum.unvan):
		Durum.unvan = u
		olaylar.append(Dil.t("Yeni unvan: %s!") % Dil.t(u))
		if u == "Şehrin Perakende Kralı" and not bool(h()["kral"]):
			h()["kral"] = true
			h()["kral_sahne"] = true


# ---------- haftalık olaylar (akşam, Kerem Bey haber getirir)
static func olay_bekliyor() -> bool:
	return zincir() and not Durum.subeler.is_empty() and Durum.gun - int(h()["son_olay"]) >= 7


## Hikâye ekranı için: [sayfalar, seçenekler]
static func olay_hazirla(main: Node) -> Array:
	var d := h()
	d["son_olay"] = Durum.gun
	var ids: Array = Durum.subeler.keys()
	var sid: String = ids[main.rng.randi() % ids.size()]
	var sad: String = Veri.SUBE[sid]["ad"]
	var havuz := ["fabrika", "baskin", "kira", "zam", "mufettis", "festival", "mega_indirim"]
	var ne: String = havuz[main.rng.randi() % havuz.size()]
	var bedel := maxi(500000, int(main.sube_ciro(sid)) * 2 / 100 * 100)
	match ne:
		"fabrika":
			return [[[Dil.t("Sanayide fabrika"), Dil.t("Kerem Bey haberi getirdi: \"Sanayi bölgesine büyük bir fabrika açılıyor. Yüzlerce işçi demek. MegaMart da kokusunu aldı.\""), "mudur"]],
				[[Dil.t("Sanayiye yatırım yap (%s)") % Veri.tl(bedel), Dil.t("Sanayinin nüfusu arttı, oradaki şube daha çok satacak."), func() -> void:
					if Durum.para >= bedel:
						Durum.para -= bedel
						d["nufus"]["sanayi"] = float(d["nufus"].get("sanayi", 1.0)) * 1.3],
				[Dil.t("Şimdilik bekle"), Dil.t("MegaMart sanayiye göz dikti."), func() -> void:
					d["mega_sayac"] = 5]]]
		"baskin":
			return [[[Dil.t("Su baskını"), Dil.t("Kerem Bey telefonda: \"%s'nin deposunu su bastı! Mallar ıslandı.\"") % sad, "mudur"]],
				[[Dil.t("Sigortacıyı çağır (%s)") % Veri.tl(bedel), "", func() -> void:
					if Durum.para >= bedel:
						Durum.para -= bedel
						(d["mod"] as Array).append({"sube": sid, "carpan": 0.0, "bitis": Durum.gun + 1})
						main.arayuz.bildir(Dil.t("Sigortacı geldi, şube bir günde toparlandı."), Color("2c8a55"), 6.0)
					else:
						(d["mod"] as Array).append({"sube": sid, "carpan": .4, "bitis": Durum.gun + 3})
						main.arayuz.bildir(Dil.t("Kasada para yetmedi: şube üç gün yarım çalışacak."), Arayuz.KIRMIZI, 6.0)],
				[Dil.t("Kendimiz halledelim"), Dil.t("Şube üç gün yarım çalışacak."), func() -> void:
					(d["mod"] as Array).append({"sube": sid, "carpan": .4, "bitis": Durum.gun + 3})]]]
		"kira":
			return [[[Dil.t("Kira zammı"), Dil.t("Kerem Bey: \"Belediye ticari kiralara yüzde on beş zam yapıyor. Mülk sahipleri de hemen sıraya girdi.\""), "mudur"]],
				[[Dil.t("Kabul et"), Dil.t("Şube kiraları %15 arttı."), func() -> void:
					d["kira_carpan"] = float(d["kira_carpan"]) * 1.15],
				[Dil.t("Pazarlık et"), "", func() -> void:
					if main.rng.randf() < .5:
						main.arayuz.bildir(Dil.t("Pazarlık tuttu: kiralar aynı kaldı!"), Color("2c8a55"), 6.0)
					else:
						d["kira_carpan"] = float(d["kira_carpan"]) * 1.25
						main.arayuz.bildir(Dil.t("Pazarlık ters tepti: kiralar %25 arttı."), Arayuz.KIRMIZI, 6.0)]]]
		"zam":
			return [[[Dil.t("Zam talebi"), Dil.t("Şube çalışanları bir mektup yazmış: \"Fiyatlar arttı, maaşlarımız yetmiyor.\" Kerem Bey: \"Haklılar ama karar senin.\""), "mudur"]],
				[[Dil.t("Zammı ver"), Dil.t("Şube personeli mutlu, maaşlar %10 arttı."), func() -> void:
					d["maas_carpan"] = float(d["maas_carpan"]) * 1.10
					for x: String in Durum.subeler:
						var md: Dictionary = sube(x)["mudur"]
						if not md.is_empty():
							md["hiz"] = minf(1.3, float(md["hiz"]) + .03)],
				[Dil.t("Reddet"), Dil.t("%s'de bir günlük iş bırakma oldu.") % sad, func() -> void:
					(d["mod"] as Array).append({"sube": sid, "carpan": 0.0, "bitis": Durum.gun + 1})]]]
		"mufettis":
			var hazir := Durum.subeler.keys().all(func(x: String) -> bool: return int(sube(x).get("dekor", 0)) >= 1 and not (sube(x)["mudur"] as Dictionary).is_empty())
			return [[[Dil.t("Müfettiş geliyor"), Dil.t("Kerem Bey: \"Bakanlık müfettişi bu hafta şubeleri gezecek. Müdürü olmayan, bakımsız şube ceza yer.\""), "mudur"]],
				[[Dil.t("Hazırlık yaptır (%s)") % Veri.tl(bedel), Dil.t("Şubeler pırıl pırıl, denetim sorunsuz geçti."), func() -> void:
					Durum.para -= mini(bedel, maxi(0, Durum.para))
					Durum.itibar = mini(100, Durum.itibar + 3)],
				[Dil.t("Şansımıza güvenelim"), "", func() -> void:
					if hazir:
						Durum.itibar = mini(100, Durum.itibar + 5)
						main.arayuz.bildir(Dil.t("Müfettiş şubeleri çok beğendi. İtibar arttı!"), Color("2c8a55"), 6.0)
					else:
						Durum.para -= bedel * 2
						main.arayuz.bildir(Dil.t("Müfettiş eksik buldu: %s ceza.") % Veri.tl(bedel * 2), Arayuz.KIRMIZI, 6.0)]]]
		"festival":
			var fid: String = "sahil" if Durum.subeler.has("sahil") else sid
			return [[[Dil.t("Festival"), Dil.t("Kerem Bey: \"Hafta sonu %s civarında festival var. Bir stant açarsak kapış kapış gider.\"") % MAHALLE[mahalle_of(fid)]["ad"], "mudur"]],
				[[Dil.t("Stant aç (%s)") % Veri.tl(bedel / 2), Dil.t("%s iki gün iki kat sattı.") % Veri.SUBE[fid]["ad"], func() -> void:
					Durum.para -= mini(bedel / 2, maxi(0, Durum.para))
					(d["mod"] as Array).append({"sube": fid, "carpan": 2.0, "bitis": Durum.gun + 2})],
				[Dil.t("Gerek yok"), "", func() -> void:
					pass]]]
	# MegaMart dev indirim
	return [[[Dil.t("MegaMart indirimde"), Dil.t("Kerem Bey gazeteyi masaya bıraktı: \"MegaMart her şeyde yüzde otuz indirim başlattı. Bütün şehre afiş asmışlar.\""), "mudur"]],
		[[Dil.t("Biz de kampanya yapalım (%s)") % Veri.tl(bedel), Dil.t("Karşı kampanya: payımız korundu."), func() -> void:
			Durum.para -= mini(bedel, maxi(0, Durum.para))
			for m: String in MAHALLE:
				if (d["pay"] as Dictionary).has(m) and int(d["pay"][m]) > 0:
					(d["kampanya"] as Dictionary)[m] = Durum.gun + 3],
		[Dil.t("Bekleyelim, geçer"), Dil.t("Bütün şubelerde pay düştü."), func() -> void:
			for m: String in MAHALLE:
				if (d["pay"] as Dictionary).has(m) and int(d["pay"][m]) > 0:
					d["pay"][m] = maxi(5, int(d["pay"][m]) - 8)]]]


## Her 30 günde bir aylık rapor sayfası
static func ay_raporu_bekliyor() -> bool:
	return zincir() and Durum.gun - int(h()["ay_bas"]) >= 30


static func ay_raporu(main: Node) -> Array:
	var d := h()
	var en := ""
	var enk := -999999999
	for id: String in Durum.subeler:
		if int(sube(id).get("son", 0)) > enk:
			enk = int(sube(id).get("son", 0))
			en = Veri.SUBE[id]["ad"]
	var t := Dil.t("Son 30 günde şubelerden toplam kâr: %s\nŞube sayısı: %d · Şehir payı: %%%d\nEn çok kazandıran: %s\nMegaMart'ın mağazası: %d mahalle") % [Veri.tl(int(d["ay_kar"])), Durum.subeler.size(), sehir_payi(), en if en != "" else "-", (d["mega"] as Dictionary).size()]
	d["ay_kar"] = 0
	d["ay_bas"] = Durum.gun
	return [[Dil.t("Aylık rapor"), t, "mudur"]]


static func kral_sahnesi() -> Array:
	return [[Dil.t("Şehrin kralı"), Dil.t("Şehrin dörtte üçü artık alışverişini Halil Zinciri'nden yapıyor. MegaMart'ın genel müdürü son mağazasını kapatırken eline bir kart tutuşturdu: \"Tebrikler. Sizi hafife aldık.\""), "mudur"],
		[Dil.t("Halil Dede"), Dil.t("Akşam Halil Dede merkez deponun önünde bekliyordu. Elinde o eski köstekli saat vardı.\n\n\"Bir rafla başladın evlat. Bak, bütün şehir senin tezgâhın oldu. Ama unutma: müşteriye önce selam, sonra hesap.\""), "dede"],
		[Dil.t("Oyun bitmedi"), Dil.t("Halil Zinciri büyümeye devam ediyor. Şubeleri geliştir, MegaMart'ın kalan mağazalarını devral, kasada kalmayı da unutma!"), "dede"]]
