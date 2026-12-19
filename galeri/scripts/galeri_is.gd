class_name GaleriIs
extends Node
## Galerinin işi (Aşama 2): satıcı gelir, araç göz kontrolüyle incelenir, pazarlık edilir,
## kasadan ödenir ve imzalanır; araç sahaya fiyat kartıyla dizilir; alıcı gelir, pazarlık,
## parayı makinede sayma ve imza. İtibar, sahadaki araçlar ve para kayda yazılır.

const KAYIT := "user://kayit.json"
const SATICI_YERI := Vector3(3.0, 0.0, -8.0)    # galeri merkezine göre (sahanın girişi)

var oyun: Oyun
var ui: TicaretUI
var rng := RandomNumberGenerator.new()
var itibar := 50
var araclar: Array = []          # sahadaki araçlar (sözlük); her birinin "yer" alanı park yeri sırası
var modeller := {}               # yer -> AracModel
var kartlar := {}                # yer -> Node3D (fiyat kartı)
var mesgul := false              # bir görüşme sürüyor
var sonraki_olay := 0.0          # oyun dakikası
var son_sonuc := ""              # testler için: son görüşmenin sonucu
var _kisi: Kisi
var _gecici_arac: AracModel
var _merkez := Vector3.ZERO
var _park_yerleri: Array = []
var para_masa: ParaMasa
var inceleme: AracInceleme      # kamerayla göz kontrolü sürerken dolu


func _init(o: Oyun) -> void:
	oyun = o
	name = "GaleriIs"


func _ready() -> void:
	rng.randomize()
	var g: Dictionary = oyun.kasaba.yer("galeri1")
	_merkez = Vector3(g["merkez"][0], 0, g["merkez"][1])
	_park_yerleri = g["park_yerleri"]
	ui = TicaretUI.new()
	oyun.hud.galeri_kok.add_child(ui)
	para_masa = ParaMasa.new()
	oyun.add_child(para_masa)
	var om: Dictionary = oyun.kasaba.yer("ofis_masa")
	var of: Dictionary = oyun.kasaba.yer("ofis")
	para_masa.kur(Vector3(om["p"][0], float(of["p"][1]) + 0.765, om["p"][2]),
		Vector3(of["p"][0] + 1.35, float(of["p"][1]) + 0.74, of["p"][2] + 1.05))
	para_masa.kamera = oyun.sabit_kamera
	ui.para_masa = para_masa
	ui.konustu.connect(func() -> void: _konus(2.6))
	ui.araclarim_dugme.pressed.connect(araclarim)
	ui.hizli_dugme.toggled.connect(func(b: bool) -> void: oyun.hiz_carpani = 8.0 if b else 1.0)
	ui.gun_dugme.pressed.connect(gunu_bitir)
	sonraki_olay = oyun.dakika + 3.0
	_itibar_yaz()


# ------------------------------------------------------------------ kayıt
func kaydet() -> void:
	if not oyun.kayit_kullan:
		return
	var d := {"para": oyun.para, "gun": oyun.gun, "dakika": oyun.dakika, "itibar": itibar, "araclar": araclar}
	var f := FileAccess.open(KAYIT, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func yukle() -> void:
	if not oyun.kayit_kullan or not FileAccess.file_exists(KAYIT):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(KAYIT))
	if not d is Dictionary:
		return
	oyun.para = int(d.get("para", oyun.para))
	oyun.gun = int(d.get("gun", 1))
	oyun.dakika = float(d.get("dakika", Oyun.ACILIS))
	itibar = int(d.get("itibar", 50))
	araclar = d.get("araclar", [])
	for a: Dictionary in araclar:
		a["yer"] = int(a["yer"])
		_sergile(a)
	oyun.hud.para_yaz(oyun.para)
	_itibar_yaz()


# ------------------------------------------------------------------ zaman ve olaylar
func _process(_dt: float) -> void:
	ui.gun_dugme.visible = oyun.mod == "galeri" and oyun.dakika >= Oyun.KAPANIS - 60.0 and not mesgul
	ui.alt_dugmeler.visible = oyun.mod == "galeri" and not mesgul
	if oyun.mod != "galeri" or mesgul or not oyun.olaylar_acik:
		return
	if oyun.dakika >= Oyun.KAPANIS:
		if ui.hizli_dugme.button_pressed:
			ui.hizli_dugme.button_pressed = false
		return
	if oyun.dakika < sonraki_olay:
		return
	sonraki_olay = oyun.dakika + rng.randf_range(12.0, 30.0)
	# alıcı mı satıcı mı: sahada kartlı araç varsa alıcı olasılığı fiyatlara bağlı
	var bos := bos_yer()
	var cekim := 0.0
	for a: Dictionary in araclar:
		if int(a["ilan"]) > 0:
			cekim += clampf(1.7 - float(a["ilan"]) / float(AracVeri.deger(a)), 0.08, 1.4)
	cekim *= lerpf(0.6, 1.4, itibar / 100.0)
	var alici_olas := clampf(cekim * 0.55, 0.0, 0.85)
	if not araclar.is_empty() and rng.randf() < alici_olas:
		alici_gorusmesi()
	elif bos >= 0:
		satici_gorusmesi()
	elif not araclar.is_empty() and rng.randf() < 0.5:
		alici_gorusmesi()


func bos_yer() -> int:
	for i in _park_yerleri.size():
		var dolu := false
		for a: Dictionary in araclar:
			if int(a["yer"]) == i:
				dolu = true
		if not dolu:
			return i
	return -1


func gunu_bitir() -> void:
	if mesgul:
		return
	mesgul = true
	await oyun.hud.karart(1.0)
	oyun.gun += 1
	oyun.dakika = Oyun.ACILIS
	oyun.ortam.saat_ayarla(oyun.dakika / 60.0)
	for a: Dictionary in araclar:
		a["kir"] = minf(float(a["kir"]) + 0.05, 0.8)
		_model_guncelle(a)
	sonraki_olay = oyun.dakika + 3.0
	kaydet()
	await oyun.hud.karart(0.0)
	oyun.hud.mesaj("Gün %d başladı" % oyun.gun, 3.0)
	mesgul = false


# ------------------------------------------------------------------ yardımcılar: kamera, kişi, para
func _gorusme_basla() -> void:
	mesgul = true
	oyun.hiz_carpani = 1.0
	ui.hizli_dugme.button_pressed = false
	oyun.hud.gezinme_goster(false)


func _gorusme_bitir() -> void:
	ui.kapat()
	if is_instance_valid(_kisi):
		_kisi.queue_free()
	_kisi = null
	if is_instance_valid(_gecici_arac):
		_gecici_arac.queue_free()
	_gecici_arac = null
	para_masa.temizle()
	oyun.hud.gezinme_goster(true)
	oyun.gorunume_gec(oyun.gorunum_i)
	mesgul = false
	kaydet()


func _para(degisim: int) -> void:
	oyun.para += degisim
	oyun.hud.para_yaz(oyun.para)


func _itibar(d: int) -> void:
	itibar = clampi(itibar + d, 0, 100)
	_itibar_yaz()


func _itibar_yaz() -> void:
	if ui:
		ui.itibar_etiket.text = "İtibar: %d" % itibar


## Aracın yerel çerçevesine göre kamera (p ve b araç yerelinde).
func _araca_bak(arac: Node3D, p: Vector3, b: Vector3, fov := 55.0) -> void:
	var t := arac.global_transform
	oyun.ozel_gorunum(t * p, t * b, fov, false)


func _masaya_gec() -> void:
	var v: Dictionary = oyun.gorunumler[3]
	oyun.ozel_gorunum(v["p"], v["b"], v["fov"], true)


const KADIN_MODELLER := ["fatma", "ayse", "zeynep", "nine", "selin", "derya"]
const KADIN_ISIMLER := ["Ayşe", "Fatma", "Zeynep", "Emine", "Hatice", "Elif", "Selin", "Merve", "Sevgi", "Gül"]
var _secilen_model := ""


## Görüşmedeki kişiyi seçer: karakter modeli ve ona uyan (kadın/erkek) isim.
func _kisi_sec() -> String:
	_secilen_model = Kisi.MODELLER[rng.randi_range(0, Kisi.MODELLER.size() - 1)]
	var kadin := KADIN_MODELLER.has(_secilen_model)
	var uygun: Array = []
	for i: String in AracVeri.ISIMLER:
		if KADIN_ISIMLER.has(i) == kadin:
			uygun.append(i)
	return uygun[rng.randi_range(0, uygun.size() - 1)]


func _kisi_yap() -> Kisi:
	if is_instance_valid(_kisi):
		_kisi.queue_free()
	if _secilen_model == "":
		_kisi_sec()
	_kisi = Kisi.yap(_secilen_model, rng)
	_secilen_model = ""
	oyun.add_child(_kisi)
	return _kisi


func _oynat(jest: String) -> void:
	if is_instance_valid(_kisi):
		_kisi.jest(jest)


func _konus(sure := 2.5) -> void:
	if is_instance_valid(_kisi):
		_kisi.konusuyor = sure


## Müşteriyi ofisteki sandalyeye oturtur (galericiye bakar).
func _kisiyi_oturt() -> void:
	var o: Dictionary = oyun.kasaba.yer("ofis")
	_kisi.otur(Vector3(o["p"][0] - 0.45, 0, o["p"][2] - 0.5), float(o["p"][1]) + 0.46, 0.0)
	var v: Dictionary = oyun.gorunumler[3]
	_kisi.bakis = v["p"]


func _kisiyi_araca_koy(arac: Node3D) -> void:
	var p := arac.global_transform * Vector3(-1.5, 0, -0.7)
	_kisi.ayakta(Vector3(p.x, 0.05, p.z), 0.0)
	var d := arac.global_position - _kisi.global_position
	_kisi.rotation.y = atan2(d.x, d.z)
	_kisi.bakis = oyun.sabit_kamera.global_position


# ------------------------------------------------------------------ sahadaki araçlar ve fiyat kartı
func _sergile(a: Dictionary) -> void:
	var yer: int = a["yer"]
	if modeller.has(yer):
		(modeller[yer] as Node3D).queue_free()
	var m := AracModel.yap(a["model"], Color(a["renk"]), a["kir"], a["pas"])
	oyun.add_child(m)
	var p: Array = _park_yerleri[yer]
	m.global_position = Vector3(p[0], 0.11, p[1])
	m.rotation.y = 0.0  # burnu yola
	m.add_child(Kasaba.golge_yap(m.sinir()))
	modeller[yer] = m
	_kart_yap(a)


func _model_guncelle(a: Dictionary) -> void:
	if modeller.has(a["yer"]):
		(modeller[a["yer"]] as AracModel).renk_degistir(Color(a["renk"]), a["kir"], a["pas"])


func _kart_yap(a: Dictionary) -> void:
	var yer: int = a["yer"]
	if kartlar.has(yer):
		(kartlar[yer] as Node3D).queue_free()
		kartlar.erase(yer)
	if int(a["ilan"]) <= 0 or not modeller.has(yer):
		return
	var m: AracModel = modeller[yer]
	var s := m.sinir()
	var kok := Node3D.new()
	m.add_child(kok)
	# arabanın önünde, yola bakan ayaklı fiyat panosu
	kok.position = Vector3(0.0, 0.0, s.position.z - 0.55)
	var ayak := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.75, 0.05)
	ayak.mesh = bm
	ayak.position = Vector3(0, 0.375, 0.02)
	ayak.material_override = Malzeme.palet
	kok.add_child(ayak)
	var taban := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(0.4, 0.04, 0.3)
	taban.mesh = tb
	taban.position = Vector3(0, 0.02, 0.02)
	taban.material_override = Malzeme.palet
	kok.add_child(taban)
	var lev := MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(0.66, 0.5, 0.03)
	lev.mesh = q
	lev.position = Vector3(0, 0.98, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.98, 0.96)
	mat.roughness = 0.6
	lev.material_override = mat
	kok.add_child(lev)
	var serit := MeshInstance3D.new()
	var sq := BoxMesh.new()
	sq.size = Vector3(0.66, 0.14, 0.035)
	serit.mesh = sq
	serit.position = Vector3(0, 1.17, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.78, 0.12, 0.14)
	serit.material_override = smat
	kok.add_child(serit)
	for yon in [-1.0, 1.0]:
		var ust := Label3D.new()
		ust.text = "SATILIK"
		ust.font = Arayuz.font()
		ust.font_size = 48
		ust.pixel_size = 0.0024
		ust.modulate = Color.WHITE
		ust.outline_size = 0
		ust.position = Vector3(0, 1.17, -0.02 * yon)
		ust.rotation.y = PI if yon > 0 else 0.0
		kok.add_child(ust)
		var f := ust.duplicate() as Label3D
		f.text = "₺ " + Hud.binlik(a["ilan"])
		f.font_size = 60
		f.modulate = Color(0.08, 0.1, 0.16)
		f.position = Vector3(0, 0.95, -0.02 * yon)
		kok.add_child(f)
		var y := ust.duplicate() as Label3D
		y.text = "%d • %s km" % [a["yil"], Hud.binlik(a["km"])]
		y.font_size = 30
		y.modulate = Color(0.3, 0.32, 0.36)
		y.position = Vector3(0, 0.81, -0.02 * yon)
		kok.add_child(y)
	kartlar[yer] = kok


func araclarim() -> void:
	if mesgul:
		return
	mesgul = true
	oyun.hud.gezinme_goster(false)
	while true:
		var c: Variant = await ui.liste(araclar)
		if not c is Array:
			break
		var a: Dictionary = araclar[c[1]]
		if c[0] == "fiyat":
			_araca_bak(modeller[a["yer"]], Vector3(-2.2, 1.6, -4.6), Vector3(0, 0.8, 0), 50.0)
			a["ilan"] = await ui.fiyat_belirle(a, AracVeri.tahmin(a))
			_kart_yap(a)
		elif c[0] == "yika":
			if oyun.para < 50:
				oyun.hud.mesaj("Yıkama için paran yetmiyor")
				continue
			_para(-50)
			a["kir"] = 0.02
			a["pas"] = float(a["pas"]) * 0.7
			_model_guncelle(a)
			oyun.hud.mesaj("%s yıkandı, pırıl pırıl" % a["ad"], 2.5)
	oyun.hud.gezinme_goster(true)
	oyun.gorunume_gec(oyun.gorunum_i)
	mesgul = false
	kaydet()


# ------------------------------------------------------------------ satıcı
func satici_gorusmesi(zorla: Dictionary = {}) -> void:
	if mesgul:
		return
	_gorusme_basla()
	var tip: Dictionary = zorla.get("tip", AracVeri.SATICILAR[rng.randi_range(0, AracVeri.SATICILAR.size() - 1)])
	var isim := _kisi_sec()
	var a: Dictionary = zorla.get("arac", AracVeri.uret(rng, maxi(oyun.para, 3000), tip))
	var gercek := AracVeri.deger(a)
	var iste := AracVeri.yuvarla(gercek * rng.randf_range(tip["iste"][0], tip["iste"][1]), 100)
	var en_az := AracVeri.yuvarla(gercek * float(tip["min"]), 100)
	var sabir: float = tip["sabir"]
	var sabir0 := sabir
	son_sonuc = ""

	var c: Variant = await ui.bildir("%s, %s satmak istiyor." % [isim, a["ad"]], ["Görüş", "Şimdi olmaz"])
	if c != "Görüş":
		son_sonuc = "gonderildi"
		_gorusme_bitir()
		return
	# araç sahaya gelir, satıcı yanında bekler
	_gecici_arac = AracModel.yap(a["model"], Color(a["renk"]), a["kir"], a["pas"])
	oyun.add_child(_gecici_arac)
	_gecici_arac.global_position = _merkez + SATICI_YERI + Vector3(0, 0.06, 0)
	_gecici_arac.rotation.y = -PI / 2
	_gecici_arac.add_child(Kasaba.golge_yap(_gecici_arac.sinir()))
	_kisi_yap()
	_kisiyi_araca_koy(_gecici_arac)
	_araca_bak(_gecici_arac, Vector3(-3.6, 1.7, -4.2), Vector3(0, 0.7, 0), 52.0)
	var soz: String = tip["giris"][rng.randi_range(0, tip["giris"].size() - 1)]
	var ek := ""
	if not (a["bilinen"] as Array).is_empty():
		ek = "Satıcı söylüyor: " + ", ".join(a["bilinen"])
	c = await ui.soru("%s • %s" % [isim, tip["tip"]], "“%s”" % soz,
		[["Göz kontrolü yap", "incele", Color(0.2, 0.42, 0.7, 0.95)], ["Hemen pazarlığa geç", "pazarlik"], ["İlgilenmiyorum", "vazgec"]],
		"%s\nİstediği: ₺ %s" % [AracVeri.kisa(a), Hud.binlik(iste)], ek)
	if c == "vazgec":
		son_sonuc = "vazgecildi"
		_gorusme_bitir()
		return
	if c == "incele":
		# kamerayla göz kontrolü: oyuncu arabanın etrafında döner, gördüğü kusurlar parlar ve listeye düşer
		inceleme = AracInceleme.new()
		oyun.add_child(inceleme)
		inceleme.kur(_gecici_arac, a, oyun.sabit_kamera)
		inceleme.bulundu.connect(func(satir: String) -> void:
			ui.incele_ekle(satir)
			ui.incele_tahmin(AracVeri.tahmin(a))
			oyun.dakika += 1.5)
		c = await ui.incele_paneli("Göz kontrolü: " + a["ad"], [], AracVeri.tahmin(a), iste)
		inceleme.bitir()
		inceleme.queue_free()
		inceleme = null
		if c == "vazgec":
			son_sonuc = "vazgecildi"
			_gorusme_bitir()
			return
	# ofiste pazarlık
	await _ofise_al()
	var onlarin := iste
	var bizim := AracVeri.yuvarla(minf(AracVeri.tahmin(a).x * 0.85, float(iste)), 100)
	var konusma := "Bu araba ₺ %s eder, daha aşağı olmaz." % Hud.binlik(iste) if tip.get("gizli", 0.0) > 0.0 else soz
	var anlasma := 0
	while true:
		var p := await ui.pazarlik("%s • %s" % [isim, a["ad"]], konusma, onlarin, bizim, Vector2i(100, maxi(oyun.para, 100)), true,
			sabir / sabir0)
		if p["eylem"] == "vazgec":
			son_sonuc = "vazgecildi"
			break
		if p["eylem"] == "kabul":
			if onlarin > oyun.para:
				konusma = "Kasanda o kadar para yok gibi görünüyor."
				continue
			anlasma = onlarin
			break
		var o: int = p["fiyat"]
		bizim = o
		if o >= onlarin:
			anlasma = o
			break
		if o >= en_az:
			var olas := 0.15 + 0.6 * float(o - en_az) / maxf(onlarin - en_az, 1.0)
			if rng.randf() < olas:
				anlasma = o
				konusma = "Tamam, anlaştık."
				break
			onlarin = maxi(en_az, AracVeri.yuvarla(onlarin - (onlarin - o) * 0.45, 100))
			sabir -= 1.0
			konusma = "Olmaz öyle. Son ₺ %s, daha inemem." % Hud.binlik(onlarin) if sabir <= 1.0 else "₺ %s olur, orta yolu bulalım." % Hud.binlik(onlarin)
			_oynat("hayir")
		else:
			sabir -= 2.0 if o < en_az * 0.8 else 1.0
			konusma = "Dalga mı geçiyorsun? Bu fiyata vermem." if o < en_az * 0.8 else "Yok, o fiyata olmaz."
			_oynat("hayir")
		if sabir <= 0.0:
			konusma = "Biz anlaşamayacağız, kolay gelsin."
			await ui.soru("%s gidiyor" % isim, "“%s”" % konusma, [["Tamam", "tamam"]])
			son_sonuc = "kacti"
			break
	if anlasma <= 0:
		_gorusme_bitir()
		return
	_oynat("evet")
	_paraya_bak()
	var odendi := await ui.odeme(anlasma, oyun.para, isim + "'e")
	if not odendi:
		son_sonuc = "vazgecildi"
		_gorusme_bitir()
		return
	_masaya_gec()
	var imzalandi := await ui.imza(_sozlesme(a, isim, "Galerici (sen)", anlasma, false))
	if not imzalandi:
		son_sonuc = "vazgecildi"
		_gorusme_bitir()
		return
	_para(-anlasma)
	a["alis"] = anlasma
	a["yer"] = bos_yer()
	a["gun"] = oyun.gun
	araclar.append(a)
	_sergile(a)
	if is_instance_valid(_gecici_arac):
		_gecici_arac.queue_free()
	_araca_bak(modeller[a["yer"]], Vector3(-2.2, 1.6, -4.6), Vector3(0, 0.8, 0), 50.0)
	a["ilan"] = await ui.fiyat_belirle(a, AracVeri.tahmin(a))
	_kart_yap(a)
	son_sonuc = "alindi"
	oyun.hud.mesaj("%s sahada, fiyat kartı asıldı" % a["ad"], 3.0)
	_gorusme_bitir()


func _parcaya_bak(parca: String) -> void:
	var ar := _gecici_arac
	var s := ar.sinir()
	var on := s.position.z
	match parca:
		"kaporta":
			_araca_bak(ar, Vector3(-2.3, 1.0, on - 1.6), Vector3(0, 0.6, on * 0.4), 55.0)
		"boya":
			_araca_bak(ar, Vector3(-3.0, 2.3, 0.6), Vector3(0, 1.0, 0.0), 50.0)
		"lastik":
			_araca_bak(ar, Vector3(-1.7, 0.55, on * 0.55 - 0.6), Vector3(-0.8, 0.35, on * 0.6), 50.0)
		"ic":
			_araca_bak(ar, Vector3(-1.35, 1.35, 0.25), Vector3(0.4, 0.85, -0.35), 62.0)
		"motor":
			_araca_bak(ar, Vector3(0.0, 2.0, on - 1.4), Vector3(0.0, 0.7, on * 0.55), 55.0)


func _ofise_al() -> void:
	await oyun.hud.karart(1.0, 0.25)
	_kisiyi_oturt()
	_masaya_gec()
	await oyun.hud.karart(0.0, 0.25)


# ------------------------------------------------------------------ alıcı
func alici_gorusmesi(zorla: Dictionary = {}) -> void:
	if mesgul or araclar.is_empty():
		return
	_gorusme_basla()
	son_sonuc = ""
	var tip: Dictionary = zorla.get("tip", AracVeri.tip_sec(rng, AracVeri.ALICILAR))
	var isim := _kisi_sec()
	# en cazip aracı seç
	var a: Dictionary = araclar[0]
	var en_iyi := -1.0
	for x: Dictionary in araclar:
		var puan := clampf(1.7 - float(x["ilan"]) / float(AracVeri.deger(x)), 0.05, 2.0) * rng.randf_range(0.7, 1.3)
		if puan > en_iyi:
			en_iyi = puan
			a = x
	var gercek := AracVeri.deger(a)
	var ilan: int = maxi(int(a["ilan"]), 100)
	var ust := AracVeri.yuvarla(gercek * float(tip["ust"]) * lerpf(0.92, 1.08, itibar / 100.0), 100)
	var b := AracVeri.yuvarla(mini(int(ilan * float(tip["ac"])), int(ust * 0.92)), 100)
	var sabir: float = tip["sabir"]
	var sabir0 := sabir
	var yalan := false

	var c: Variant = await ui.bildir("%s, sahadaki %s ile ilgileniyor." % [isim, a["ad"]], ["Görüş", "Şimdi olmaz"])
	if c != "Görüş":
		son_sonuc = "gonderildi"
		_gorusme_bitir()
		return
	var model: Node3D = modeller[a["yer"]]
	_kisi_yap()
	_kisiyi_araca_koy(model)
	_araca_bak(model, Vector3(-3.4, 1.6, -4.4), Vector3(0, 0.7, 0), 50.0)
	var soz: String = tip["giris"][rng.randi_range(0, tip["giris"].size() - 1)]
	var not_ := ""
	if tip.get("detayci", false):
		# detaycı gizli bir kusuru bulabilir
		for kus: Dictionary in a["kusurlar"]:
			if kus["parca"] == "gizli" and rng.randf() < 0.5:
				not_ = "Müşteri inceledi: “%s, bunu bilmiyor muydun?”" % kus["ad"]
				ust = AracVeri.yuvarla(ust * (1.0 - float(kus["oran"])), 100)
				b = mini(b, AracVeri.yuvarla(ust * 0.9, 100))
				break
	await ui.soru("%s • %s" % [isim, tip["tip"]], "“%s”" % soz, [["Ofise buyur et", "tamam", Arayuz.YESIL]],
		"%s\nKartta: ₺ %s" % [AracVeri.kisa(a), Hud.binlik(ilan)], not_)
	await _ofise_al()
	# kusur sorusu
	if tip.get("soru", false) or tip.get("detayci", false) or rng.randf() < 0.35:
		var bilinen := AracVeri.bilinen_kusur_orani(a)
		c = await ui.soru(isim, "“Arabanın bir kusuru var mı? Dürüst ol lütfen.”",
			[["Var, söyleyeyim", "soyle"], ["Yok, tertemiz", "yok"]], "",
			("Bildiğin kusurlar: " + ", ".join(_bilinen_listesi(a))) if bilinen > 0.0 else "Bildiğin bir kusur yok.")
		if c == "soyle" and bilinen > 0.0:
			_itibar(2)
			ust = AracVeri.yuvarla(ust * (1.0 - bilinen * 0.6), 100)
			b = mini(b, AracVeri.yuvarla(ust * 0.9, 100))
			soz = "Dürüstlüğün için sağ ol. O zaman fiyatta biraz insen?"
		elif c == "yok" and bilinen > 0.0:
			yalan = true
			soz = "Peki, sana güveniyorum."
		else:
			soz = "Güzel, o zaman konuşalım."
	if tip.get("bakan", false):
		await ui.soru(isim, "“%s Ben bir düşüneyim, sonra gelirim.”" % soz, [["Tamam, bekleriz", "tamam"]])
		son_sonuc = "bakti"
		_gorusme_bitir()
		return
	# pazarlık: müşteri teklif eder, sen fiyat söylersin
	var anlasma := 0
	var konusma := "%s Sana ₺ %s vereyim." % [soz, Hud.binlik(b)]
	var bizim := ilan
	while true:
		var p := await ui.pazarlik("%s • %s" % [isim, a["ad"]], konusma, b, bizim, Vector2i(b, 999900), false, sabir / sabir0)
		if p["eylem"] == "vazgec":
			son_sonuc = "vazgecildi"
			break
		if p["eylem"] == "kabul":
			anlasma = b
			break
		var o: int = p["fiyat"]
		bizim = o
		if o <= b:
			anlasma = o
			break
		if o <= ust:
			var olas := 0.2 + 0.6 * (1.0 - float(o - b) / maxf(ust - b, 1.0))
			if rng.randf() < olas:
				anlasma = o
				break
			b = mini(ust, AracVeri.yuvarla(b + (o - b) * 0.45, 100))
			sabir -= 1.0
			konusma = "₺ %s diyorum, son sözüm." % Hud.binlik(b) if sabir <= 1.0 else "Biraz daha in. ₺ %s olsun." % Hud.binlik(b)
			_oynat("hayir")
		else:
			sabir -= 2.0 if o > ust * 1.15 else 1.0
			konusma = "O kadar etmez bu araba." if o > ust * 1.15 else "Bütçemi aşıyor, olmaz."
			_oynat("hayir")
		if sabir <= 0.0:
			await ui.soru("%s gidiyor" % isim, "“Anlaşamadık, kolay gelsin.”", [["Tamam", "tamam"]])
			son_sonuc = "kacti"
			break
	if anlasma <= 0:
		_gorusme_bitir()
		return
	_oynat("evet")
	set_meta("son_anlasma", anlasma)
	# para: desteler ve tek banknotlar; dolandırıcı eksik verir ya da sahte banknot koyar
	var ogeler := _odeme_ogeleri(anlasma, tip)
	var gelen := 0
	var gercek_gelen := 0
	for o: Dictionary in ogeler:
		var t: int = int(o["deger"]) * ParaMasa.adet(o["tur"])
		if not o.get("sahte", false):
			gercek_gelen += t
	_paraya_bak()
	var sonuc := await ui.say(ogeler, anlasma, isim)
	_masaya_gec()
	var eksik := anlasma - gercek_gelen
	if sonuc == "eksik":
		if eksik > 0:
			await ui.soru(isim, "“Aa, pardon, karışmış. Al eksiği.”", [["Tamam", "tamam"]], "",
				"Eksik ₺ %s tamamlandı." % Hud.binlik(eksik))
			gelen = anlasma
		else:
			await ui.soru(isim, "“Saydım ben, hepsi tam abi.”", [["Peki", "tamam"]], "", "Para tammış. Müşteri biraz alındı.")
			_itibar(-1)
			gelen = anlasma
	else:
		gelen = gercek_gelen
		if eksik > 0:
			oyun.hud.mesaj("Sonra kasayı saydın: ₺ %s eksik çıktı!" % Hud.binlik(eksik), 4.0)
	var imzalandi := await ui.imza(_sozlesme(a, "Galerici (sen)", isim, anlasma, true))
	if not imzalandi:
		# imzadan vazgeçilirse para iade edilir
		son_sonuc = "vazgecildi"
		_gorusme_bitir()
		return
	_para(gelen)
	var kar := gelen - int(a["alis"])
	_araci_kaldir(a)
	if yalan and rng.randf() < 0.6:
		_itibar(-8)
		oyun.hud.mesaj("%s kusuru fark etti, itibarın düştü" % isim, 4.0)
	else:
		_itibar(1)
	son_sonuc = "satildi"
	await ui.soru("Satış tamam", "%s satıldı." % a["ad"], [["Harika", "tamam", Arayuz.YESIL]], "",
		"Alış ₺ %s • Satış ₺ %s • %s ₺ %s" % [Hud.binlik(a["alis"]), Hud.binlik(gelen), "Kâr" if kar >= 0 else "Zarar", Hud.binlik(absi(kar))])
	_gorusme_bitir()


var _sozlesme_no := 0


func _sozlesme(a: Dictionary, satici: String, alici: String, bedel: int, galeri_satici: bool) -> Dictionary:
	_sozlesme_no += 1
	if not a.has("plaka"):
		var harf := "ABCDEFGHJKLMNPRSTUVYZ"
		a["plaka"] = "05 %s%s %d" % [harf[rng.randi() % harf.length()], harf[rng.randi() % harf.length()], rng.randi_range(100, 999)]
		a["sasi"] = "%s%d" % ["VF1KA" if rng.randf() < 0.5 else "WVWZZ", rng.randi_range(10000000, 99999999)]
	return {"no": "%d/%03d" % [oyun.gun, _sozlesme_no], "tarih": "Gün %d, %s" % [oyun.gun, oyun.hud.saat_etiket.text.get_slice("•", 1).strip_edges()],
		"satici": satici.replace(" (sen)", ""), "alici": alici.replace(" (sen)", ""), "arac": a, "plaka": a["plaka"], "sasi": a["sasi"],
		"bedel": bedel, "galeri_satici": galeri_satici}


func _paraya_bak() -> void:
	var m := para_masa.masa
	oyun.ozel_gorunum(m + Vector3(-0.12, 0.68, 0.74), m + Vector3(-0.22, 0.0, -0.06), 60.0, true)


func _bilinen_listesi(a: Dictionary) -> Array:
	var l := []
	for kus: Dictionary in a["kusurlar"]:
		if (a["bilinen"] as Array).has(kus["ad"]):
			l.append(kus["ad"])
	return l


func _odeme_ogeleri(tutar: int, tip: Dictionary) -> Array:
	var ogeler := []
	var kalan := tutar
	var tek_tercih: bool = tip.get("bozuk", false)
	# büyük tutarlarda 10.000'lik bantlı paketler gelir (onlarca desteyi tek tek sürüklemek yorar)
	if tutar >= 20000:
		while kalan >= 10000:
			ogeler.append({"tur": "paket", "deger": 100})
			kalan -= 10000
	while kalan >= 1000:
		ogeler.append({"tur": "deste", "deger": 100})
		kalan -= 1000
	while kalan >= 100:
		ogeler.append({"tur": "tek", "deger": 100})
		kalan -= 100
	# 50'lik küsurat: tek 100'e yuvarlanır (para üstü yok, müşteri yukarı tamamlar)
	if kalan > 0:
		ogeler.append({"tur": "tek", "deger": 100})
	if tek_tercih and ogeler.size() < 14:
		# esnaf desteleri bozuk verir: bir desteyi 10 teke çevir
		for i in ogeler.size():
			if ogeler[i]["tur"] == "deste":
				ogeler.remove_at(i)
				for k in 10:
					ogeler.append({"tur": "tek", "deger": 100})
				break
	if tip.get("dolandirici", false):
		var teks := []
		for i in ogeler.size():
			if ogeler[i]["tur"] == "tek":
				teks.append(i)
		if rng.randf() < 0.5 and teks.size() > 0:
			ogeler[teks[rng.randi_range(0, teks.size() - 1)]]["sahte"] = true
		else:
			# 1-3 banknot eksik
			for k in rng.randi_range(1, 3):
				var j := -1
				for i in ogeler.size():
					if ogeler[i]["tur"] == "tek":
						j = i
				if j >= 0:
					ogeler.remove_at(j)
				else:
					ogeler.append({"tur": "tek", "deger": 100, "sahte": true})
	ogeler.shuffle()
	return ogeler


func _araci_kaldir(a: Dictionary) -> void:
	var yer: int = a["yer"]
	if modeller.has(yer):
		(modeller[yer] as Node3D).queue_free()
		modeller.erase(yer)
	kartlar.erase(yer)
	araclar.erase(a)
