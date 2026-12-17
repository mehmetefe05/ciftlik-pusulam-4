extends Node3D
## Oyun akışı: sabah hazırlık -> dükkân açık -> kapanış. Parçaları birbirine bağlar.

var dukkan: Dukkan
var kasa: Kasa
var raf: Raf
var arayuz: Arayuz
var hal := "menu"          # menu, hazirlik, acik, kapaniyor, bitti
var zaman := 0.0
var musteriler: Array[Musteri] = []
var sira: Array[Musteri] = []
var kasadaki: Musteri
var gunluk := {}
var rng := RandomNumberGenerator.new()
var _dogum := 2.0
var _kayit := 0.0
var _parmaklar := {}
var _son_tip := -1
var bot := false


func _ready() -> void:
	var arg := OS.get_cmdline_user_args()
	if "selftest" in arg or "ekran" in arg:
		Durum.yol = "user://test_kayit.json"
		Durum.sifirla()
		Durum.efekt = false
		Durum.muzik = false
		Ses.ayar()
		rng.seed = 7
	else:
		rng.randomize()
	dukkan = Dukkan.new()
	add_child(dukkan)
	dukkan.kur()
	raf = Raf.new()
	add_child(raf)
	raf.kur(self)
	kasa = Kasa.new()
	add_child(kasa)
	arayuz = Arayuz.new()
	add_child(arayuz)
	arayuz.kur(self)
	kasa.kur(self)
	_gunluk_sifir()
	arayuz.menu_ac()
	if "selftest" in arg or "ekran" in arg:
		var t: Node = load("res://scripts/test.gd").new()
		t.main = self
		t.mod = "ekran" if "ekran" in arg else "test"
		add_child(t)


func _notification(ne: int) -> void:
	if ne in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST] and hal != "menu":
		Durum.kaydet()


func _gunluk_sifir() -> void:
	gunluk = {"ciro": 0, "maliyet": 0, "musteri": 0, "kacan": 0, "hata": 0, "zarar": 0}


func hedef() -> int:
	return 60000 + 8000 * (mini(Durum.gun, 25) - 1)


func saat() -> float:
	return minf(Veri.SAAT_KAPA, Veri.SAAT_AC + (Veri.SAAT_KAPA - Veri.SAAT_AC) * zaman / Veri.GUN_SURE)


# ---------- gün akışı
func sabah() -> void:
	hal = "hazirlik"
	zaman = 0.0
	_gunluk_sifir()
	dukkan.saat(8.0)
	raf.yenile()
	for i in 20:
		dukkan.yuva_say(i)
	sahne("raf")
	arayuz.ana_yer("Kepengi\nkaldır", false)
	arayuz.ana.disabled = false


func ana_dugme() -> void:
	if hal == "hazirlik":
		hal = "acik"
		Ses.cal("kepenk")
		_dogum = 1.2
		arayuz.ana.visible = false
		sahne("kasa")
		Durum.kaydet()
	elif kasa.hal == "okut":
		kasa.odeme_al()


func gun_sonu() -> void:
	hal = "bitti"
	arayuz.ipucu("")
	arayuz.el_goster(Vector3.INF, Vector3.INF)
	var bos := raf.bekleyen("raf") + raf.bekleyen("dolap")
	var bayat := 0
	for u: String in ["ekmek", "simit"]:
		var i := Durum.yuva_bul(u)
		bayat += (int(Durum.yuvalar[i]["adet"]) + int(Durum.depo.get(u, 0))) * int(Veri.URUN[u]["alis"])
		Durum.yuvalar[i]["adet"] = 0
		Durum.depo[u] = 0
	# bayat ekmeğin %70'ini fırın geri alır
	var bayat_tum := bayat
	bayat = bayat * 3 / 10
	Durum.para += bayat_tum - bayat
	var kira := 6000 + 800 * (Durum.gun - 1)
	Durum.para -= kira
	var y := [int(gunluk["ciro"]) >= hedef(), int(gunluk["kacan"]) == 0, int(gunluk["hata"]) == 0 and bos == 0]
	for k: bool in y:
		if k:
			Durum.yildiz += 1
	var s := gunluk.duplicate()
	s["gun"] = Durum.gun
	s["yildiz"] = y
	s["kira"] = kira
	s["zarar"] = int(gunluk["zarar"]) + bayat
	s["kar"] = int(gunluk["ciro"]) - int(gunluk["maliyet"]) - kira - int(s["zarar"])
	s["toptanci"] = Durum.toptanci()
	Durum.gun += 1
	Durum.kaydet()
	Ses.cal("mutlu")
	arayuz.gun_sonu(s)


func sahne(v: String) -> void:
	if hal in ["menu", "bitti"]:
		return
	if v == "kasa" and kasa.hal == "nakit" and kasa.ustu > 0:
		v = "odeme"
	_birak_hepsi()
	dukkan.gec(v)
	arayuz.sahne_isaret("kasa" if v == "odeme" else v)
	for m in musteriler:
		m.soluk(v in ["raf", "dolap"])
	arayuz.nakit.visible = v == "odeme"
	arayuz.posp.visible = v == "kasa" and kasa.hal == "kart"


func _process(delta: float) -> void:
	if hal == "menu":
		return
	_kayit += delta
	if _kayit > 5.0:
		_kayit = 0.0
		Durum.kaydet()
	if hal in ["acik", "kapaniyor"]:
		zaman += delta
		dukkan.saat(saat())
		if hal == "acik":
			_dogum -= delta
			if _dogum <= 0.0 and musteriler.size() < 6 and sira.size() < 4:
				musteri_gelsin()
				var h := saat()
				var ara := lerpf(17.0, 8.5, clampf((Durum.gun - 1) / 14.0, 0, 1))
				if h > 18.6 and h < 20.2:
					ara *= .6
				_dogum = ara * rng.randf_range(.75, 1.25)
			if saat() >= Veri.SAAT_KAPA:
				hal = "kapaniyor"
		for m: Musteri in musteriler.duplicate():
			m.ilerle(delta)
		_sira_isle(delta)
		if hal == "kapaniyor" and musteriler.is_empty() and kasa.hal == "bos":
			gun_sonu()
			return
	_arayuz_isle()


func _arayuz_isle() -> void:
	arayuz.bilgi(Durum.gun, saat(), Durum.para, gunluk["ciro"], hedef(), hal != "hazirlik")
	var v := dukkan.gorunum
	arayuz.rozet_yaz("kasa", sira.size() + (1 if kasadaki else 0) if v in ["raf", "dolap"] else 0)
	arayuz.rozet_yaz("raf", raf.bekleyen("raf"))
	arayuz.rozet_yaz("dolap", raf.bekleyen("dolap"))
	if hal in ["acik", "kapaniyor"]:
		var g := kasa.hal == "okut" and kasa.kalan() == 0 and v == "kasa"
		if g and not arayuz.ana.visible:
			arayuz.ana_yer("Ödemeyi al", true)
		arayuz.ana.visible = g
	_ipucu()


func _ipucu() -> void:
	var v := dukkan.gorunum
	var t := ""
	var a := Vector3.INF
	var b := Vector3.INF
	if hal == "hazirlik":
		if v in ["raf", "dolap"]:
			var k := _ilk_koli(v)
			if k.is_empty():
				t = "Raflar dolu. Dolaba da bak, sonra kepengi kaldır." if v == "raf" else "Dolap dolu. Hazırsan kepengi kaldır."
			else:
				t = "Koliye dokunup aç, ürünü parlayan göze sürükle."
				if not Durum.gorulen.has("raf") and raf.tut.is_empty():
					a = (k["kok"] as Node3D).global_position + Vector3(0, .2, 0)
					b = dukkan.yuva_yeri(Durum.yuva_bul(k["u"])).origin + Vector3(0, .2, 0)
	elif v in ["kasa", "odeme"]:
		if kasa.hal == "okut":
			if kasa.kalan() > 0:
				if not Durum.gorulen.has("okut") and kasa.tut.is_empty():
					t = "Ürünü tutup kırmızı ışığın üstünden sağa kaydır."
					for e in kasa.esya:
						if not e["okundu"]:
							a = (e["n"] as Node3D).global_position + Vector3(0, .12, 0)
							b = Vector3(.62, 1.07, 0)
							break
				elif kasa.tut.has("u") and Veri.URUN[kasa.tut["u"]].get("agir", false):
					t = "Ağır ürün: iki parmakla daha kolay kalkar."
			elif kasa.m and kasa.m.poset_ister and not kasa.poset:
				t = "Poşet istiyor: poşetliğe dokun (+0,25 TL)."
				if not Durum.gorulen.has("poset"):
					a = Kasa.POSETLIK + Vector3(0, .25, 0)
					b = a + Vector3(0, .02, 0)
		elif kasa.hal == "nakit" and kasa.ustu > 0 and not Durum.gorulen.has("nakit"):
			t = "Çekmecedeki paralara dokun, üstünü tamamla."
		elif kasa.hal == "kart" and not Durum.gorulen.has("kart"):
			t = "Tutarı kuruşuyla yaz ve onayla."
	elif kasadaki or not sira.is_empty():
		t = "Kasada müşteri bekliyor!"
	arayuz.ipucu(t)
	arayuz.el_goster(a, b)


func _ilk_koli(v: String) -> Dictionary:
	for k: Dictionary in raf.koli[v]:
		if k["u"] != "":
			return k
	return {}


# ---------- müşteriler
func musteri_gelsin(zorla: Dictionary = {}) -> Musteri:
	var i := rng.randi() % Veri.TIPLER.size()
	if i == _son_tip:
		i = (i + 1) % Veri.TIPLER.size()
	_son_tip = i
	var t: Dictionary = Veri.TIPLER[i] if zorla.is_empty() else zorla["tip"]
	var m := Musteri.new()
	m.main = self
	add_child(m)
	m.kur(t, rng)
	if zorla.has("liste"):
		m.liste.assign(zorla["liste"])
	else:
		var n := rng.randi_range(1, clampi(2 + Durum.gun / 2, 2, 6))
		if t.get("cocuk", false):
			n = mini(n, 2)
		for k in n:
			m.liste.append(_urun_sec(t, m.liste))
	m.kartla = zorla.get("kart", rng.randf() < float(t["kart"]) * .8)
	m.poset_ister = zorla.get("poset", rng.randf() < float(t["poset"]))
	m.soluk(dukkan.gorunum in ["raf", "dolap"])
	musteriler.append(m)
	m.basla()
	Ses.cal("kapi")
	return m


func _urun_sec(t: Dictionary, var_olan: Array) -> String:
	var top := 0.0
	var l := {}
	var aksam := saat() > 18.5
	for i in Durum.yuvalar.size():
		var u: String = Durum.yuvalar[i]["urun"]
		var w: float = Veri.URUN[u]["w"]
		if i < 18:
			var kat := (i % 6) / 2
			w *= [1.3, 1.0, .8][kat]   # göz hizası daha çok satar
		if u == "ekmek" and aksam:
			w *= 1.8
		if t.get("cocuk", false) and not u in ["cips", "gazoz", "cikolata", "gofret", "ekmek", "cekirdek"]:
			w = 0.0
		if var_olan.has(u) and u != "ekmek":
			w *= .1
		l[u] = w
		top += w
	var r := rng.randf() * top
	for u: String in l:
		r -= l[u]
		if r <= 0:
			return u
	return "ekmek"


func siraya_gir(m: Musteri) -> void:
	sira.append(m)
	_sira_diz()


func _sira_diz() -> void:
	for i in sira.size():
		var y: Array[Vector3] = [Musteri.SIRA[mini(i, 3)]]
		sira[i].git(y)


func _sira_isle(delta: float) -> void:
	if kasadaki == null and kasa.hal == "bos" and not sira.is_empty():
		kasadaki = sira.pop_front()
		kasadaki.hal = "kasa"
		var y: Array[Vector3] = [Musteri.KASA_YER]
		kasadaki.git(y)
		_sira_diz()
	if kasadaki and kasa.hal == "bos" and kasadaki.vardi():
		kasa.baslat(kasadaki)
		var s: String = kasadaki.tip["soz"][rng.randi() % kasadaki.tip["soz"].size()]
		arayuz.soyle(kasadaki, s)
		if kasadaki.poset_ister:
			arayuz.balon[kasadaki]["kalici"] = "Bir de poşet alayım."
	for m: Musteri in sira.duplicate():
		arayuz._balon(m)
		m.sabir -= delta / m.sabir_sure
		if m.sabir <= 0:
			sira.erase(m)
			_sira_diz()
			musteri_kacti(m)
	if kasadaki and kasa.hal != "bos":
		kasadaki.sabir -= delta / m_sure(kasadaki)
		if kasadaki.sabir <= 0:
			var m := kasadaki
			kasadaki = null
			kasa.birak()
			musteri_kacti(m)


func m_sure(m: Musteri) -> float:
	return m.sabir_sure * 1.6


func musteri_kacti(m: Musteri, soz: String = "") -> void:
	gunluk["kacan"] += 1
	Durum.itibar = maxi(0, Durum.itibar - 2)
	for u in m.sepet:
		var y: Dictionary = Durum.yuvalar[Durum.yuva_bul(u)]
		if int(y["adet"]) < Veri.kapasite(u):
			y["adet"] = int(y["adet"]) + 1
			dukkan.yuva_say(Durum.yuva_bul(u))
		else:
			Durum.depo[u] = int(Durum.depo.get(u, 0)) + 1
	m.sepet.clear()
	m.sepeti_bosalt()
	arayuz.soyle(m, soz if soz != "" else Veri.KIZGIN[rng.randi() % Veri.KIZGIN.size()], true)
	Ses.cal("hata")
	m.cik(false)


func musteri_gitti(m: Musteri) -> void:
	arayuz.balon_sil(m)
	musteriler.erase(m)
	m.queue_free()


func urun_yok(m: Musteri, u: String) -> void:
	arayuz.soyle(m, "%s kalmamış!" % Veri.URUN[u]["ad"], true)


func raftan_alindi(_u: String) -> void:
	raf.yenile()


func raf_doldu(_u: String) -> void:
	Durum.gorulen["raf"] = true


func koli_acildi() -> void:
	pass


func okutuldu(_u: String) -> void:
	Durum.gorulen["okut"] = true


func zarar(k: int, _neden: String) -> void:
	gunluk["zarar"] += k


func satis_bitti(m: Musteri, net: int, kayip: int, hata: bool) -> void:
	kasadaki = null
	Durum.gorulen["kart" if m.kartla else "nakit"] = true
	if m.poset_ister:
		Durum.gorulen["poset"] = true
	Durum.para += net
	gunluk["ciro"] += net + kayip
	gunluk["zarar"] += kayip
	gunluk["musteri"] += 1
	for u in m.sepet:
		gunluk["maliyet"] += int(Veri.URUN[u]["alis"])
	if hata:
		gunluk["hata"] += 1
	else:
		Durum.itibar = mini(100, Durum.itibar + 1)
	arayuz.balon[m]["kalici"] = ""
	arayuz.soyle(m, Veri.MUTLU[rng.randi() % Veri.MUTLU.size()])
	arayuz.ucan("+" + Veri.tl(net), Color("9dffb0"), m.kafa() + Vector3(.5, -.1, 0))
	Ses.cal("mutlu")
	m.cik(true)


# ---------- dokunma
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_parmaklar[e.index] = e.position
			kasa.parmak = _parmaklar.size()
			if e.index == 0 and hal in ["hazirlik", "acik", "kapaniyor"] and not arayuz.ustunde(e.position):
				if dukkan.gorunum in ["kasa", "odeme"]:
					kasa.dokun(e.position)
				else:
					raf.dokun(e.position)
		else:
			_parmaklar.erase(e.index)
			kasa.parmak = _parmaklar.size()
			if e.index == 0:
				kasa.birakildi(e.position)
				raf.birakildi(e.position)
	elif e is InputEventScreenDrag and e.index == 0:
		kasa.surukle(e.position)
		raf.surukle(e.position)


func _birak_hepsi() -> void:
	if kasa.tut.has("n"):
		kasa.birakildi(Vector2(-999, -999))
	if raf.tut.has("n"):
		raf.birakildi(Vector2(-999, -999))
