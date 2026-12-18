class_name Olay
extends Node
## Hikâye ve senaryolar: zincir market, müdür, dede, zabıta, maç, bayram, kesinti, kar, zam, düğün, rozetler.

var main: Node
var bugun := ""              # bugünün senaryo kimliği
var _yapildi := {}           # bugün tetiklenen işler
var _kesinti := false
var dugun := {}              # {liste: {u: adet}, bitti, iptal}
var final_bekliyor := false
var son_mudur := ""
var kes_plan := Vector2.ZERO   # bu günün kesintisi (başlangıç, bitiş saati)
var zabita_saat := -1.0        # bugün zabıta gelecekse saati (habersiz denetim de olur)


func senaryo(g: int) -> Dictionary:
	if Veri.SENARYO.has(g) and not (g == 50 and Durum.hikaye_bitti):
		return Veri.SENARYO[g]
	if g > 50 and g % 5 == 0:
		var r := RandomNumberGenerator.new()
		r.seed = g * 7919
		var id: String = Veri.TEKRAR[r.randi() % Veri.TEKRAR.size()]
		for k: int in Veri.SENARYO:
			if Veri.SENARYO[k]["id"] == id:
				return Veri.SENARYO[k]
	# dede sınavını geçemediysen 10 gün sonra tekrar gelir
	if g in [30, 40] and Durum.olay.get("dede", "") == "tekrar":
		return Veri.SENARYO[20]
	return {}


func yarin() -> Dictionary:
	return senaryo(Durum.gun + 1)


# ---------- gün başı
func gun_basi() -> void:
	_yapildi = {}
	_kesinti = false
	dugun = {}
	var s := senaryo(Durum.gun)
	bugun = s.get("id", "")
	# 3-4 günde bir birkaç saatlik kesinti
	kes_plan = Vector2.ZERO
	var r := RandomNumberGenerator.new()
	r.seed = Durum.gun * 2711 + 5
	if bugun == "elektrik":
		kes_plan = Vector2(15.0, 16.5)
	elif bugun not in ["final", "dede"] and Durum.gun >= 4 and Durum.gun - int(Durum.olay.get("son_kes", 0)) >= r.randi_range(3, 4):
		var b := r.randf_range(10.5, 16.0)
		kes_plan = Vector2(b, b + r.randf_range(1.2, 2.4))
	# 8. günden sonra ara sıra habersiz zabıta denetimi
	zabita_saat = -1.0
	var zr := RandomNumberGenerator.new()
	zr.seed = Durum.gun * 4421 + 9
	if bugun == "zabita":
		zabita_saat = 13.0
	elif bugun == "" and Durum.gun >= 8 and zr.randf() < .14:
		zabita_saat = zr.randf_range(11.0, 17.0)
	main.dukkan.zincir_kur()
	if bugun == "":
		return
	main.arayuz.bildir("%s: %s" % [s["ad"], s["haber"]], Color("8c1812"), 8.0)
	match bugun:
		"acilis":
			Durum.pay = mini(Durum.pay, 48)
		"brosur":
			Durum.pay = maxi(5, Durum.pay - 5)
		"kart":
			Durum.pay = maxi(5, Durum.pay - 6)
		"dugun":
			_dugun_hazirla()
	Durum.kaydet()


func _dugun_hazirla() -> void:
	var l := {}
	for x: Array in [["gazoz", 18], ["kola", 12], ["ayran", 12], ["biskuvi", 10], ["cikolata", 10], ["gofret", 12], ["seker", 4], ["cay", 3]]:
		if Durum.urunler.has(x[0]) and l.size() < 4:
			l[x[0]] = x[1]
	if l.is_empty():
		l["ekmek"] = 15
	dugun = {"liste": l, "bitti": false, "iptal": false}


func dugun_hazir() -> bool:
	if dugun.is_empty() or dugun["bitti"] or dugun["iptal"]:
		return false
	for u: String in dugun["liste"]:
		if Durum.rafta(u) + int(Durum.depo.get(u, 0)) < int(dugun["liste"][u]):
			return false
	return true


func dugun_tutar() -> int:
	var t := 0
	for u: String in dugun.get("liste", {}):
		t += Durum.satis(u) * int(dugun["liste"][u])
	return t


## Malı önce depodan, yetmezse raftan alır
func dugun_gonder() -> bool:
	if not dugun_hazir():
		return false
	for u: String in dugun["liste"]:
		var n: int = dugun["liste"][u]
		var d := mini(n, int(Durum.depo.get(u, 0)))
		Durum.depo[u] = int(Durum.depo.get(u, 0)) - d
		n -= d
		if n > 0:
			var i := Durum.yuva_bul(u)
			Durum.yuvalar[i]["adet"] = int(Durum.yuvalar[i]["adet"]) - n
			main.dukkan.yuva_say(i)
		main.gunluk["maliyet"] += Durum.alis(u) * int(dugun["liste"][u])
	var t := dugun_tutar()
	var ikram := 30000
	Durum.para += t + ikram
	main.gunluk["ciro"] += t
	dugun["bitti"] = true
	Durum.itibar = mini(100, Durum.itibar + 5)
	Durum.pay = mini(95, Durum.pay + 4)
	rozet_ver("dugun")
	main.raf.yenile()
	Ses.cal("mutlu")
	main.arayuz.bildir("Düğün siparişi gitti: %s + %s ikram!" % [Veri.tl(t), Veri.tl(ikram)], Color("2c8a55"), 6.0)
	return true


# ---------- gün içi çarpanlar
func zincir_acik() -> bool:
	return Durum.zincir() == "acik"


func ara_carpan(h: float) -> float:
	var c := 1.0
	if zincir_acik():
		c *= lerpf(1.3, .85, Durum.pay / 100.0)
	if elektrik_yok():
		c *= 1.15
	match bugun:
		"acilis", "indirim":
			c *= 1.2
		"mac":
			if h > 17.5 and h < 20.5:
				c *= .5
		"kar":
			c *= .65
		"bayram":
			c *= .8
		"dede", "final":
			c *= .9
	if Durum.gun in [28, 29] and Durum.gun < 50:
		c *= 1.15
	return c


func talep(u: String, h: float) -> float:
	match bugun:
		"mac":
			if u in ["cekirdek", "cips", "gazoz", "kola"]:
				return 4.0 if h > 16.5 else 1.5
		"bayram":
			if u in ["seker", "cikolata", "kolonya", "gofret", "biskuvi"]:
				return 3.0
		"kar":
			if u in ["ekmek", "sut", "cay", "yumurta"]:
				return 2.2
		"elektrik":
			pass
	if elektrik_yok() and Veri.URUN[u]["yer"] in ["dolap", "dondurucu"]:
		return .3
	return 1.0


func cocuk_ihtimal() -> float:
	return .45 if bugun == "bayram" else 0.0


func acil_sure() -> float:
	return 25.0 if bugun == "kar" else Veri.ACIL_SURE


## Jeneratör varsa kesinti hissedilmez
func elektrik_yok() -> bool:
	return _kesinti and not Durum.var_mi("jenerator")


func kesinti_var() -> bool:
	return _kesinti


func _kes_basla() -> void:
	_kesinti = true
	Durum.olay["son_kes"] = Durum.gun
	Durum.say("kesinti")
	if Durum.var_mi("jenerator"):
		Ses.cal("kepenk", 1.6)
		main.dukkan.kesinti(false)
		main.arayuz.bildir("Mahallede elektrik kesildi ama jeneratör devrede, işler yürüyor!", Color("2c5f8a"), 6.0)
		return
	main.dukkan.kesinti(true)
	Ses.cal("hata")
	main.arayuz.bildir("Elektrik kesildi! Barkod okuyucu ve POS çalışmıyor: fiyatları elle gir, kart geçmez.", Color("3a3a44"), 7.0)


func _kes_bitir() -> void:
	_kesinti = false
	main.dukkan.kesinti(false)
	if Durum.var_mi("jenerator"):
		main.arayuz.bildir("Elektrik geldi, jeneratör sustu.", Color("2c5f8a"))
	else:
		main.arayuz.elle_kapat()
		main.arayuz.bildir("Elektrik geldi! Okuyucu yeniden çalışıyor.", Color("2c5f8a"), 5.0)


# ---------- gün içi tetikler
func isle(_d: float, h: float) -> void:
	if kes_plan != Vector2.ZERO:
		if not _yapildi.has("kes") and h > kes_plan.x:
			_yapildi["kes"] = true
			_kes_basla()
		if _kesinti and not _yapildi.has("gel") and h > kes_plan.y:
			_yapildi["gel"] = true
			_kes_bitir()
	if Durum.gun in Veri.MUDUR_GUN and not _yapildi.has("mudur") and h > (10.5 if Durum.gun == 5 else 13.0):
		_yapildi["mudur"] = true
		main.ozel_musteri("mudur", ["gofret" if Durum.urunler.has("gofret") else "ekmek"])
		main.arayuz.bildir("Ucuz Zincir'in müdürü Kerem Bey dükkâna geliyor…", Color("262b38"), 5.0)
	if zabita_saat > 0.0 and not _yapildi.has("zabita") and h > zabita_saat:
		_yapildi["zabita"] = true
		main.calisan_gelsin("zabita")
		main.arayuz.bildir("Zabıta memuru dükkâna girdi: raflar ve fiyatlar denetlenecek!", Color("8c1812"), 6.0)
	match bugun:
		"dede":
			if not _yapildi.has("dede") and h > 9.0:
				_yapildi["dede"] = true
				main.calisan_gelsin("dede")
			if not _yapildi.has("dost1") and h > 11.0:
				_yapildi["dost1"] = true
				main.ozel_musteri("ismail", ["cay"], Diyalog.DOSTLAR[0])
			if not _yapildi.has("dost2") and h > 15.0:
				_yapildi["dost2"] = true
				main.ozel_musteri("riza", ["seker"], Diyalog.DOSTLAR[1])
		"dugun":
			if not dugun.is_empty() and not dugun["bitti"] and not dugun["iptal"] and h > 19.0:
				dugun["iptal"] = true
				Durum.itibar = maxi(0, Durum.itibar - 3)
				main.arayuz.bildir("Düğün siparişi yetişmedi, Fatma Teyze başka yerden aldı.", Arayuz.KIRMIZI, 6.0)
			if not _yapildi.has("dugun_haber") and h > 9.0:
				_yapildi["dugun_haber"] = true
				main.arayuz.bildir("Düğün siparişi tablette (Mahalle sekmesi). 19:00'a kadar hazırla!", Color("8c1812"), 7.0)


## Fahiş fiyatlı ürünler (zabıta bunlara ceza yazar)
static func fahisler() -> Array:
	return Durum.urunler.filter(func(u: String) -> bool: return Durum.fiyat_yuzde(u) > Veri.FAHIS)


func zabita_karar() -> void:
	var bos := 0
	for v: String in Dukkan.RAFLAR:
		bos += main.raf.bekleyen(v)
	var fh := fahisler()
	var z: Personel = main.calisan.get("zabita")
	if bos == 0 and fh.is_empty():
		Durum.itibar = mini(100, Durum.itibar + 5)
		Durum.pay = mini(95, Durum.pay + 3)
		rozet_ver("zabita")
		if z:
			main.arayuz.soyle(z, Diyalog.ZABITA_IYI)
		main.arayuz.bildir("Zabıta denetimi geçildi! İtibar arttı.", Color("2c8a55"))
		return
	var c := mini(bos, 4) * 10000 + mini(fh.size(), 5) * 7500
	Durum.para -= c
	main.gunluk["zarar"] += c
	var neden := []
	if bos > 0:
		neden.append("%d boş göz" % bos)
	if not fh.is_empty():
		neden.append("%d fahiş fiyat (%s)" % [fh.size(), ", ".join(fh.slice(0, 3).map(func(u: String) -> String: return Veri.URUN[u]["ad"]))])
		Durum.itibar = maxi(0, Durum.itibar - 3)
	if z:
		main.arayuz.soyle(z, Diyalog.ZABITA_FIYAT if not fh.is_empty() else Diyalog.ZABITA_KOTU, true)
	main.arayuz.bildir("Zabıta cezası %s: %s." % [Veri.tl(c), " ve ".join(neden)], Arayuz.KIRMIZI, 7.0)


func mudur_sozu() -> String:
	var k := "mudur_ilk" if not Durum.olay.has("mudur") else ("mudur_onde" if Durum.pay > 56 else ("mudur_geride" if Durum.pay < 44 else "mudur_esit"))
	Durum.olay["mudur"] = true
	var l: Array = {"mudur_ilk": Diyalog.MUDUR_ILK, "mudur_onde": Diyalog.MUDUR_ONDE, "mudur_geride": Diyalog.MUDUR_GERIDE, "mudur_esit": Diyalog.MUDUR_ESIT}[k]
	son_mudur = Diyalog.sec(k, l)
	return son_mudur


# ---------- gün sonu
func gun_sonu(s: Dictionary) -> Array:
	var l := []
	var y: Array = s["yildiz"]
	var uc: bool = y[0] and y[1] and y[2]
	var hedef: bool = y[0]
	var temiz := int(s["kacan"]) == 0
	if int(s["hata"]) == 0 and temiz:
		Durum.say("hatasiz")
	if uc:
		Durum.say("uc_yildiz")
	match bugun:
		"dede":
			var d: Personel = main.calisan.get("dede")
			if int(s["hata"]) == 0 and temiz:
				Durum.unvan = "Usta Bakkal"
				Durum.olay["dede"] = "tamam"
				Durum.itibar = mini(100, Durum.itibar + 5)
				rozet_ver("usta")
				l.append("Halil Dede: \"%s\" Unvanın: Usta Bakkal!" % Diyalog.DEDE_USTA[0])
				if d:
					main.arayuz.soyle(d, Diyalog.DEDE_USTA[1])
			else:
				Durum.olay["dede"] = "tekrar" if Durum.gun < 40 else "bitti"
				l.append("Halil Dede: \"%s\"" % Diyalog.sec("dede_t", Diyalog.DEDE_TEKRAR))
		"mac":
			if hedef:
				rozet_ver("mac")
		"bayram":
			if hedef:
				rozet_ver("bayram")
		"elektrik":
			if temiz:
				rozet_ver("elektrik")
		"kar":
			if temiz:
				rozet_ver("kar")
		"zam":
			Durum.zam = 110 if Durum.zam < 110 else Durum.zam
			l.append("Yarından itibaren toptancı fiyatları %10 daha pahalı.")
		"final":
			final_bekliyor = true
	# mahalle payı
	if zincir_acik() or bugun == "acilis":
		var once := Durum.pay
		var d := 1.2 * y.count(true) - 1.0 * int(s["kacan"]) + (Durum.itibar - 50) * .04 + (100.0 - Durum.fiyat_endeksi()) * .25 - 1.0
		if bugun == "indirim" or Durum.gun in [28, 29]:
			d -= 2.0
		Durum.pay = clampi(Durum.pay + int(round(d)), 5, 95)
		l.append("Mahalle payın: %%%d (%s%d)" % [Durum.pay, "+" if Durum.pay >= once else "", Durum.pay - once])
		if Durum.pay >= 70:
			rozet_ver("pay70")
	rozet_kontrol()
	return l


func rozet_kontrol() -> void:
	var c := Durum.sayac
	var k := {"siftah": c.get("musteri", 0) >= 1, "m100": c.get("musteri", 0) >= 100, "m500": c.get("musteri", 0) >= 500, "m1000": c.get("musteri", 0) >= 1000,
		"e100": c.get("ekmek", 0) >= 100, "e500": c.get("ekmek", 0) >= 500, "k25": c.get("kart", 0) >= 25, "v10": c.get("veresiye", 0) >= 10, "o5": c.get("odenen", 0) >= 5,
		"a5": c.get("acil", 0) >= 5, "s10": c.get("siparis", 0) >= 10, "h3": c.get("hatasiz", 0) >= 3, "y3": c.get("uc_yildiz", 0) >= 1, "y10": c.get("uc_yildiz", 0) >= 10,
		"c20": Durum.urunler.size() >= 20, "ekip": Durum.personel.size() >= 3, "sube1": Durum.subeler.size() >= 1, "sube5": Durum.subeler.size() >= 5}
	for r: String in k:
		if k[r]:
			rozet_ver(r)


func rozet_ver(r: String) -> void:
	if Durum.rozet.has(r):
		return
	Durum.rozet[r] = Durum.gun
	Durum.para += Veri.ROZET_ODUL
	var ad := r
	for x: Array in Veri.ROZET:
		if x[0] == r:
			ad = x[1]
	main.arayuz.bildir("Rozet: %s (+%s)" % [ad, Veri.tl(Veri.ROZET_ODUL)], Color("b8860b"), 5.0)
	main.dukkan.rozet_kur()


# ---------- final
func final_sayfalar() -> Array:
	var iyi := Durum.pay >= 50
	return [
		["Elli günün sonunda", "Sabah karşı köşede kamyonlar raf söküyordu. Ucuz Zincir'in kepengi indi, camına KİRALIK yazısı asıldı." if iyi else "Sabah karşı köşede kamyonlar raf söküyordu. Ucuz Zincir zarar edince mahalleden çekildi, kepengi indi."],
		["Kerem Bey'in vedası", "Müdür Kerem son kez dükkâna uğradı. \"Ben genel müdürlüğe 'bu mahallede tutunamayız' dedim. Mahalle size bağlıymış. Helal olsun.\""],
		["Halil Dede", "Akşamüstü kapı açıldı, Halil Dede bastonuyla içeri girdi. Uzun uzun raflara, tezgâha, mahalleliye baktı. Sonra cebinden köstekli saatini çıkardı."],
		["Köstekli saat", "\"Bu saat elli yıl bu tezgâhın üstünde durdu evlat. Artık zamanı senin. Dükkân emin ellerde.\"\n\nSaat artık kasanın yanında. Hikâye bitti ama dükkân açık: artık başka mahallelerde de bakkal açabilirsin."],
	]


func final_bitir() -> void:
	final_bekliyor = false
	Durum.hikaye_bitti = true
	Durum.esya["saat"] = true
	Durum.olay["final"] = Durum.gun
	Durum.kaydet()
	main.dukkan.zincir_kur()
	main.dukkan.esya_kur()
