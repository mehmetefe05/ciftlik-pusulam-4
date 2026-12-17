extends Node2D
# Dürüm Durağı — özgün 2D dürüm dükkânı oyunu (Godot 4.3)
# Her şey bu dosyada kodla çizilir. Dokunmatik: her şey tek dokunuşla oynanır.

const BW := 1280.0
const BH := 720.0
const KAYIT := "user://durum_duragi.cfg"
const GUN_UZUNLUK := 150.0
const HAZIR := 0.6

const MLZ_SIRA := ["domates", "marul", "sogan", "tursu", "patates", "mayonez", "ketcap", "aci"]
const ICECEKLER := ["ayran", "kola", "salgam"]
const AD := {
	"lavas": "Lavaş", "ekmek": "Ekmek", "tavuk": "Tavuk", "et": "Et",
	"domates": "Domates", "marul": "Marul", "sogan": "Soğan", "tursu": "Turşu",
	"patates": "Patates", "mayonez": "Mayonez", "ketcap": "Ketçap", "aci": "Acı sos",
	"ayran": "Ayran", "kola": "Kola", "salgam": "Şalgam",
}
const SEVIYELER := [[0, "Seyyar Dürümcü"], [30, "Köşe Dürümcüsü"], [90, "Mahallenin Gözdesi"], [200, "Semtin Meşhuru"], [400, "Şehrin Dürüm Ustası"]]

# kod, ad, adet, fiyat
const MALZ_PAKET := [
	["lavas", "Lavaş", 10, 120], ["ekmek", "Ekmek", 10, 100],
	["domates", "Domates", 15, 90], ["marul", "Marul", 15, 75], ["sogan", "Soğan", 15, 60], ["tursu", "Turşu", 15, 90],
	["patates", "Patates çuvalı", 5, 120], ["mayonez", "Mayonez", 20, 80], ["ketcap", "Ketçap", 20, 80], ["aci", "Acı sos", 20, 80],
	["ayran", "Ayran", 10, 180], ["kola", "Kola", 10, 220], ["salgam", "Şalgam", 10, 180],
	["sis_tavuk", "Tavuk şişi", 30, 900], ["sis_et", "Et döner şişi", 30, 1400],
]
# kod, ad, seviye fiyatları, açıklama
const ALETLER := [
	["bicak", "Keskin bıçak", [800, 2000, 4500], "Bir kesişte daha çok et"],
	["ocak", "Güçlü ocak", [600, 1600, 3500], "Şiş daha hızlı pişer"],
	["fritoz", "Büyük fritöz", [900, 2500], "Patates daha hızlı ve bol"],
	["et", "Et döner şişi", [2500], "Et dürüm siparişleri gelir, daha pahalı"],
	["salgam", "Şalgam dolabı", [1000], "Şalgam satmaya başla"],
	["tezgah", "Geniş tezgâh", [4000], "Aynı anda 4 müşteri"],
]
const SUSLER := [
	["nazar", "Nazar boncuğu", 400, "Müşteriler %10 daha sabırlı"],
	["sardunya", "Sardunya saksısı", 600, "Her gün +3 itibar"],
	["semaver", "Semaver", 1500, "Bahşişler %30 artar"],
	["cini", "Çini duvar", 2500, "Fiyatlar %5 artar"],
	["neon", "Işıklı tabela", 3500, "Daha çok müşteri gelir"],
]

enum Ekran { MENU, OYUN, GUN_SONU, DUKKAN, NASIL }

var ekran := Ekran.MENU
var T := {}
var font: Font
var sesler := {}
var muzik: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var zaman := 0.0
var test_modu := false
var kayit_yolu := KAYIT

# kalıcı durum
var para := 300
var gun := 1
var itibar := 0
var toplam_musteri := 0
var stok := {}
var gel := {}
var suslar := {}
var ayar := {"ses": true, "muzik": true, "kolay": true}
var kayit_var := false

# gün içi
var gun_sure := 0.0
var gun_kazanc := 0
var gun_bahsis := 0
var gun_mutlu := 0
var gun_yarim := 0
var gun_kizgin := 0
var gun_kira := 0
var gun_bitti_mi := false
var mac_gunu := false
var spawn_t := 0.0
var musteriler: Array = []
var sonraki_id := 1
var siss := {}
var tepsi := {"tavuk": 0, "et": 0}
var patates_hazir := 0
var fritoz := {"durum": "bos", "t": 0.0}
var urun := {}
var icecek_tepsi: Array = []
var sar_anim := 0.0
var kes_anim := {"tavuk": 0.0, "et": 0.0}
var yazilar: Array = []
var duraklat := false
var dukkan_sekme := 0
var sifirla_onay := false
var son_adim := {}


# ---------------------------------------------------------------- kurulum

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	font = ThemeDB.fallback_font
	for ad in ["sis", "lavas", "ekmek", "et", "domates", "sogan", "celik"]:
		T[ad] = load("res://tex/%s.png" % ad)
	for ad in ["duvar", "mermer", "tahta", "zemin"]:
		T[ad] = load("res://tex/%s.jpg" % ad)
	for ad in ["kes", "ekle", "sar", "zil", "kasa", "yanlis", "fritoz"]:
		var p = AudioStreamPlayer.new()
		p.stream = load("res://ses/%s.wav" % ad)
		add_child(p)
		sesler[ad] = p
	muzik = AudioStreamPlayer.new()
	muzik.stream = load("res://ses/muzik.wav")
	muzik.volume_db = -12.0
	add_child(muzik)
	muzik.finished.connect(func(): if ayar.muzik and not test_modu: muzik.play())
	yeni_oyun_degerleri()
	var args = OS.get_cmdline_user_args()
	if "selftest" in args:
		test_modu = true
		kayit_yolu = "user://selftest.cfg"
		selftest()
		return
	if "ekran" in args:
		test_modu = true
		kayit_yolu = "user://ekran.cfg"
		ekran_goruntuleri.call_deferred()
		return
	yukle()
	if ayar.muzik:
		muzik.play()


func yeni_oyun_degerleri() -> void:
	para = 400
	gun = 1
	itibar = 0
	toplam_musteri = 0
	stok = {"lavas": 14, "ekmek": 14, "domates": 20, "marul": 20, "sogan": 20, "tursu": 20, "patates": 4,
		"mayonez": 25, "ketcap": 25, "aci": 25, "ayran": 12, "kola": 12, "salgam": 0}
	gel = {"bicak": 0, "ocak": 0, "fritoz": 0, "et": 0, "salgam": 0, "tezgah": 0}
	suslar = {"nazar": false, "sardunya": false, "semaver": false, "cini": false, "neon": false}
	siss = {"tavuk": {"pis": HAZIR, "fazla": 0.0, "yanik": false, "kalan": 40}, "et": {"pis": HAZIR, "fazla": 0.0, "yanik": false, "kalan": 0}}
	tepsi = {"tavuk": 0, "et": 0}
	patates_hazir = 0


func kaydet() -> void:
	var c = ConfigFile.new()
	c.set_value("o", "para", para)
	c.set_value("o", "gun", gun)
	c.set_value("o", "itibar", itibar)
	c.set_value("o", "toplam", toplam_musteri)
	c.set_value("o", "stok", stok)
	c.set_value("o", "gel", gel)
	c.set_value("o", "suslar", suslar)
	c.set_value("o", "sis_kalan", {"tavuk": siss.tavuk.kalan, "et": siss.et.kalan})
	c.set_value("o", "tepsi", tepsi)
	c.set_value("o", "patates_hazir", patates_hazir)
	c.set_value("o", "ayar", ayar)
	c.set_value("o", "var", kayit_var)
	c.save(kayit_yolu)


func yukle() -> void:
	var c = ConfigFile.new()
	if c.load(kayit_yolu) != OK:
		return
	ayar.merge(c.get_value("o", "ayar", {}), true)
	kayit_var = c.get_value("o", "var", false)
	if not kayit_var:
		return
	para = c.get_value("o", "para", para)
	gun = c.get_value("o", "gun", gun)
	itibar = c.get_value("o", "itibar", itibar)
	toplam_musteri = c.get_value("o", "toplam", 0)
	stok.merge(c.get_value("o", "stok", {}), true)
	gel.merge(c.get_value("o", "gel", {}), true)
	suslar.merge(c.get_value("o", "suslar", {}), true)
	var sk: Dictionary = c.get_value("o", "sis_kalan", {})
	for tur in sk:
		siss[tur].kalan = sk[tur]
	tepsi.merge(c.get_value("o", "tepsi", {}), true)
	patates_hazir = c.get_value("o", "patates_hazir", 0)


# ---------------------------------------------------------------- yardımcılar

func tl(n: int) -> String:
	var s = str(absi(n))
	var o = ""
	var c = 0
	for i in range(s.length() - 1, -1, -1):
		o = s[i] + o
		c += 1
		if c % 3 == 0 and i > 0:
			o = "." + o
	return ("-" if n < 0 else "") + o + " TL"


func seviye() -> int:
	var s = 0
	for i in SEVIYELER.size():
		if itibar >= SEVIYELER[i][0]:
			s = i
	return s


func ses(ad: String) -> void:
	if ayar.ses and not test_modu and sesler.has(ad):
		sesler[ad].play()


func mesaj(t: String, renk := Color(1, 0.95, 0.8), pos := Vector2(550, 330)) -> void:
	yazilar.append({"t": t, "p": pos, "s": 0.0, "r": renk})
	if yazilar.size() > 6:
		yazilar.pop_front()


func pis_hiz() -> float:
	return 0.075 * (1.0 + 0.35 * gel.ocak)


func kes_verim() -> int:
	return [1, 2, 2, 3][gel.bicak]


func kes_sonrasi() -> float:
	return [0.25, 0.3, 0.4, 0.45][gel.bicak]


func yanma_sure() -> float:
	return 25.0 if ayar.kolay else 15.0


func fritoz_sure() -> float:
	return [7.0, 5.0, 3.5][gel.fritoz]


func fritoz_adet() -> int:
	return [4, 5, 6][gel.fritoz]


func max_musteri() -> int:
	if gun == 1:
		return 1
	if gun <= 3:
		return 2
	return 4 if gel.tezgah > 0 else 3


func slot_x(i: int) -> float:
	return 420.0 + i * 215.0


func fiyat_carpan() -> float:
	return (1.0 + 0.06 * seviye()) * (1.05 if suslar.cini else 1.0)


# ---------------------------------------------------------------- gün akışı

func gun_baslat() -> void:
	ekran = Ekran.OYUN
	duraklat = false
	gun_sure = 0.0
	gun_kazanc = 0
	gun_bahsis = 0
	gun_mutlu = 0
	gun_yarim = 0
	gun_kizgin = 0
	gun_bitti_mi = false
	mac_gunu = gun % 5 == 0
	spawn_t = 2.0
	musteriler.clear()
	urun = {}
	icecek_tepsi.clear()
	fritoz = {"durum": "bos", "t": 0.0}
	for tur in siss:
		siss[tur].pis = max(siss[tur].pis, HAZIR)
		siss[tur].fazla = 0.0
		siss[tur].yanik = false
	yazilar.clear()
	if mac_gunu:
		mesaj("Bugün maç var! Taraftarlar akın edecek.", Color(1, 0.85, 0.3), Vector2(640, 300))
	else:
		mesaj("Gün %d başladı. Kolay gelsin usta!" % gun, Color(1, 0.95, 0.8), Vector2(640, 300))


func gun_bitir() -> void:
	gun_bitti_mi = true
	gun_kira = 200 + 50 * gun
	para -= gun_kira
	if suslar.sardunya:
		itibar += 3
	gun += 1
	kayit_var = true
	urun = {}
	icecek_tepsi.clear()
	ekran = Ekran.GUN_SONU
	kaydet()


func guncelle(dt: float) -> void:
	zaman += dt
	for y in yazilar:
		y.s += dt
	yazilar = yazilar.filter(func(y): return y.s < 2.2)
	if ekran != Ekran.OYUN or duraklat:
		return
	gun_sure += dt
	sar_anim = max(0.0, sar_anim - dt)
	for tur in kes_anim:
		kes_anim[tur] = max(0.0, kes_anim[tur] - dt)
	for tur in siss:
		var s: Dictionary = siss[tur]
		if s.kalan <= 0 or s.yanik or (tur == "et" and gel.et == 0):
			continue
		if s.pis < 1.0:
			s.pis = min(1.0, s.pis + pis_hiz() * dt)
		else:
			s.fazla += dt
			if s.fazla > yanma_sure():
				s.yanik = true
				mesaj("%s şişi yandı! Şişe dokunup yanık kısmı kes." % AD[tur], Color(1, 0.5, 0.4))
	if fritoz.durum == "kiz":
		fritoz.t += dt
		if fritoz.t >= fritoz_sure():
			fritoz.durum = "hazir"
			ses("ekle")
	# yeni müşteri
	if gun_sure < GUN_UZUNLUK:
		spawn_t -= dt
		var aktif = musteriler.filter(func(m): return m.durum != "git").size()
		if spawn_t <= 0.0 and aktif < max_musteri() and bos_slot() >= 0:
			yeni_musteri()
			spawn_t = musteri_araligi() * rng.randf_range(0.8, 1.2)
	for m in musteriler:
		match m.durum:
			"gel":
				m.x = move_toward(m.x, slot_x(m.slot), 330.0 * dt)
				if is_equal_approx(m.x, slot_x(m.slot)):
					m.durum = "bekle"
			"bekle":
				m.sabir -= dt
				if m.sabir <= 0.0:
					musteri_ayril(m, "kizgin")
			"git":
				m.x += 380.0 * dt
		m.soz_t = max(0.0, m.soz_t - dt)
	musteriler = musteriler.filter(func(m): return not (m.durum == "git" and m.x > BW + 140))
	if gun_sure >= GUN_UZUNLUK:
		if gun_sure > GUN_UZUNLUK + 60.0:
			for m in musteriler:
				if m.durum != "git":
					musteri_ayril(m, "kizgin")
		if musteriler.is_empty() and not gun_bitti_mi:
			gun_bitir()


func musteri_araligi() -> float:
	if gun == 1:
		return 4.0
	var a = 13.0 - min(6.0, gun * 0.5) - seviye() * 0.8
	a = max(4.5, a)
	if suslar.neon:
		a *= 0.85
	if mac_gunu:
		a *= 0.7
	return a


func bos_slot() -> int:
	for i in max_musteri():
		var dolu = false
		for m in musteriler:
			if m.slot == i and m.durum != "git":
				dolu = true
		if not dolu:
			return i
	return -1


func yeni_musteri() -> void:
	var tipler = ["ogrenci", "esnaf", "teyze", "taraftar"]
	if seviye() >= 1:
		tipler.append("turist")
	if mac_gunu:
		tipler += ["taraftar", "taraftar"]
	var tip: String = tipler[rng.randi() % tipler.size()]
	var s = siparis_uret(tip)
	var sabir_baz: float = {"ogrenci": 55.0, "esnaf": 75.0, "teyze": 90.0, "taraftar": 50.0, "turist": 70.0}[tip]
	sabir_baz *= 1.3 if ayar.kolay else 1.0
	sabir_baz *= 1.1 if suslar.nazar else 1.0
	sabir_baz *= max(0.75, 1.0 - 0.02 * (gun - 1))
	var sozler: Array = {
		"ogrenci": ["Hocam bir dürüm, öğrenci usulü!", "Abi acele, dersim var!", "Bol soslu olsun abi!"],
		"esnaf": ["Usta, eline sağlık şimdiden.", "Kolay gelsin usta!", "Her zamankinden usta."],
		"teyze": ["Evladım, ayranı da unutma.", "Maşallah, ne güzel kokuyor!", "Yavaş yavaş evladım."],
		"taraftar": ["Maç başlıyor, hızlı usta!", "Gol olmadan yetişsin!", "Bugün bizim gün!"],
		"turist": ["Merhaba! Dürüm lütfen!", "Teşekkürler... çok güzel!", "Hello! One dürüm please!"],
	}[tip]
	var g = {
		"ten": [Color(0.96, 0.8, 0.66), Color(0.87, 0.67, 0.5), Color(0.72, 0.52, 0.36), Color(0.55, 0.38, 0.25)][rng.randi() % 4],
		"gomlek": Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.7), rng.randf_range(0.55, 0.9)),
		"ikinci": Color.from_hsv(rng.randf(), 0.7, 0.9),
		"sac": [Color(0.15, 0.1, 0.07), Color(0.35, 0.22, 0.12), Color(0.55, 0.4, 0.25), Color(0.25, 0.25, 0.25)][rng.randi() % 4],
	}
	if tip == "turist":
		g.ten = Color(0.98, 0.78, 0.7)
		g.sac = Color(0.85, 0.7, 0.35)
	if tip == "esnaf" or tip == "teyze":
		if rng.randf() < 0.5:
			g.sac = Color(0.72, 0.72, 0.72)
	var m = {
		"id": sonraki_id, "tip": tip, "x": BW + 120.0, "slot": bos_slot(), "durum": "gel",
		"sabir": sabir_baz, "sabir_max": sabir_baz, "siparis": s, "g": g,
		"soz": sozler[rng.randi() % sozler.size()], "soz_t": 3.0, "onay": false,
	}
	sonraki_id += 1
	musteriler.append(m)
	ses("zil")


func siparis_uret(tip: String) -> Dictionary:
	var et_var: bool = gel.et > 0 and siss.et.kalan > 0
	var taban = "lavas"
	var et = "tavuk"
	var havuz: Array = ["domates", "marul", "sogan", "tursu", "mayonez", "ketcap", "aci"]
	var icecek: Array = []
	match tip:
		"ogrenci":
			taban = "ekmek" if rng.randf() < 0.65 else "lavas"
			havuz = ["domates", "marul", "ketcap", "mayonez", "patates", "patates"]
			if rng.randf() < 0.4:
				icecek.append("kola")
		"esnaf":
			et = "et" if et_var and rng.randf() < 0.6 else "tavuk"
			havuz = ["domates", "sogan", "tursu", "aci", "aci", "marul"]
			var r = rng.randf()
			if r < 0.5:
				icecek.append("ayran")
			elif r < 0.8 and gel.salgam > 0:
				icecek.append("salgam")
		"teyze":
			taban = "lavas" if rng.randf() < 0.6 else "ekmek"
			havuz = ["domates", "marul", "tursu", "mayonez", "sogan"]
			icecek.append("ayran")
		"taraftar":
			taban = "ekmek" if rng.randf() < 0.5 else "lavas"
			et = "et" if et_var and rng.randf() < 0.4 else "tavuk"
			havuz = ["patates", "patates", "ketcap", "mayonez", "aci", "domates"]
			icecek.append("salgam" if gel.salgam > 0 and rng.randf() < 0.3 else "kola")
		"turist":
			et = "et" if et_var and rng.randf() < 0.5 else "tavuk"
			havuz = ["domates", "marul", "sogan", "tursu", "patates", "mayonez", "aci"]
			if rng.randf() < 0.5:
				icecek.append("ayran")
	if gun < 2:
		havuz = havuz.filter(func(x): return x != "patates")
	var en_cok = mini(4, 1 + gun / 2)
	var adet = rng.randi_range(1, en_cok)
	var mlz: Array = []
	havuz.shuffle()
	for x in havuz:
		if mlz.size() >= adet:
			break
		if not x in mlz:
			mlz.append(x)
	mlz.sort_custom(func(a, b): return MLZ_SIRA.find(a) < MLZ_SIRA.find(b))
	return {"taban": taban, "et": et, "mlz": mlz, "icecek": icecek}


func siparis_fiyat(s: Dictionary) -> int:
	var f = 0.0
	if s.taban == "lavas":
		f = 110.0 if s.et == "tavuk" else 150.0
	else:
		f = 90.0 if s.et == "tavuk" else 130.0
	if "patates" in s.mlz:
		f += 15.0
	for d in s.icecek:
		f += {"ayran": 30.0, "kola": 40.0, "salgam": 35.0}[d]
	return int(round(f * fiyat_carpan()))


func musteri_ayril(m: Dictionary, nasil: String) -> void:
	m.durum = "git"
	m.onay = false
	m.soz_t = 2.5
	match nasil:
		"mutlu":
			m.soz = ["Ellerine sağlık usta!", "Afiyet olsun bize!", "Harika olmuş!", "Yine geleceğim!"][rng.randi() % 4]
			m.yuz = "mutlu"
		"yarim":
			m.soz = "Hmm... bu istediğim değildi."
			m.yuz = "duz"
		"kizgin":
			m.soz = "Çok bekledim, gidiyorum!"
			m.yuz = "kizgin"
			gun_kizgin += 1
			itibar = max(0, itibar - 2)
			ses("yanlis")
			mesaj("Müşteri kızıp gitti (-2 itibar)", Color(1, 0.5, 0.4), Vector2(m.x, 300))


# ---------------------------------------------------------------- oyun eylemleri

func kes_tikla(tur: String) -> void:
	if tur == "et" and gel.et == 0:
		return
	var s: Dictionary = siss[tur]
	if s.kalan <= 0:
		mesaj("%s şişi bitti! Gün sonunda yenisini al." % AD[tur], Color(1, 0.6, 0.4))
		ses("yanlis")
		return
	if s.yanik:
		s.yanik = false
		s.pis = 0.2
		s.fazla = 0.0
		kes_anim[tur] = 0.3
		ses("kes")
		mesaj("Yanık kısmı kesip attın.", Color(1, 0.7, 0.5))
		return
	if s.pis < HAZIR:
		mesaj("Şiş henüz pişmedi, biraz bekle.", Color(1, 0.9, 0.6))
		return
	if tepsi[tur] >= 8:
		mesaj("Tepsi dolu!", Color(1, 0.9, 0.6))
		return
	var v = mini(kes_verim(), 8 - tepsi[tur])
	tepsi[tur] += v
	s.kalan = max(0, s.kalan - 1)
	s.pis = kes_sonrasi()
	s.fazla = 0.0
	kes_anim[tur] = 0.3
	ses("kes")


func taban_tikla(t: String) -> void:
	if not urun.is_empty():
		mesaj("Tezgâhta zaten bir ürün var.", Color(1, 0.9, 0.6))
		return
	if stok[t] <= 0:
		mesaj("%s bitti!" % AD[t], Color(1, 0.6, 0.4))
		ses("yanlis")
		return
	stok[t] -= 1
	urun = {"taban": t, "et": "", "mlz": [], "sarili": false}
	ses("ekle")


func tepsi_tikla(tur: String) -> void:
	if urun.is_empty():
		mesaj("Önce lavaş ya da ekmek seç.", Color(1, 0.9, 0.6))
		return
	if urun.sarili:
		return
	if urun.et != "":
		mesaj("Et zaten konuldu.", Color(1, 0.9, 0.6))
		return
	if tepsi[tur] <= 0:
		mesaj("Tepside %s yok. Şişten kes." % AD[tur].to_lower(), Color(1, 0.9, 0.6))
		return
	tepsi[tur] -= 1
	urun.et = tur
	ses("ekle")


func mlz_tikla(x: String) -> void:
	if urun.is_empty():
		mesaj("Önce lavaş ya da ekmek seç.", Color(1, 0.9, 0.6))
		return
	if urun.sarili:
		mesaj("Ürün sarıldı. Değiştirmek için çöpe at.", Color(1, 0.9, 0.6))
		return
	if x in urun.mlz:
		urun.mlz.erase(x)
		if x == "patates":
			patates_hazir += 1
		else:
			stok[x] += 1
		ses("ekle")
		return
	if x == "patates":
		if patates_hazir <= 0:
			mesaj("Patates yok. Fritöze dokun, kızart.", Color(1, 0.9, 0.6))
			return
		patates_hazir -= 1
	else:
		if stok[x] <= 0:
			mesaj("%s bitti!" % AD[x], Color(1, 0.6, 0.4))
			ses("yanlis")
			return
		stok[x] -= 1
	urun.mlz.append(x)
	ses("ekle")


func fritoz_tikla() -> void:
	match fritoz.durum:
		"bos":
			if stok.patates <= 0:
				mesaj("Patates çuvalı bitti!", Color(1, 0.6, 0.4))
				ses("yanlis")
				return
			stok.patates -= 1
			fritoz = {"durum": "kiz", "t": 0.0}
			ses("fritoz")
		"kiz":
			mesaj("Patatesler kızarıyor...", Color(1, 0.9, 0.6))
		"hazir":
			patates_hazir += fritoz_adet()
			fritoz = {"durum": "bos", "t": 0.0}
			ses("ekle")


func icecek_tikla(d: String) -> void:
	if d == "salgam" and gel.salgam == 0:
		mesaj("Şalgam dolabı dükkândan alınır.", Color(1, 0.9, 0.6))
		return
	if stok[d] <= 0:
		mesaj("%s bitti!" % AD[d], Color(1, 0.6, 0.4))
		ses("yanlis")
		return
	if icecek_tepsi.size() >= 3:
		mesaj("Servis tepsisi dolu.", Color(1, 0.9, 0.6))
		return
	stok[d] -= 1
	icecek_tepsi.append(d)
	ses("ekle")


func servis_tepsisi_tikla() -> void:
	for d in icecek_tepsi:
		stok[d] += 1
	icecek_tepsi.clear()


func sar_tikla() -> void:
	if urun.is_empty():
		mesaj("Önce lavaş ya da ekmek seç.", Color(1, 0.9, 0.6))
		return
	if urun.sarili:
		return
	if urun.et == "":
		mesaj("Önce tepsiden et koy.", Color(1, 0.9, 0.6))
		return
	urun.sarili = true
	sar_anim = 0.4
	ses("sar")


func cop_tikla() -> void:
	if urun.is_empty() and icecek_tepsi.is_empty():
		return
	if not urun.is_empty():
		urun = {}
		mesaj("Ürün çöpe gitti.", Color(0.9, 0.8, 0.7))
	servis_tepsisi_tikla()


func farklar(m: Dictionary) -> Array:
	# müşterinin siparişi ile elimizdekinin farkları (okunur cümleler)
	var o: Dictionary = m.siparis
	var f: Array = []
	if urun.is_empty() or not urun.sarili:
		f.append("dürüm hazır değil")
		return f
	if urun.taban != o.taban:
		f.append("%s istedi" % AD[o.taban].to_lower())
	if urun.et != o.et:
		f.append("%s istedi" % AD[o.et].to_lower())
	for x in o.mlz:
		if not x in urun.mlz:
			f.append("%s eksik" % AD[x].to_lower())
	for x in urun.mlz:
		if not x in o.mlz:
			f.append("%s fazla" % AD[x].to_lower())
	var kalan = icecek_tepsi.duplicate()
	for d in o.icecek:
		if d in kalan:
			kalan.erase(d)
		else:
			f.append("%s eksik" % AD[d].to_lower())
	return f


func musteri_tikla(m: Dictionary) -> void:
	if m.durum != "bekle":
		return
	if urun.is_empty() or not urun.sarili:
		mesaj("Önce ürünü hazırlayıp SAR.", Color(1, 0.9, 0.6), Vector2(m.x, 300))
		return
	var f = farklar(m)
	if f.is_empty():
		servis_et(m, true)
		return
	if not m.onay:
		for k in musteriler:
			k.onay = false
		m.onay = true
		ses("yanlis")
		mesaj("Tutmuyor: %s. Yine de vermek için tekrar dokun." % ", ".join(f), Color(1, 0.6, 0.45), Vector2(m.x, 300))
		return
	servis_et(m, false)


func servis_et(m: Dictionary, dogru: bool) -> void:
	var o: Dictionary = m.siparis
	for d in o.icecek:
		if d in icecek_tepsi:
			icecek_tepsi.erase(d)
	urun = {}
	var fiyat = siparis_fiyat(o)
	toplam_musteri += 1
	if dogru:
		var oran: float = clamp(m.sabir / m.sabir_max, 0.0, 1.0)
		var bahsis = int(round(fiyat * (0.05 + 0.25 * oran) * (1.3 if suslar.semaver else 1.0) * (2.0 if m.tip == "turist" else 1.0)))
		para += fiyat + bahsis
		gun_kazanc += fiyat + bahsis
		gun_bahsis += bahsis
		gun_mutlu += 1
		itibar += 1 + (1 if oran > 0.6 else 0)
		mesaj("+%s" % tl(fiyat + bahsis), Color(0.55, 1, 0.5), Vector2(m.x, 250))
		ses("kasa")
		musteri_ayril(m, "mutlu")
	else:
		var y = int(round(fiyat * 0.5))
		para += y
		gun_kazanc += y
		gun_yarim += 1
		itibar = max(0, itibar - 1)
		mesaj("+%s (yarım ödedi)" % tl(y), Color(1, 0.85, 0.4), Vector2(m.x, 250))
		ses("kasa")
		musteri_ayril(m, "yarim")


# ---------------------------------------------------------------- yol gösterici / bot

func uyumlu(m: Dictionary) -> bool:
	if urun.is_empty():
		return true
	var o: Dictionary = m.siparis
	if urun.taban != o.taban:
		return false
	if urun.et != "" and urun.et != o.et:
		return false
	for x in urun.mlz:
		if not x in o.mlz:
			return false
	if urun.sarili:
		return urun.et == o.et and urun.mlz.size() == o.mlz.size()
	return true


func hedef_musteri():
	var bek = musteriler.filter(func(m): return m.durum == "bekle")
	if bek.is_empty():
		return null
	if not urun.is_empty():
		for m in bek:
			if uyumlu(m):
				return m
	return bek[0]


func sonraki_adim() -> Dictionary:
	var m = hedef_musteri()
	if m == null:
		for tur in ["tavuk", "et"]:
			if (tur == "tavuk" or gel.et > 0) and siss[tur].yanik:
				return {"kod": "kes", "arg": tur, "metin": "Şiş yandı! Şişe dokun, yanık kısmı kes."}
		if tepsi.tavuk < 2 and siss.tavuk.pis >= HAZIR and siss.tavuk.kalan > 0:
			return {"kod": "kes", "arg": "tavuk", "metin": "Müşteri gelmeden şişe dokun, et kes."}
		if gun >= 2 and patates_hazir < 2:
			if fritoz.durum == "hazir" or (fritoz.durum == "bos" and stok.patates > 0):
				return {"kod": "fritoz", "metin": "Boş zamanda fritöze dokun, patates hazırla."}
		return {"kod": "bekle", "metin": "Müşteri bekleniyor..."}
	var o: Dictionary = m.siparis
	if not urun.is_empty() and not uyumlu(m):
		return {"kod": "cop", "metin": "Bu ürün kimsenin siparişine uymuyor. ÇÖP'e at."}
	if urun.is_empty():
		if stok[o.taban] <= 0:
			return {"kod": "eksik", "m": m, "metin": "%s bitti! Gün sonunda dükkândan al." % AD[o.taban]}
		return {"kod": "taban", "arg": o.taban, "metin": "%s seç." % AD[o.taban]}
	if urun.et == "":
		if tepsi[o.et] > 0:
			return {"kod": "et", "arg": o.et, "metin": "Tepsideki %s etine dokun." % AD[o.et].to_lower()}
		var s: Dictionary = siss[o.et]
		if s.yanik:
			return {"kod": "kes", "arg": o.et, "metin": "Şiş yandı! Şişe dokun, yanık kısmı kes."}
		if s.kalan <= 0:
			return {"kod": "eksik", "m": m, "metin": "%s şişi bitti! Gün sonunda yenisini al." % AD[o.et]}
		if s.pis >= HAZIR:
			return {"kod": "kes", "arg": o.et, "metin": "%s şişine dokun, et kes." % AD[o.et]}
		return {"kod": "bekle", "metin": "Şiş pişiyor, biraz bekle..."}
	for x in o.mlz:
		if x in urun.mlz:
			continue
		if x == "patates" and patates_hazir <= 0:
			if fritoz.durum == "hazir":
				return {"kod": "fritoz", "metin": "Patatesler hazır! Fritöze dokun."}
			if fritoz.durum == "bos":
				if stok.patates <= 0:
					return {"kod": "eksik", "m": m, "metin": "Patates bitti! Gün sonunda çuval al."}
				return {"kod": "fritoz", "metin": "Fritöze dokun, patates kızart."}
			return {"kod": "bekle", "metin": "Patates kızarıyor..."}
		if x != "patates" and stok[x] <= 0:
			return {"kod": "eksik", "m": m, "metin": "%s bitti! Gün sonunda dükkândan al." % AD[x]}
		return {"kod": "mlz", "arg": x, "metin": "%s ekle." % AD[x]}
	if not urun.sarili:
		return {"kod": "sar", "metin": ("Ekmeği KAPAT." if urun.taban == "ekmek" else "Dürümü SAR.")}
	var kalan = icecek_tepsi.duplicate()
	for d in o.icecek:
		if d in kalan:
			kalan.erase(d)
		elif stok[d] > 0:
			return {"kod": "icecek", "arg": d, "metin": "Dolaptan %s al." % AD[d].to_lower()}
		else:
			return {"kod": "eksik", "m": m, "metin": "%s bitti! Elindekini verebilirsin." % AD[d]}
	return {"kod": "ver", "m": m, "metin": "Müşteriye dokun, siparişi ver."}


func adim_rect(a: Dictionary) -> Rect2:
	match a.get("kod", ""):
		"kes": return r_sis(a.arg)
		"et": return r_tepsi(a.arg)
		"taban": return r_taban(a.arg)
		"mlz": return r_mlz(a.arg)
		"fritoz": return r_fritoz()
		"sar": return r_sar()
		"icecek": return r_icecek(a.arg)
		"cop": return r_cop()
		"ver", "eksik": return r_musteri(a.m)
	return Rect2()


func uygula(a: Dictionary) -> void:
	match a.kod:
		"kes": kes_tikla(a.arg)
		"et": tepsi_tikla(a.arg)
		"taban": taban_tikla(a.arg)
		"mlz": mlz_tikla(a.arg)
		"fritoz": fritoz_tikla()
		"sar": sar_tikla()
		"icecek": icecek_tikla(a.arg)
		"cop": cop_tikla()
		"ver": musteri_tikla(a.m)
		"eksik":
			# eksikle ver: elde ne varsa sar ve iki kez dokun
			if urun.is_empty():
				if stok.lavas > 0:
					taban_tikla("lavas")
				elif stok.ekmek > 0:
					taban_tikla("ekmek")
				else:
					return
			if urun.et == "":
				for tur in ["tavuk", "et"]:
					if tepsi[tur] > 0:
						tepsi_tikla(tur)
						break
				if urun.et == "":
					for tur in ["tavuk", "et"]:
						if siss[tur].pis >= HAZIR and siss[tur].kalan > 0 and (tur == "tavuk" or gel.et > 0):
							kes_tikla(tur)
							return
					return
			sar_tikla()
			musteri_tikla(a.m)
			musteri_tikla(a.m)


# ---------------------------------------------------------------- bölgeler

func r_sis(tur: String) -> Rect2:
	if gel.et > 0:
		return Rect2(15 if tur == "tavuk" else 152, 78, 128, 390)
	return Rect2(70, 78, 160, 390)


func r_tepsi(tur: String) -> Rect2:
	if gel.et > 0:
		return Rect2(15 if tur == "tavuk" else 152, 474, 128, 100)
	return Rect2(15, 474, 270, 100)


func r_taban(t: String) -> Rect2:
	return Rect2(15 if t == "lavas" else 152, 584, 128, 124)


func r_mlz(x: String) -> Rect2:
	var i = MLZ_SIRA.find(x)
	return Rect2(305 + (i % 4) * 121, 584 + (i / 4) * 64, 115, 60)


func r_tahta() -> Rect2:
	return Rect2(305, 344, 484, 232)


func r_fritoz() -> Rect2:
	return Rect2(800, 344, 155, 232)


func r_icecek(d: String) -> Rect2:
	return Rect2(965, 344 + ICECEKLER.find(d) * 77, 150, 72)


func r_sar() -> Rect2:
	return Rect2(1125, 344, 145, 112)


func r_cop() -> Rect2:
	return Rect2(1125, 464, 145, 112)


func r_servis() -> Rect2:
	return Rect2(800, 584, 470, 124)


func r_musteri(m: Dictionary) -> Rect2:
	return Rect2(m.x - 100, 60, 200, 272)


func r_duraklat() -> Rect2:
	return Rect2(1214, 6, 58, 46)


# ---------------------------------------------------------------- dokunma

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var e = make_input_local(ev)
		tikla(e.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ekran == Ekran.OYUN:
			duraklat = not duraklat
		elif ekran == Ekran.NASIL:
			ekran = Ekran.MENU
		elif ekran == Ekran.MENU:
			get_tree().quit()


func tikla(p: Vector2) -> void:
	match ekran:
		Ekran.OYUN:
			if duraklat:
				for b in duraklat_butonlari():
					if b[0].has_point(p):
						call(b[2])
				return
			oyun_tikla(p)
		_:
			for b in butonlar():
				if b[0].has_point(p):
					if b.size() > 3:
						call(b[2], b[3])
					else:
						call(b[2])
					return


func oyun_tikla(p: Vector2) -> void:
	if r_duraklat().has_point(p):
		duraklat = true
		return
	for tur in ["tavuk", "et"]:
		if (tur == "tavuk" or gel.et > 0) and r_sis(tur).has_point(p):
			kes_tikla(tur)
			return
		if (tur == "tavuk" or gel.et > 0) and r_tepsi(tur).has_point(p):
			tepsi_tikla(tur)
			return
	for t in ["lavas", "ekmek"]:
		if r_taban(t).has_point(p):
			taban_tikla(t)
			return
	for x in MLZ_SIRA:
		if r_mlz(x).has_point(p):
			mlz_tikla(x)
			return
	if r_fritoz().has_point(p):
		fritoz_tikla()
		return
	for d in ICECEKLER:
		if r_icecek(d).has_point(p):
			icecek_tikla(d)
			return
	if r_sar().has_point(p):
		sar_tikla()
		return
	if r_cop().has_point(p):
		cop_tikla()
		return
	if r_servis().has_point(p) and not icecek_tepsi.is_empty():
		servis_tepsisi_tikla()
		return
	for m in musteriler:
		if m.durum == "bekle" and r_musteri(m).has_point(p):
			musteri_tikla(m)
			return


# ---------------------------------------------------------------- menü / dükkân butonları

func butonlar() -> Array:
	var b: Array = []
	match ekran:
		Ekran.MENU:
			var y = 300.0
			if kayit_var:
				b.append([Rect2(470, y, 340, 64), "Devam et (Gün %d)" % gun, "devam_et"])
				y += 76
				b.append([Rect2(470, y, 340, 56), ("Emin misin? Tekrar dokun" if sifirla_onay else "Yeni oyun"), "yeni_oyun"])
			else:
				b.append([Rect2(470, y, 340, 64), "Oyna", "yeni_oyun"])
			y += 68
			b.append([Rect2(470, y, 340, 56), "Nasıl oynanır?", "nasil_ac"])
			y += 68
			b.append([Rect2(470, y, 108, 52), "Ses: " + ("Açık" if ayar.ses else "Kapalı"), "ayar_degis", "ses"])
			b.append([Rect2(586, y, 108, 52), "Müzik: " + ("Açık" if ayar.muzik else "Kapalı"), "ayar_degis", "muzik"])
			b.append([Rect2(702, y, 108, 52), "Kolay: " + ("Açık" if ayar.kolay else "Kapalı"), "ayar_degis", "kolay"])
		Ekran.NASIL:
			b.append([Rect2(540, 640, 200, 56), "Tamam", "menuye_don"])
		Ekran.GUN_SONU:
			b.append([Rect2(490, 590, 300, 64), "Dükkâna geç", "dukkana_gec"])
		Ekran.DUKKAN:
			for i in 3:
				b.append([Rect2(40 + i * 250, 74, 240, 52), ["Malzeme", "Aletler", "Süsle"][i], "sekme_sec", i])
			for k in dukkan_kartlari():
				b.append([k.r, "", "kart_al", k.kod])
			b.append([Rect2(40, 640, 300, 60), "Eksikleri tamamla", "eksikleri_tamamla"])
			b.append([Rect2(930, 640, 310, 60), "Dükkânı aç (Gün %d)" % gun, "gun_baslat"])
			b.append([Rect2(360, 640, 200, 60), "Ana menü", "menuye_don"])
	return b


func duraklat_butonlari() -> Array:
	return [[Rect2(490, 300, 300, 64), "Devam", "devam_duraklat"], [Rect2(490, 380, 300, 64), "Ana menü (gün baştan)", "menuye_don"]]


func devam_duraklat() -> void:
	duraklat = false


func devam_et() -> void:
	sifirla_onay = false
	ekran = Ekran.DUKKAN


func yeni_oyun() -> void:
	if kayit_var and not sifirla_onay:
		sifirla_onay = true
		return
	sifirla_onay = false
	yeni_oyun_degerleri()
	kayit_var = true
	kaydet()
	gun_baslat()


func nasil_ac() -> void:
	ekran = Ekran.NASIL


func menuye_don() -> void:
	if ekran == Ekran.OYUN:
		yukle()
	duraklat = false
	sifirla_onay = false
	ekran = Ekran.MENU


func ayar_degis(k: String) -> void:
	ayar[k] = not ayar[k]
	if k == "muzik" and not test_modu:
		if ayar.muzik:
			muzik.play()
		else:
			muzik.stop()
	kaydet()


func dukkana_gec() -> void:
	ekran = Ekran.DUKKAN


func sekme_sec(i: int) -> void:
	dukkan_sekme = i


func dukkan_kartlari() -> Array:
	var kartlar: Array = []
	var liste: Array = []
	if dukkan_sekme == 0:
		for p in MALZ_PAKET:
			if p[0] == "salgam" and gel.salgam == 0:
				continue
			if p[0] == "sis_et" and gel.et == 0:
				continue
			var elde: int = siss.tavuk.kalan if p[0] == "sis_tavuk" else (siss.et.kalan if p[0] == "sis_et" else stok[p[0]])
			liste.append({"kod": "m:" + p[0], "ad": p[1], "alt": "+%d %s · elde %d" % [p[2], "porsiyon" if p[0].begins_with("sis") else "adet", elde], "fiyat": p[3], "ikon": p[0].trim_prefix("sis_"), "uyari": elde < 5})
	elif dukkan_sekme == 1:
		for a in ALETLER:
			var lv: int = gel[a[0]]
			var son: bool = lv >= a[2].size()
			liste.append({"kod": "a:" + a[0], "ad": a[1] + ("" if a[2].size() == 1 else " (%d/%d)" % [lv, a[2].size()]), "alt": a[3], "fiyat": -1 if son else a[2][lv], "ikon": "", "uyari": false})
	else:
		for s in SUSLER:
			liste.append({"kod": "s:" + s[0], "ad": s[1], "alt": s[3], "fiyat": -1 if suslar[s[0]] else s[2], "ikon": "", "uyari": false})
	for i in liste.size():
		var k: Dictionary = liste[i]
		k.r = Rect2(40 + (i % 3) * 405, 140 + (i / 3) * 96, 395, 88)
		kartlar.append(k)
	return kartlar


func kart_al(kod: String) -> void:
	var parca = kod.split(":")
	var tur = parca[0]
	var ad = parca[1]
	var fiyat = -1
	if tur == "m":
		for p in MALZ_PAKET:
			if p[0] == ad:
				fiyat = p[3]
	elif tur == "a":
		for a in ALETLER:
			if a[0] == ad and gel[ad] < a[2].size():
				fiyat = a[2][gel[ad]]
	else:
		for s in SUSLER:
			if s[0] == ad and not suslar[ad]:
				fiyat = s[2]
	if fiyat < 0:
		return
	if para < fiyat:
		mesaj("Paran yetmiyor.", Color(1, 0.6, 0.4), Vector2(640, 600))
		ses("yanlis")
		return
	para -= fiyat
	if tur == "m":
		for p in MALZ_PAKET:
			if p[0] == ad:
				if ad.begins_with("sis_"):
					var st: Dictionary = siss[ad.trim_prefix("sis_")]
					st.kalan += p[2]
					st.yanik = false
					st.pis = HAZIR
				else:
					stok[ad] += p[2]
	elif tur == "a":
		gel[ad] += 1
		if ad == "et" and siss.et.kalan <= 0:
			siss.et.kalan = 30
			siss.et.pis = HAZIR
			mesaj("İlk et şişi hediye!", Color(0.6, 1, 0.5), Vector2(640, 600))
		if ad == "salgam" and stok.salgam <= 0:
			stok.salgam = 10
			mesaj("İlk 10 şalgam hediye!", Color(0.6, 1, 0.5), Vector2(640, 600))
	else:
		suslar[ad] = true
		itibar += 5
	ses("kasa")
	kaydet()


func eksikleri_tamamla() -> void:
	var hedef = {"lavas": 20, "ekmek": 20, "domates": 20, "marul": 20, "sogan": 20, "tursu": 20, "patates": 6,
		"mayonez": 20, "ketcap": 20, "aci": 20, "ayran": 15, "kola": 15, "salgam": 10, "sis_tavuk": 40, "sis_et": 25}
	var aldi = 0
	var eski = dukkan_sekme
	dukkan_sekme = 0
	for p in MALZ_PAKET:
		var k: String = p[0]
		if k == "salgam" and gel.salgam == 0:
			continue
		if k == "sis_et" and gel.et == 0:
			continue
		var elde: int = siss.tavuk.kalan if k == "sis_tavuk" else (siss.et.kalan if k == "sis_et" else stok[k])
		var tur = 0
		while elde < hedef[k] and para >= p[3] and tur < 6:
			kart_al("m:" + k)
			aldi += 1
			tur += 1
			elde += p[2]
	dukkan_sekme = eski
	if aldi == 0:
		mesaj("Eksik yok ya da para yetmiyor.", Color(1, 0.9, 0.6), Vector2(640, 600))


# ---------------------------------------------------------------- döngü

func _process(delta: float) -> void:
	if test_modu and not is_inside_tree():
		return
	var vs = get_viewport().get_visible_rect().size
	position = ((vs - Vector2(BW, BH)) / 2.0).floor()
	guncelle(delta)
	queue_redraw()


# ---------------------------------------------------------------- çizim yardımcıları

func kutu(r: Rect2, renk: Color, yc := 12.0, kenar := Color(0, 0, 0, 0), kk := 0) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = renk
	sb.set_corner_radius_all(int(yc))
	if kk > 0:
		sb.border_color = kenar
		sb.set_border_width_all(kk)
	draw_style_box(sb, r)


func yazi(t: String, p: Vector2, boy: int, renk: Color, hiza := 0, w := 600.0, kontur := 0, krenk := Color(0, 0, 0, 0.85)) -> void:
	var x = p.x
	var al = HORIZONTAL_ALIGNMENT_LEFT
	if hiza == 1:
		x = p.x - w / 2.0
		al = HORIZONTAL_ALIGNMENT_CENTER
	elif hiza == 2:
		x = p.x - w
		al = HORIZONTAL_ALIGNMENT_RIGHT
	if kontur > 0:
		draw_string_outline(font, Vector2(x, p.y), t, al, w, boy, kontur, krenk)
	draw_string(font, Vector2(x, p.y), t, al, w, boy, renk)


func elips(c: Vector2, rx: float, ry: float, n := 28, rot := 0.0) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return pts


func tex_poly(pts: PackedVector2Array, tex: Texture2D, olcek := 1.0, renk := Color.WHITE, kayma := Vector2.ZERO) -> void:
	var r = Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	var uvs = PackedVector2Array()
	for p in pts:
		uvs.append((p - r.position) / max(r.size.x, r.size.y) * olcek + kayma)
	draw_colored_polygon(pts, renk, uvs, tex)


func tex_daire(c: Vector2, rr: float, tex: Texture2D, renk := Color.WHITE) -> void:
	tex_poly(elips(c, rr, rr, 32), tex, 1.0, renk)


func vurgu(r: Rect2) -> void:
	var a = 0.55 + 0.45 * sin(zaman * 7.0)
	kutu(r.grow(4), Color(0, 0, 0, 0), 14, Color(1, 0.86, 0.2, a), 5)


# ---------------------------------------------------------------- simgeler

func ikon(ad: String, c: Vector2, s: float) -> void:
	var h = s / 2.0
	match ad:
		"lavas":
			draw_circle(c, h * 0.98, Color(0.75, 0.58, 0.35))
			draw_circle(c, h * 0.9, Color(0.97, 0.9, 0.72))
			for i in 7:
				var a = i * 2.4
				draw_circle(c + Vector2(cos(a), sin(a)) * h * (0.25 + 0.08 * i), h * 0.09, Color(0.78, 0.55, 0.28))
		"ekmek":
			draw_colored_polygon(elips(c, h, h * 0.55), Color(0.85, 0.58, 0.25))
			draw_colored_polygon(elips(c + Vector2(0, -h * 0.12), h * 0.8, h * 0.3), Color(0.95, 0.72, 0.38))
			for i in 3:
				draw_line(c + Vector2(-h * 0.45 + i * h * 0.45, -h * 0.35), c + Vector2(-h * 0.3 + i * h * 0.45, -h * 0.1), Color(0.7, 0.42, 0.15), 2)
		"tavuk", "et":
			var rr = Color(0.86, 0.6, 0.25) if ad == "tavuk" else Color(0.5, 0.25, 0.12)
			draw_circle(c, h, rr)
			draw_arc(c, h, 0, TAU, 24, rr.darkened(0.35), 2)
			for i in 3:
				draw_line(c + Vector2(-h * 0.6, -h * 0.35 + i * h * 0.35), c + Vector2(h * 0.6, -h * 0.45 + i * h * 0.35), rr.lightened(0.3), 2)
			yazi("T" if ad == "tavuk" else "E", c + Vector2(0, h * 0.42), int(s * 0.6), Color.WHITE, 1, s, 3, rr.darkened(0.5))
		"domates":
			draw_texture_rect(T.domates, Rect2(c - Vector2(h, h), Vector2(s, s)), false)
		"sogan":
			draw_circle(c, h * 0.95, Color(0.98, 0.95, 1.0))
			draw_texture_rect(T.sogan, Rect2(c - Vector2(h, h), Vector2(s, s)), false)
		"marul":
			for i in 6:
				var a = TAU * i / 6.0
				draw_circle(c + Vector2(cos(a), sin(a)) * h * 0.45, h * 0.42, Color(0.35, 0.72, 0.25))
			draw_circle(c, h * 0.4, Color(0.55, 0.85, 0.35))
			draw_line(c + Vector2(-h * 0.4, h * 0.3), c + Vector2(h * 0.4, -h * 0.3), Color(0.8, 0.95, 0.6), 2)
		"tursu":
			draw_colored_polygon(elips(c, h * 0.95, h * 0.42, 20, -0.5), Color(0.35, 0.52, 0.15))
			draw_colored_polygon(elips(c + Vector2(-h * 0.1, -h * 0.05), h * 0.7, h * 0.22, 16, -0.5), Color(0.5, 0.68, 0.25))
			for i in 4:
				draw_circle(c + Vector2(-h * 0.5 + i * h * 0.33, h * 0.25 - i * h * 0.17), h * 0.07, Color(0.25, 0.38, 0.1))
		"patates":
			for i in 5:
				var x = c.x - h * 0.55 + i * h * 0.27
				draw_rect(Rect2(x, c.y - h * 0.9 + abs(i - 2) * h * 0.12, h * 0.18, h * 1.0), Color(1, 0.82, 0.3))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.7, -h * 0.05), c + Vector2(h * 0.7, -h * 0.05), c + Vector2(h * 0.5, h), c + Vector2(-h * 0.5, h)]), Color(0.85, 0.15, 0.12))
		"mayonez", "ketcap", "aci":
			var rr: Color = {"mayonez": Color(0.98, 0.94, 0.75), "ketcap": Color(0.85, 0.12, 0.1), "aci": Color(0.55, 0.05, 0.05)}[ad]
			kutu(Rect2(c + Vector2(-h * 0.45, -h * 0.55), Vector2(h * 0.9, h * 1.55)), rr, h * 0.25, rr.darkened(0.4), 2)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.2, -h * 0.55), c + Vector2(h * 0.2, -h * 0.55), c + Vector2(0, -h)]), Color(0.95, 0.95, 0.95))
			yazi({"mayonez": "M", "ketcap": "K", "aci": "A"}[ad], c + Vector2(0, h * 0.5), int(s * 0.45), Color.WHITE if ad != "mayonez" else Color(0.5, 0.4, 0.1), 1, s)
		"ayran":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.6, -h * 0.8), c + Vector2(h * 0.6, -h * 0.8), c + Vector2(h * 0.45, h * 0.9), c + Vector2(-h * 0.45, h * 0.9)]), Color(0.97, 0.97, 0.95))
			draw_rect(Rect2(c + Vector2(-h * 0.55, -h * 0.25), Vector2(h * 1.1, h * 0.35)), Color(0.15, 0.4, 0.8))
			draw_rect(Rect2(c + Vector2(-h * 0.62, -h * 0.92), Vector2(h * 1.24, h * 0.16)), Color(0.8, 0.82, 0.85))
		"kola":
			kutu(Rect2(c + Vector2(-h * 0.35, -h * 0.4), Vector2(h * 0.7, h * 1.35)), Color(0.25, 0.1, 0.05), h * 0.2)
			draw_rect(Rect2(c + Vector2(-h * 0.15, -h * 0.95), Vector2(h * 0.3, h * 0.6)), Color(0.25, 0.1, 0.05))
			draw_rect(Rect2(c + Vector2(-h * 0.35, 0), Vector2(h * 0.7, h * 0.3)), Color(0.9, 0.15, 0.15))
			draw_rect(Rect2(c + Vector2(-h * 0.17, -h * 1.0), Vector2(h * 0.34, h * 0.12)), Color(0.8, 0.1, 0.1))
		"salgam":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h * 0.5, -h * 0.85), c + Vector2(h * 0.5, -h * 0.85), c + Vector2(h * 0.4, h * 0.9), c + Vector2(-h * 0.4, h * 0.9)]), Color(0.5, 0.08, 0.3, 0.95))
			draw_rect(Rect2(c + Vector2(-h * 0.45, -h * 0.85), Vector2(h * 0.9, h * 0.15)), Color(0.75, 0.3, 0.5))
			draw_line(c + Vector2(h * 0.2, -h), c + Vector2(h * 0.05, h * 0.3), Color(0.9, 0.85, 0.2), 3)
		_:
			draw_circle(c, h, Color.GRAY)


# ---------------------------------------------------------------- ana çizim

func _draw() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_rect(Rect2(-position, vs), Color(0.16, 0.1, 0.07))
	match ekran:
		Ekran.MENU:
			ciz_menu()
		Ekran.NASIL:
			ciz_nasil()
		Ekran.OYUN:
			ciz_oyun()
			if duraklat:
				ciz_duraklat()
		Ekran.GUN_SONU:
			ciz_oyun_arka()
			ciz_gun_sonu()
		Ekran.DUKKAN:
			ciz_dukkan()
	for y in yazilar:
		var a: float = clamp(2.2 - y.s, 0.0, 1.0)
		var p: Vector2 = y.p + Vector2(0, -y.s * 30.0)
		var rr: Color = y.r
		rr.a = a
		yazi(y.t, p, 22, rr, 1, 760, 6, Color(0, 0, 0, 0.8 * a))


func ciz_buton(r: Rect2, metin: String, renk := Color(0.82, 0.22, 0.15), boy := 24) -> void:
	kutu(Rect2(r.position + Vector2(0, 5), r.size), renk.darkened(0.45), 14)
	kutu(r, renk, 14, renk.lightened(0.3), 2)
	yazi(metin, Vector2(r.get_center().x, r.get_center().y + boy * 0.36), boy, Color.WHITE, 1, r.size.x - 8, 4, renk.darkened(0.6))


func ciz_tente(y: float, h: float) -> void:
	var vs = get_viewport().get_visible_rect().size
	var x = -position.x
	var i = 0
	while x < vs.x - position.x:
		var rr = Color(0.8, 0.12, 0.1) if i % 2 == 0 else Color(0.97, 0.93, 0.86)
		draw_rect(Rect2(x, y, 64, h), rr)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y + h), Vector2(x + 64, y + h), Vector2(x + 32, y + h + 18)]), rr)
		x += 64
		i += 1


func ciz_menu() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_texture_rect(T.duvar, Rect2(-position, vs), true, Color(0.95, 0.85, 0.75))
	ciz_tente(-position.y, 70)
	ciz_cini_seridi(Rect2(-position.x, 640, vs.x, 36))
	kutu(Rect2(290, 110, 700, 170), Color(0.12, 0.07, 0.05, 0.9), 22, Color(0.95, 0.75, 0.3), 4)
	yazi("DÜRÜM DURAĞI", Vector2(640, 190), 72, Color(1, 0.85, 0.35), 1, 700, 10, Color(0.45, 0.12, 0.05))
	yazi("Mahallenin en lezzetli dürümünü sen sar!", Vector2(640, 245), 24, Color(1, 0.95, 0.85), 1, 700)
	ciz_menu_durum(Vector2(230, 470))
	ikon("ayran", Vector2(1060, 470), 90)
	ciz_nazar(Vector2(1060, 160), 34)
	for b in butonlar():
		ciz_buton(b[0], b[1], Color(0.82, 0.22, 0.15) if b[0].size.y > 55 else Color(0.25, 0.42, 0.6), 24 if b[0].size.y > 55 else 15)
	if kayit_var:
		yazi("Kasa: %s   ·   %s" % [tl(para), SEVIYELER[seviye()][1]], Vector2(640, 590), 20, Color(1, 0.95, 0.85), 1, 800, 5)


func ciz_menu_durum(c: Vector2) -> void:
	tex_poly(elips(c, 130, 46, 32, -0.3), T.lavas, 1.0, Color(1, 0.97, 0.9))
	for i in 4:
		var p = c + Vector2(-70 + i * 45, 0).rotated(-0.3)
		draw_line(p + Vector2(0, -32), p + Vector2(22, 30), Color(0.75, 0.55, 0.3), 3)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-130, 0).rotated(-0.3), c + Vector2(-20, -46).rotated(-0.3), c + Vector2(-20, 46).rotated(-0.3), c + Vector2(-122, 40).rotated(-0.3)]), Color(0.97, 0.97, 0.95))
	draw_line(c + Vector2(-118, 18).rotated(-0.3), c + Vector2(-24, -18).rotated(-0.3), Color(0.8, 0.15, 0.12), 7)
	var u = c + Vector2(124, 0).rotated(-0.3)
	draw_colored_polygon(elips(u, 22, 44, 20, -0.3), Color(0.72, 0.48, 0.28))
	ikon("domates", u + Vector2(-4, -16), 20)
	ikon("marul", u + Vector2(6, 6), 18)
	ikon("patates", u + Vector2(-2, 22), 16)


func ciz_nasil() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_texture_rect(T.duvar, Rect2(-position, vs), true, Color(0.6, 0.5, 0.45))
	kutu(Rect2(140, 40, 1000, 580), Color(0.12, 0.07, 0.05, 0.94), 22, Color(0.95, 0.75, 0.3), 3)
	yazi("Nasıl oynanır?", Vector2(640, 100), 40, Color(1, 0.85, 0.35), 1, 900)
	var satirlar = [
		"1. Şiş kızarınca (yeşil yazı) şişe dokun: et tepsiye düşer.",
		"2. Müşteri ne istiyor? Konuşma balonuna bak: lavaş mı ekmek mi, hangi malzemeler.",
		"3. Lavaş ya da ekmeğe dokun, sonra tepsideki ete dokun.",
		"4. İstenen malzemelere dokun. Yanlış eklediğine tekrar dokunursan geri alırsın.",
		"5. Patates için önce fritöze dokun, kızarınca yine dokun.",
		"6. SAR'a bas. İçecek istediyse dolaptan al.",
		"7. Müşteriye dokun ve ver. Hızlı olursan bahşiş artar.",
		"8. Gün sonunda malzeme al, aletlerini geliştir, dükkânı süsle.",
		"Kolay modda sıradaki adım sarı çerçeveyle gösterilir.",
	]
	for i in satirlar.size():
		yazi(satirlar[i], Vector2(200, 165 + i * 48), 22, Color(1, 0.95, 0.88) if i < 8 else Color(1, 0.85, 0.35), 0, 900)
	for b in butonlar():
		ciz_buton(b[0], b[1])


func ciz_cini_seridi(r: Rect2) -> void:
	draw_rect(r, Color(0.96, 0.96, 0.93))
	var n = int(r.size.x / r.size.y) + 1
	for i in n:
		var c = Vector2(r.position.x + (i + 0.5) * r.size.y, r.get_center().y)
		var rr = r.size.y * 0.42
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -rr), c + Vector2(rr, 0), c + Vector2(0, rr), c + Vector2(-rr, 0)]), Color(0.1, 0.35, 0.7))
		draw_circle(c, rr * 0.45, Color(0.85, 0.2, 0.15))
		draw_circle(c, rr * 0.2, Color(0.96, 0.96, 0.93))
		draw_circle(Vector2(c.x + r.size.y * 0.5, c.y), rr * 0.15, Color(0.15, 0.55, 0.45))
	draw_line(r.position, r.position + Vector2(r.size.x, 0), Color(0.1, 0.3, 0.6), 2)
	draw_line(r.position + Vector2(0, r.size.y), r.end, Color(0.1, 0.3, 0.6), 2)


func ciz_nazar(c: Vector2, rr: float) -> void:
	draw_line(c + Vector2(0, -rr * 2.2), c + Vector2(0, -rr), Color(0.85, 0.75, 0.4), 2)
	draw_circle(c, rr, Color(0.1, 0.3, 0.85))
	draw_circle(c, rr * 0.7, Color(0.97, 0.97, 0.97))
	draw_circle(c, rr * 0.45, Color(0.35, 0.7, 0.95))
	draw_circle(c, rr * 0.2, Color(0.05, 0.05, 0.1))


func ciz_oyun_arka() -> void:
	var vs = get_viewport().get_visible_rect().size
	# duvar
	draw_texture_rect(T.duvar, Rect2(-position.x, -position.y, vs.x, 344 + position.y), true, Color(0.98, 0.9, 0.8))
	if suslar.cini:
		ciz_cini_seridi(Rect2(-position.x, 230, vs.x, 30))
	# süsler
	if suslar.nazar:
		ciz_nazar(Vector2(1248, 160 + sin(zaman * 1.5) * 3), 20)
	if suslar.neon:
		var p = 0.75 + 0.25 * sin(zaman * 3.0)
		kutu(Rect2(1150, 70, 120, 60), Color(0.1, 0.05, 0.1, 0.9), 10, Color(1, 0.3, 0.6, p), 4)
		yazi("AÇIK", Vector2(1210, 110), 28, Color(1, 0.5, 0.75, p), 1, 120, 6, Color(1, 0.2, 0.5, 0.35 * p))
	if suslar.sardunya:
		var c = Vector2(1240, 300)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-22, 0), c + Vector2(22, 0), c + Vector2(16, 40), c + Vector2(-16, 40)]), Color(0.75, 0.4, 0.2))
		for i in 7:
			var a = TAU * i / 7.0
			draw_circle(c + Vector2(cos(a) * 18, -12 + sin(a) * 12), 9, Color(0.25, 0.55, 0.2))
		for i in 5:
			var a = TAU * i / 5.0 + 0.3
			draw_circle(c + Vector2(cos(a) * 14, -20 + sin(a) * 9), 7, Color(0.9, 0.15, 0.25))
	if suslar.semaver:
		var c = Vector2(320, 300)
		kutu(Rect2(c.x - 18, c.y - 30, 36, 46), Color(0.82, 0.62, 0.25), 10, Color(0.55, 0.35, 0.1), 2)
		draw_rect(Rect2(c.x - 22, c.y + 14, 44, 14), Color(0.6, 0.42, 0.15))
		draw_circle(Vector2(c.x, c.y - 36), 10, Color(0.85, 0.3, 0.2))
		draw_rect(Rect2(c.x + 16, c.y - 4, 12, 5), Color(0.55, 0.35, 0.1))
	# zemin ve tezgâh
	draw_texture_rect(T.zemin, Rect2(-position.x, 330, vs.x, vs.y - 330 - position.y + position.y + 400), true, Color(0.75, 0.68, 0.62))


func ciz_oyun() -> void:
	ciz_oyun_arka()
	# müşteriler (tezgâhın arkasında)
	for m in musteriler:
		ciz_musteri(m)
	# tezgâh üstü
	var vs = get_viewport().get_visible_rect().size
	draw_texture_rect(T.mermer, Rect2(-position.x, 326, vs.x, 20), true, Color(0.95, 0.95, 0.95))
	draw_rect(Rect2(-position.x, 344, vs.x, vs.y), Color(0.45, 0.3, 0.2))
	draw_texture_rect(T.tahta, Rect2(-position.x, 344, vs.x, vs.y), true, Color(0.75, 0.62, 0.5))
	# sol: şişler arkası
	kutu(Rect2(8, 66, 284, 512), Color(0.2, 0.15, 0.12, 0.85), 14)
	for tur in ["tavuk", "et"]:
		if tur == "et" and gel.et == 0:
			continue
		ciz_sis(tur)
		ciz_tepsi(tur)
	for t in ["lavas", "ekmek"]:
		ciz_taban_yigini(t)
	ciz_tahta()
	for x in MLZ_SIRA:
		ciz_mlz_kutusu(x)
	ciz_fritoz()
	ciz_dolap()
	var sar_renk = Color(0.2, 0.6, 0.25) if not urun.is_empty() and not urun.sarili and urun.et != "" else Color(0.35, 0.45, 0.35)
	ciz_buton(r_sar(), ("KAPAT" if not urun.is_empty() and urun.taban == "ekmek" else "SAR"), sar_renk, 30)
	ciz_buton(r_cop(), "ÇÖP", Color(0.45, 0.35, 0.32), 30)
	ciz_servis()
	ciz_hud()
	# yol gösterici
	son_adim = sonraki_adim()
	if ayar.kolay and gun_sure < GUN_UZUNLUK + 60:
		var r = adim_rect(son_adim)
		if r.size.x > 0:
			vurgu(r)


func ciz_hud() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_rect(Rect2(-position.x, -position.y, vs.x, 56 + position.y), Color(0.12, 0.07, 0.05, 0.92))
	draw_line(Vector2(-position.x, 56), Vector2(vs.x - position.x, 56), Color(0.95, 0.75, 0.3), 2)
	var saat_dk = int(10 * 60 + clamp(gun_sure / GUN_UZUNLUK, 0.0, 1.0) * 12 * 60)
	yazi("Gün %d   %02d:%02d" % [gun, saat_dk / 60, saat_dk % 60], Vector2(16, 37), 24, Color(1, 0.95, 0.85))
	if mac_gunu:
		yazi("MAÇ GÜNÜ", Vector2(230, 37), 18, Color(1, 0.8, 0.3))
	yazi("DÜRÜM DURAĞI", Vector2(560, 30), 22, Color(1, 0.85, 0.35), 1, 300)
	var sv = seviye()
	yazi(SEVIYELER[sv][1], Vector2(560, 50), 15, Color(0.9, 0.85, 0.75), 1, 300)
	# itibar çubuğu
	var alt: int = SEVIYELER[sv][0]
	var ust: int = SEVIYELER[sv + 1][0] if sv + 1 < SEVIYELER.size() else alt + 1
	var oran: float = clamp(float(itibar - alt) / float(ust - alt), 0.0, 1.0) if sv + 1 < SEVIYELER.size() else 1.0
	kutu(Rect2(720, 20, 170, 18), Color(0.3, 0.2, 0.15), 9)
	kutu(Rect2(720, 20, max(18.0, 170 * oran), 18), Color(0.95, 0.7, 0.2), 9)
	yazi("İtibar %d" % itibar, Vector2(805, 34), 13, Color(0.15, 0.08, 0.02), 1, 170)
	yazi(tl(para), Vector2(1195, 38), 26, Color(0.6, 1, 0.55), 2, 280)
	kutu(r_duraklat(), Color(0.35, 0.25, 0.2), 10)
	draw_rect(Rect2(1233, 17, 7, 24), Color.WHITE)
	draw_rect(Rect2(1246, 17, 7, 24), Color.WHITE)


func ciz_sis(tur: String) -> void:
	var r = r_sis(tur)
	var s: Dictionary = siss[tur]
	var cx = r.get_center().x
	# ısıtıcı
	var isi = 0.55 + 0.12 * gel.ocak + 0.08 * sin(zaman * 4.0)
	var arka = Rect2(r.position.x + 6, r.position.y + 50, r.size.x - 12, r.size.y - 112)
	kutu(arka, Color(0.18, 0.12, 0.1), 10, Color(0.35, 0.3, 0.28), 2)
	for i in 7:
		var yy = arka.position.y + 18 + i * (arka.size.y - 36) / 6.0
		draw_line(Vector2(arka.position.x + 8, yy), Vector2(arka.end.x - 8, yy), Color(1, 0.35 + 0.08 * gel.ocak, 0.08, isi), 5)
	# şiş çubuğu
	draw_rect(Rect2(cx - 4, r.position.y + 2, 8, r.size.y - 30), Color(0.7, 0.72, 0.75))
	var dolu: float = clamp(s.kalan / 30.0, 0.0, 1.0)
	if s.kalan > 0:
		var ust_g = minf(r.size.x * 0.4, 58.0) * (0.45 + 0.55 * dolu)
		var alt_g = minf(r.size.x * 0.13, 20.0) * (0.6 + 0.4 * dolu)
		var y0 = r.position.y + 58
		var y1 = r.end.y - 66
		var pts = PackedVector2Array([Vector2(cx - ust_g * 0.7, y0), Vector2(cx + ust_g * 0.7, y0), Vector2(cx + ust_g, y0 + 28),
			Vector2(cx + ust_g * 0.92, y0 + 120), Vector2(cx + alt_g, y1), Vector2(cx - alt_g, y1), Vector2(cx - ust_g * 0.92, y0 + 120), Vector2(cx - ust_g, y0 + 28)])
		var renk: Color
		if s.yanik:
			renk = Color(0.3, 0.22, 0.18)
		else:
			var ham = Color(1.25, 1.05, 0.95) if tur == "tavuk" else Color(1.1, 0.75, 0.7)
			var pismis = Color(1.15, 0.95, 0.75) if tur == "tavuk" else Color(0.85, 0.6, 0.45)
			renk = ham.lerp(pismis, clamp((s.pis - 0.2) / 0.8, 0.0, 1.0))
			if s.pis >= 1.0:
				renk = renk.lerp(Color(0.6, 0.45, 0.35), clamp(s.fazla / yanma_sure(), 0.0, 1.0))
		var uvs = PackedVector2Array()
		var kay = zaman * 0.12
		for p in pts:
			uvs.append(Vector2((p.x - cx) / 120.0 + kay, (p.y - y0) / 200.0))
		draw_colored_polygon(pts, renk, uvs, T.sis)
		# kesim izi
		if kes_anim[tur] > 0.0:
			var ky = lerpf(y1, y0 + 30, kes_anim[tur] / 0.3)
			draw_line(Vector2(cx + ust_g + 10, ky - 12), Vector2(cx - 10, ky + 12), Color(0.9, 0.92, 0.95), 5)
	draw_rect(Rect2(cx - 22, r.end.y - 58, 44, 10), Color(0.55, 0.55, 0.58))
	# durum yazısı
	yazi(AD[tur].to_upper() if tur == "et" else "TAVUK", Vector2(cx, r.position.y + 22), 18, Color(1, 0.95, 0.85), 1, r.size.x, 4)
	var durum = ""
	var dr = Color.WHITE
	if s.kalan <= 0:
		durum = "Şiş bitti"
		dr = Color(1, 0.5, 0.4)
	elif s.yanik:
		durum = "YANDI! Kes"
		dr = Color(1, 0.4, 0.3)
	elif s.pis >= 1.0:
		durum = "Hemen kes!"
		dr = Color(1, 0.75, 0.25)
	elif s.pis >= HAZIR:
		durum = "Kıvamında!"
		dr = Color(0.5, 1, 0.45)
	else:
		durum = "Pişiyor..."
		dr = Color(1, 0.9, 0.7)
	var pb = Rect2(r.position.x + 12, r.end.y - 40, r.size.x - 24, 12)
	kutu(pb, Color(0.15, 0.1, 0.08), 6)
	kutu(Rect2(pb.position, Vector2(max(12.0, pb.size.x * clamp(s.pis, 0.0, 1.0)), pb.size.y)), Color(0.5, 0.9, 0.35) if s.pis >= HAZIR else Color(0.95, 0.65, 0.2), 6)
	draw_line(Vector2(pb.position.x + pb.size.x * HAZIR, pb.position.y - 2), Vector2(pb.position.x + pb.size.x * HAZIR, pb.end.y + 2), Color.WHITE, 2)
	yazi(durum, Vector2(cx, r.end.y - 6), 17, dr, 1, r.size.x, 4)
	yazi("%d porsiyon" % s.kalan, Vector2(cx, r.position.y + 42), 13, Color(0.85, 0.8, 0.7), 1, r.size.x)


func ciz_tepsi(tur: String) -> void:
	var r = r_tepsi(tur)
	kutu(r, Color(0.5, 0.5, 0.52), 10, Color(0.3, 0.3, 0.32), 3)
	draw_texture_rect(T.celik, r.grow(-6), true, Color(0.9, 0.9, 0.92))
	var n: int = tepsi[tur]
	var renk = Color(1.15, 1.0, 0.8) if tur == "tavuk" else Color(0.9, 0.7, 0.6)
	var sut = 4
	var w = (r.size.x - 16) / sut
	for i in n:
		var c = r.position + Vector2(8 + w * (i % sut) + w / 2, 30 + (i / sut) * 34)
		tex_poly(elips(c, w * 0.45, 15, 14), T.et, 0.9, renk)
	if n == 0:
		yazi("tepsi boş", r.get_center() + Vector2(0, 6), 15, Color(0.2, 0.2, 0.22), 1, r.size.x)
	yazi("%s: %d" % [AD[tur], n], Vector2(r.get_center().x, r.end.y - 6), 14, Color.WHITE, 1, r.size.x, 4)


func ciz_taban_yigini(t: String) -> void:
	var r = r_taban(t)
	kutu(r, Color(0.3, 0.2, 0.14), 12, Color(0.55, 0.4, 0.25), 2)
	var c = r.get_center() + Vector2(0, -8)
	if t == "lavas":
		for i in 3:
			tex_poly(elips(c + Vector2(0, 14 - i * 7), 50, 26, 28), T.lavas, 1.0, Color(1, 1, 1).darkened(0.08 * (2 - i)))
	else:
		for i in 2:
			var cc = c + Vector2(-12 + i * 24, 10 - i * 12)
			tex_poly(elips(cc, 42, 20, 24), T.ekmek, 1.0, Color(1, 0.9, 0.75))
	yazi(AD[t], Vector2(r.get_center().x, r.end.y - 22), 18, Color.WHITE, 1, r.size.x, 4)
	var renk = Color(1, 0.5, 0.4) if stok[t] < 3 else Color(0.85, 0.8, 0.7)
	yazi("%d adet" % stok[t], Vector2(r.get_center().x, r.end.y - 5), 13, renk, 1, r.size.x, 3)


func ciz_mlz_kutusu(x: String) -> void:
	var r = r_mlz(x)
	var ekli: bool = not urun.is_empty() and x in urun.mlz
	kutu(r, Color(0.25, 0.4, 0.25) if ekli else Color(0.86, 0.86, 0.88), 10, Color(0.45, 0.45, 0.5), 2)
	ikon(x, r.position + Vector2(25, 30), 38)
	yazi(AD[x], Vector2(r.position.x + 47, r.position.y + 26), 14, Color.WHITE if ekli else Color(0.15, 0.1, 0.08), 0, 68)
	var adet: int = patates_hazir if x == "patates" else stok[x]
	yazi(str(adet), Vector2(r.position.x + 47, r.position.y + 48), 15, Color(0.85, 0.15, 0.1) if adet < 3 else (Color(0.8, 1, 0.8) if ekli else Color(0.35, 0.3, 0.28)), 0, 60)
	if ekli:
		yazi("✓", Vector2(r.end.x - 14, r.position.y + 50), 20, Color(0.6, 1, 0.5), 1, 30)


func ciz_tahta() -> void:
	var r = r_tahta()
	kutu(r, Color(0.55, 0.38, 0.22), 18, Color(0.38, 0.24, 0.12), 4)
	draw_texture_rect(T.tahta, r.grow(-8), true, Color(1.05, 0.95, 0.85))
	var c = r.get_center() + Vector2(0, 6)
	if urun.is_empty():
		yazi("Lavaş ya da ekmek seç", c + Vector2(0, 8), 22, Color(0.3, 0.18, 0.08, 0.7), 1, r.size.x)
		return
	if urun.taban == "lavas":
		if urun.sarili:
			var sk = 1.0 - sar_anim / 0.4
			var w = lerpf(190.0, 150.0, sk)
			var pts = PackedVector2Array()
			for p in elips(c, w, lerpf(80.0, 40.0, sk), 32):
				pts.append(p)
			tex_poly(pts, T.lavas, 1.0, Color(1, 0.97, 0.9))
			for i in 4:
				var x = c.x - w * 0.6 + i * w * 0.38
				draw_line(Vector2(x, c.y - 30), Vector2(x + 26, c.y + 30), Color(0.75, 0.55, 0.3), 3)
			# kâğıt
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - w, c.y + 4), Vector2(c.x - w * 0.15, c.y - 44), Vector2(c.x - w * 0.15, c.y + 44), Vector2(c.x - w * 0.95, c.y + 40)]), Color(0.97, 0.97, 0.95))
			draw_line(Vector2(c.x - w * 0.92, c.y + 18), Vector2(c.x - w * 0.18, c.y - 18), Color(0.8, 0.15, 0.12), 6)
			draw_circle(Vector2(c.x + w * 0.95, c.y), 26, Color(0.75, 0.5, 0.3))
			for i in urun.mlz.size():
				ikon(urun.mlz[i], Vector2(c.x + w * 0.95 + cos(i * 2.1) * 12, c.y + sin(i * 2.1) * 12), 18)
			yazi("Hazır! Müşteriye dokun", Vector2(c.x, r.end.y - 14), 18, Color(1, 1, 0.85), 1, r.size.x, 4, Color(0.2, 0.1, 0.05))
			return
		tex_daire(c, 104, T.lavas, Color(1, 0.98, 0.92))
	else:
		tex_poly(elips(c, 170, 74, 32), T.ekmek, 1.0, Color(1, 0.88, 0.7))
		draw_colored_polygon(elips(c + Vector2(0, -4), 150, 52, 32), Color(1.0, 0.92, 0.75))
		if urun.sarili:
			var yuk = 1.0 - sar_anim / 0.4
			tex_poly(elips(c + Vector2(0, lerpf(-80.0, -16.0, yuk)), 168, 58, 32), T.ekmek, 1.0, Color(1, 0.85, 0.65))
			for i in 4:
				var x = c.x - 90 + i * 60
				draw_line(Vector2(x, c.y - 40), Vector2(x + 26, c.y - 10), Color(0.65, 0.4, 0.15), 3)
			yazi("Hazır! Müşteriye dokun", Vector2(c.x, r.end.y - 14), 18, Color(1, 1, 0.85), 1, r.size.x, 4, Color(0.2, 0.1, 0.05))
			return
	if urun.et != "":
		var renk = Color(1.15, 1.0, 0.8) if urun.et == "tavuk" else Color(0.9, 0.7, 0.6)
		tex_poly(elips(c, 72 if urun.taban == "lavas" else 120, 32, 20), T.et, 1.2, renk)
	var yer = [Vector2(-55, -40), Vector2(50, -38), Vector2(-70, 28), Vector2(62, 30), Vector2(0, -52), Vector2(-15, 40), Vector2(25, 0), Vector2(-35, -5)]
	if urun.taban == "ekmek":
		yer = [Vector2(-110, -10), Vector2(-60, 10), Vector2(-10, -14), Vector2(40, 12), Vector2(90, -8), Vector2(120, 14), Vector2(-130, 16), Vector2(10, 18)]
	for i in urun.mlz.size():
		ikon(urun.mlz[i], c + yer[i % yer.size()], 40)


func ciz_fritoz() -> void:
	var r = r_fritoz()
	kutu(r, Color(0.55, 0.56, 0.6), 12, Color(0.3, 0.3, 0.33), 3)
	draw_texture_rect(T.celik, Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, 70)), true)
	yazi("FRİTÖZ", Vector2(r.get_center().x, r.position.y + 30), 18, Color(0.15, 0.1, 0.08), 1, r.size.x)
	var yag = Rect2(r.position.x + 14, r.position.y + 84, r.size.x - 28, 96)
	kutu(yag, Color(0.75, 0.55, 0.1), 8)
	match fritoz.durum:
		"bos":
			yazi("Dokun:", yag.get_center() + Vector2(0, -6), 16, Color(0.2, 0.1, 0), 1, yag.size.x)
			yazi("kızart (%d çuval)" % stok.patates, yag.get_center() + Vector2(0, 14), 14, Color(0.2, 0.1, 0), 1, yag.size.x)
		"kiz":
			for i in 8:
				var bp = yag.position + Vector2(fmod(i * 37.0 + zaman * 60.0, yag.size.x), yag.size.y - fmod(i * 23.0 + zaman * 50.0, yag.size.y))
				draw_circle(bp, 4, Color(1, 0.9, 0.5, 0.8))
			for i in 7:
				draw_rect(Rect2(yag.position.x + 12 + i * 15, yag.position.y + 30, 8, 46), Color(1, 0.85, 0.45).lerp(Color(0.95, 0.7, 0.2), fritoz.t / fritoz_sure()))
			var o: float = fritoz.t / fritoz_sure()
			kutu(Rect2(yag.position.x, yag.end.y + 8, yag.size.x * o, 10), Color(1, 0.75, 0.2), 5)
		"hazir":
			for i in 9:
				draw_rect(Rect2(yag.position.x + 8 + i * 12, yag.position.y + 18 + (i % 3) * 6, 8, 54), Color(0.98, 0.72, 0.15))
			yazi("HAZIR! Dokun", yag.get_center() + Vector2(0, 8), 18, Color.WHITE, 1, yag.size.x, 4, Color(0.4, 0.2, 0))
	yazi("Hazır patates: %d" % patates_hazir, Vector2(r.get_center().x, r.end.y - 12), 14, Color(0.15, 0.1, 0.08), 1, r.size.x)


func ciz_dolap() -> void:
	var r = Rect2(960, 340, 160, 238)
	kutu(r, Color(0.12, 0.2, 0.28), 12, Color(0.5, 0.6, 0.7), 3)
	for d in ICECEKLER:
		var rr = r_icecek(d)
		var kilitli: bool = d == "salgam" and gel.salgam == 0
		kutu(rr.grow(-3), Color(0.55, 0.75, 0.9, 0.35) if not kilitli else Color(0.2, 0.2, 0.22, 0.6), 8)
		ikon(d, rr.position + Vector2(34, 36), 46)
		yazi(AD[d], Vector2(rr.position.x + 64, rr.position.y + 32), 16, Color.WHITE, 0, 90, 3)
		if kilitli:
			yazi("kilitli", Vector2(rr.position.x + 64, rr.position.y + 54), 13, Color(0.8, 0.8, 0.8), 0, 90)
		else:
			yazi("%d adet" % stok[d], Vector2(rr.position.x + 64, rr.position.y + 54), 13, Color(1, 0.6, 0.5) if stok[d] < 3 else Color(0.85, 0.95, 1), 0, 90)


func ciz_servis() -> void:
	var r = r_servis()
	kutu(r, Color(0.12, 0.07, 0.05, 0.85), 12, Color(0.95, 0.75, 0.3, 0.6), 2)
	yazi("Tepsi:", Vector2(r.position.x + 12, r.position.y + 26), 16, Color(0.95, 0.85, 0.6), 0, 80)
	for i in icecek_tepsi.size():
		ikon(icecek_tepsi[i], r.position + Vector2(100 + i * 40, 20), 30)
	if icecek_tepsi.is_empty():
		yazi("(içecek yok)", Vector2(r.position.x + 75, r.position.y + 26), 14, Color(0.7, 0.65, 0.6), 0, 200)
	# yol gösterici metin
	var m: String = son_adim.get("metin", "")
	if ayar.kolay or gun == 1:
		yazi("Sıradaki: " + m, Vector2(r.position.x + 12, r.position.y + 62), 19, Color(1, 0.9, 0.4), 0, r.size.x - 20, 4)
	var kalan = maxf(0.0, GUN_UZUNLUK - gun_sure)
	if kalan > 0:
		yazi("Kapanışa %d sn" % int(kalan), Vector2(r.position.x + 12, r.position.y + 104), 15, Color(0.85, 0.8, 0.75), 0, 300)
	else:
		yazi("Dükkân kapandı, son müşteriler...", Vector2(r.position.x + 12, r.position.y + 104), 15, Color(1, 0.75, 0.4), 0, 400)


func ciz_musteri(m: Dictionary) -> void:
	var g: Dictionary = m.g
	var x: float = m.x
	var y = 330.0
	var yuru = sin(zaman * 10.0) * 3.0 if m.durum != "bekle" else 0.0
	var oran: float = clamp(m.sabir / m.sabir_max, 0.0, 1.0)
	var bas = Vector2(x, 200 + yuru)
	# gövde
	kutu(Rect2(x - 48, 246 + yuru, 96, 110), g.gomlek, 30)
	if m.tip == "taraftar":
		for i in 3:
			draw_rect(Rect2(x - 40 + i * 30, 252 + yuru, 12, 90), g.ikinci)
		draw_rect(Rect2(x - 36, 238 + yuru, 72, 14), g.ikinci)
	if m.tip == "esnaf":
		draw_colored_polygon(PackedVector2Array([Vector2(x - 48, 256 + yuru), Vector2(x - 8, 256 + yuru), Vector2(x - 20, 340), Vector2(x - 48, 340)]), g.gomlek.darkened(0.4))
		draw_colored_polygon(PackedVector2Array([Vector2(x + 48, 256 + yuru), Vector2(x + 8, 256 + yuru), Vector2(x + 20, 340), Vector2(x + 48, 340)]), g.gomlek.darkened(0.4))
	if m.tip == "ogrenci":
		draw_line(Vector2(x - 36, 250 + yuru), Vector2(x - 30, 330), Color(0.2, 0.2, 0.25), 6)
		draw_line(Vector2(x + 36, 250 + yuru), Vector2(x + 30, 330), Color(0.2, 0.2, 0.25), 6)
	if m.tip == "turist":
		kutu(Rect2(x - 14, 280 + yuru, 28, 20), Color(0.15, 0.15, 0.15), 4)
		draw_circle(Vector2(x, 290 + yuru), 6, Color(0.5, 0.6, 0.7))
	# boyun ve baş
	draw_rect(Rect2(x - 10, 228 + yuru, 20, 22), g.ten.darkened(0.08))
	if m.tip == "teyze":
		draw_circle(bas, 44, g.ikinci.darkened(0.1))
		draw_colored_polygon(PackedVector2Array([bas + Vector2(-44, 0), bas + Vector2(44, 0), bas + Vector2(30, 60), bas + Vector2(-30, 60)]), g.ikinci.darkened(0.1))
		for i in 6:
			draw_circle(bas + Vector2(cos(i * 1.1) * 32, sin(i * 1.1) * 32 - 4), 4, Color(1, 1, 1, 0.6))
	else:
		draw_circle(bas + Vector2(0, -6), 37, g.sac)
	draw_circle(bas, 33, g.ten)
	# yüz
	var goz_y = bas.y - 4
	draw_circle(Vector2(x - 12, goz_y), 4, Color(0.1, 0.08, 0.06))
	draw_circle(Vector2(x + 12, goz_y), 4, Color(0.1, 0.08, 0.06))
	var yuz: String = m.get("yuz", "")
	if yuz == "":
		yuz = "mutlu" if oran > 0.5 else ("duz" if oran > 0.25 else "kizgin")
	if yuz == "kizgin":
		draw_line(Vector2(x - 20, goz_y - 12), Vector2(x - 6, goz_y - 7), Color(0.1, 0.08, 0.06), 3)
		draw_line(Vector2(x + 20, goz_y - 12), Vector2(x + 6, goz_y - 7), Color(0.1, 0.08, 0.06), 3)
		draw_arc(Vector2(x, bas.y + 22), 10, PI + 0.4, TAU - 0.4, 10, Color(0.5, 0.1, 0.1), 3)
		draw_circle(Vector2(x - 20, bas.y + 8), 6, Color(1, 0.3, 0.3, 0.35))
		draw_circle(Vector2(x + 20, bas.y + 8), 6, Color(1, 0.3, 0.3, 0.35))
	elif yuz == "duz":
		draw_line(Vector2(x - 9, bas.y + 16), Vector2(x + 9, bas.y + 16), Color(0.4, 0.15, 0.1), 3)
	else:
		draw_arc(Vector2(x, bas.y + 8), 11, 0.4, PI - 0.4, 10, Color(0.45, 0.12, 0.08), 3)
	if m.tip == "esnaf":
		draw_colored_polygon(PackedVector2Array([Vector2(x - 18, bas.y + 10), Vector2(x + 18, bas.y + 10), Vector2(x + 12, bas.y + 16), Vector2(x, bas.y + 13), Vector2(x - 12, bas.y + 16)]), g.sac.darkened(0.2))
		kutu(Rect2(x - 38, bas.y - 40, 76, 18), Color(0.35, 0.33, 0.3), 8)
		draw_rect(Rect2(x - 20, bas.y - 26, 50, 6), Color(0.3, 0.28, 0.25))
	if m.tip == "ogrenci":
		kutu(Rect2(x - 34, bas.y - 38, 68, 22), g.ikinci, 10)
		draw_rect(Rect2(x - 52, bas.y - 22, 30, 7), g.ikinci.darkened(0.2))
	if m.tip == "turist":
		draw_colored_polygon(elips(Vector2(x, bas.y - 26), 56, 10, 20), Color(0.92, 0.85, 0.6))
		kutu(Rect2(x - 26, bas.y - 54, 52, 30), Color(0.92, 0.85, 0.6), 12)
		draw_rect(Rect2(x - 26, bas.y - 32, 52, 6), Color(0.8, 0.3, 0.25))
	if m.tip == "taraftar":
		draw_rect(Rect2(x - 30, bas.y - 36, 60, 10), g.ikinci)
	# sabır çubuğu + balon
	if m.durum == "bekle":
		ciz_balon(m, oran)
	if m.soz_t > 0.0:
		var a: float = clamp(m.soz_t, 0.0, 1.0)
		var sr = Rect2(x - 105, 270, 210, 36) if m.durum == "git" else Rect2(x - 105, 158 - 120, 210, 0)
		if m.durum == "git":
			kutu(sr, Color(1, 1, 1, 0.92 * a), 12)
			yazi(m.soz, Vector2(x, 294), 14, Color(0.15, 0.1, 0.08, a), 1, 205)


func ciz_balon(m: Dictionary, oran: float) -> void:
	var x: float = m.x
	var o: Dictionary = m.siparis
	var hedef = son_adim.get("m", null)
	var br = Rect2(x - 100, 62, 200, 96)
	var kenar = Color(1, 0.3, 0.25) if m.onay else Color(0.35, 0.3, 0.28)
	kutu(br, Color(1, 1, 1, 0.96), 16, kenar, 3 if m.onay else 2)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 12, br.end.y - 1), Vector2(x + 12, br.end.y - 1), Vector2(x, br.end.y + 14)]), Color(1, 1, 1, 0.96))
	var ekli: Array = urun.get("mlz", []) if not urun.is_empty() and uyumlu(m) else []
	# üst sıra: taban + et + içecekler
	var ust: Array = [o.taban, o.et] + o.icecek
	for i in ust.size():
		var c = Vector2(br.position.x + 24 + i * 40, br.position.y + 26)
		ikon(ust[i], c, 34)
	# alt sıra: malzemeler
	for i in o.mlz.size():
		var c = Vector2(br.position.x + 24 + i * 44, br.position.y + 70)
		ikon(o.mlz[i], c, 36)
		if o.mlz[i] in ekli:
			draw_circle(c + Vector2(13, -12), 9, Color(0.2, 0.7, 0.25))
			yazi("✓", c + Vector2(13, -6), 13, Color.WHITE, 1, 20)
	if m.onay:
		yazi("Yine de ver?", Vector2(x, br.position.y - 4), 16, Color(1, 0.6, 0.45), 1, 200, 4)
	elif m.soz_t > 0.0:
		yazi(m.soz, Vector2(x, br.position.y - 4), 14, Color(1, 1, 1, clamp(m.soz_t, 0.0, 1.0)), 1, 260, 4)
	# fiyat
	yazi(tl(siparis_fiyat(o)), Vector2(br.end.x - 6, br.position.y + 18), 13, Color(0.2, 0.5, 0.2), 2, 90)
	# sabır
	var pr = Rect2(x - 70, br.end.y + 18, 140, 10)
	kutu(pr, Color(0.2, 0.15, 0.12, 0.8), 5)
	var rr = Color(0.4, 0.85, 0.3) if oran > 0.5 else (Color(1, 0.75, 0.2) if oran > 0.25 else Color(1, 0.3, 0.25))
	kutu(Rect2(pr.position, Vector2(max(10.0, pr.size.x * oran), pr.size.y)), rr, 5)


func ciz_duraklat() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_rect(Rect2(-position, vs), Color(0, 0, 0, 0.6))
	yazi("Mola", Vector2(640, 250), 48, Color(1, 0.9, 0.6), 1, 600, 8)
	for b in duraklat_butonlari():
		ciz_buton(b[0], b[1])


func ciz_gun_sonu() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_rect(Rect2(-position, vs), Color(0, 0, 0, 0.55))
	kutu(Rect2(340, 70, 600, 600), Color(0.12, 0.07, 0.05, 0.96), 22, Color(0.95, 0.75, 0.3), 3)
	yazi("Gün %d bitti" % (gun - 1), Vector2(640, 130), 40, Color(1, 0.85, 0.35), 1, 560)
	var toplam = gun_mutlu + gun_yarim + gun_kizgin
	var yildiz = 3 if gun_kizgin == 0 and gun_yarim <= 1 else (2 if gun_kizgin <= 2 else 1)
	if toplam == 0:
		yildiz = 0
	for i in 3:
		ciz_yildiz(Vector2(570 + i * 70, 185), 28, i < yildiz)
	var satir = [
		["Mutlu müşteri", str(gun_mutlu)], ["Yarım ödeyen", str(gun_yarim)], ["Kızıp giden", str(gun_kizgin)],
		["Kazanç", tl(gun_kazanc)], ["Bahşiş (kazanca dahil)", tl(gun_bahsis)], ["Kira", "-" + tl(gun_kira)],
		["Net", tl(gun_kazanc - gun_kira)], ["Kasa", tl(para)], ["Unvan", SEVIYELER[seviye()][1]],
	]
	for i in satir.size():
		yazi(satir[i][0], Vector2(400, 260 + i * 34), 22, Color(0.95, 0.9, 0.8), 0, 300)
		yazi(satir[i][1], Vector2(880, 260 + i * 34), 22, Color(1, 0.85, 0.4) if i >= 6 else Color.WHITE, 2, 300)
	for b in butonlar():
		ciz_buton(b[0], b[1])


func ciz_yildiz(c: Vector2, rr: float, dolu: bool) -> void:
	var pts = PackedVector2Array()
	for i in 10:
		var a = -PI / 2 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (rr if i % 2 == 0 else rr * 0.45))
	draw_colored_polygon(pts, Color(1, 0.8, 0.2) if dolu else Color(0.35, 0.3, 0.25))


func ciz_dukkan() -> void:
	var vs = get_viewport().get_visible_rect().size
	draw_texture_rect(T.duvar, Rect2(-position, vs), true, Color(0.55, 0.45, 0.4))
	draw_rect(Rect2(-position.x, -position.y, vs.x, 62 + position.y), Color(0.12, 0.07, 0.05, 0.95))
	yazi("Toptancı ve usta dükkânı", Vector2(40, 42), 28, Color(1, 0.85, 0.35), 0, 600)
	yazi("Kasa: " + tl(para), Vector2(1240, 42), 28, Color(0.6, 1, 0.55), 2, 400)
	var bl = butonlar()
	for b in bl:
		if b[2] == "sekme_sec":
			var sec: bool = b[3] == dukkan_sekme
			ciz_buton(b[0], b[1], Color(0.82, 0.22, 0.15) if sec else Color(0.35, 0.28, 0.25), 22)
	for k in dukkan_kartlari():
		var r: Rect2 = k.r
		var alinmis: bool = k.fiyat < 0
		var yetmez: bool = not alinmis and para < k.fiyat
		kutu(r, Color(0.98, 0.95, 0.88) if not alinmis else Color(0.75, 0.85, 0.72), 14, Color(0.95, 0.3, 0.2) if k.uyari else Color(0.55, 0.45, 0.35), 3 if k.uyari else 2)
		var ix = 50.0
		if k.ikon != "":
			ikon(k.ikon, r.position + Vector2(44, 44), 54)
			ix = 86.0
		else:
			ciz_kart_resmi(k.kod, r.position + Vector2(44, 44))
			ix = 86.0
		yazi(k.ad, r.position + Vector2(ix, 34), 21, Color(0.2, 0.12, 0.06), 0, 300)
		yazi(k.alt, r.position + Vector2(ix, 62), 15, Color(0.4, 0.32, 0.25), 0, r.size.x - ix - 100)
		if alinmis:
			yazi("Alındı", Vector2(r.end.x - 14, r.position.y + 52), 20, Color(0.15, 0.45, 0.15), 2, 120)
		else:
			kutu(Rect2(r.end.x - 106, r.position.y + 24, 94, 40), Color(0.6, 0.6, 0.6) if yetmez else Color(0.2, 0.55, 0.25), 10)
			yazi(tl(k.fiyat), Vector2(r.end.x - 59, r.position.y + 50), 16, Color.WHITE, 1, 94)
	for b in bl:
		if b[2] != "sekme_sec" and b[2] != "kart_al":
			ciz_buton(b[0], b[1], Color(0.2, 0.55, 0.25) if b[2] == "gun_baslat" else Color(0.35, 0.42, 0.55), 22)
	yazi("Kartın üstüne dokununca satın alırsın.", Vector2(640, 625), 16, Color(1, 0.95, 0.85), 1, 600, 4)


func ciz_kart_resmi(kod: String, c: Vector2) -> void:
	var ad: String = kod.split(":")[1]
	match ad:
		"bicak":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 8), c + Vector2(22, -18), c + Vector2(26, -12), c + Vector2(-20, 14)]), Color(0.85, 0.87, 0.9))
			draw_line(c + Vector2(-20, 12), c + Vector2(-34, 22), Color(0.4, 0.25, 0.12), 8)
		"ocak":
			kutu(Rect2(c - Vector2(24, 26), Vector2(48, 52)), Color(0.4, 0.4, 0.42), 6)
			for i in 3:
				draw_rect(Rect2(c.x - 16 + i * 12, c.y - 18, 6, 36), Color(1, 0.35, 0.1))
		"fritoz":
			ikon("patates", c, 50)
		"et":
			ikon("et", c, 50)
		"salgam":
			ikon("salgam", c, 50)
		"tezgah":
			draw_rect(Rect2(c - Vector2(28, 0), Vector2(56, 20)), Color(0.6, 0.42, 0.25))
			draw_texture_rect(T.mermer, Rect2(c - Vector2(30, 6), Vector2(60, 8)), false)
		"nazar":
			ciz_nazar(c + Vector2(0, 8), 20)
		"sardunya":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 4), c + Vector2(16, 4), c + Vector2(12, 28), c + Vector2(-12, 28)]), Color(0.75, 0.4, 0.2))
			for i in 5:
				draw_circle(c + Vector2(cos(i * 1.3) * 12, -8 + sin(i * 1.3) * 9), 8, Color(0.9, 0.15, 0.25))
		"semaver":
			kutu(Rect2(c - Vector2(16, 24), Vector2(32, 40)), Color(0.82, 0.62, 0.25), 10)
			draw_circle(c + Vector2(0, -28), 8, Color(0.85, 0.3, 0.2))
		"cini":
			ciz_cini_seridi(Rect2(c - Vector2(28, 14), Vector2(56, 28)))
		"neon":
			kutu(Rect2(c - Vector2(30, 16), Vector2(60, 32)), Color(0.1, 0.05, 0.1), 6, Color(1, 0.3, 0.6), 3)
			yazi("AÇIK", c + Vector2(0, 6), 14, Color(1, 0.5, 0.75), 1, 60)


# ---------------------------------------------------------------- otomatik test

func bot_gun(adim_araligi := 0.7) -> Dictionary:
	gun_baslat()
	var dt = 0.1
	var bek = 0.0
	var adimlar = 0
	var guvenlik = 0
	while ekran == Ekran.OYUN and guvenlik < 20000:
		guvenlik += 1
		guncelle(dt)
		bek -= dt
		if bek <= 0.0 and ekran == Ekran.OYUN:
			var a = sonraki_adim()
			if a.kod == "eksik":
				print("  eksik: ", a.metin)
			if a.kod != "bekle":
				uygula(a)
				adimlar += 1
			bek = adim_araligi
	return {"mutlu": gun_mutlu, "yarim": gun_yarim, "kizgin": gun_kizgin, "kazanc": gun_kazanc, "adim": adimlar, "bitti": ekran == Ekran.GUN_SONU}


func selftest() -> void:
	rng.seed = 12345
	print("SELFTEST başladı")
	ayar.kolay = true
	yeni_oyun_degerleri()
	var hata = 0
	# 1) dokunma bölgeleri gerçekten doğru işleve gidiyor mu
	gun_baslat()
	oyun_tikla(r_taban("lavas").get_center())
	if urun.get("taban", "") != "lavas":
		print("HATA: lavaş dokunuşu çalışmadı")
		hata += 1
	oyun_tikla(r_sis("tavuk").get_center())
	if tepsi.tavuk <= 0:
		print("HATA: şiş dokunuşu et kesmedi")
		hata += 1
	oyun_tikla(r_tepsi("tavuk").get_center())
	oyun_tikla(r_mlz("domates").get_center())
	oyun_tikla(r_sar().get_center())
	if not urun.get("sarili", false) or not "domates" in urun.mlz:
		print("HATA: malzeme/sar dokunuşu çalışmadı: ", urun)
		hata += 1
	oyun_tikla(r_icecek("ayran").get_center())
	if icecek_tepsi.size() != 1:
		print("HATA: içecek dokunuşu çalışmadı")
		hata += 1
	oyun_tikla(r_cop().get_center())
	if not urun.is_empty() or not icecek_tepsi.is_empty():
		print("HATA: çöp çalışmadı")
		hata += 1
	oyun_tikla(r_fritoz().get_center())
	if fritoz.durum != "kiz":
		print("HATA: fritöz çalışmadı")
		hata += 1
	# 2) bot ile 6 gün oyna
	yeni_oyun_degerleri()
	var toplam_mutlu = 0
	var toplam_kizgin = 0
	for d in 6:
		var s = bot_gun()
		toplam_mutlu += s.mutlu
		toplam_kizgin += s.kizgin
		print("Gün %d: mutlu %d, yarım %d, kızgın %d, kazanç %d, kasa %d, itibar %d, adım %d" % [gun - 1, s.mutlu, s.yarim, s.kizgin, s.kazanc, para, itibar, s.adim])
		if not s.bitti:
			print("HATA: gün bitmedi")
			hata += 1
		# dükkân: menüden dokunarak
		tikla(butonlar()[0][0].get_center())
		if ekran != Ekran.DUKKAN:
			print("HATA: dükkâna geçilemedi")
			hata += 1
		eksikleri_tamamla()
		for kod in ["a:et", "a:bicak", "a:ocak", "s:nazar", "a:fritoz", "a:salgam", "s:semaver", "a:tezgah"]:
			var once = para
			if para > 6000:
				kart_al(kod)
				if para != once:
					print("  satın alındı: ", kod)
	print("Toplam mutlu: %d, kızgın: %d, kasa: %d, unvan: %s" % [toplam_mutlu, toplam_kizgin, para, SEVIYELER[seviye()][1]])
	if toplam_mutlu < 40:
		print("HATA: bot çok az müşteri doyurdu")
		hata += 1
	if toplam_kizgin > toplam_mutlu / 5:
		print("HATA: çok fazla kızgın müşteri")
		hata += 1
	# 3) kayıt / yükleme
	kayit_var = true
	kaydet()
	var p = para
	para = 0
	yukle()
	if para != p:
		print("HATA: kayıt yüklenemedi")
		hata += 1
	# 4) zor ayar: kolay mod kapalı, bot daha yavaş
	ayar.kolay = false
	var z = bot_gun(1.0)
	print("Kolay kapalı, yavaş bot: mutlu %d, kızgın %d" % [z.mutlu, z.kizgin])
	if hata == 0:
		print("SELFTEST OK")
	else:
		print("SELFTEST HATALI: %d" % hata)
	get_tree().quit(0 if hata == 0 else 1)


func ekran_goruntuleri() -> void:
	rng.seed = 7
	var klasor = "res://../ekranlar"
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("klasor="):
			klasor = a.trim_prefix("klasor=")
	DirAccess.make_dir_recursive_absolute(klasor)
	var cek = func(ad: String):
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(klasor + "/" + ad + ".png")
		print("ekran: ", ad)
	ekran = Ekran.MENU
	await cek.call("1-menu")
	yeni_oyun_degerleri()
	gun = 4
	gel.et = 1
	siss.et.kalan = 30
	gel.salgam = 1
	stok.salgam = 10
	suslar.nazar = true
	suslar.cini = true
	suslar.sardunya = true
	itibar = 60
	gun_baslat()
	for i in 60:
		guncelle(0.1)
	patates_hazir = 3
	tepsi.tavuk = 3
	tepsi.et = 2
	var m = hedef_musteri()
	if m != null:
		taban_tikla(m.siparis.taban)
		tepsi_tikla(m.siparis.et)
		if m.siparis.mlz.size() > 0:
			mlz_tikla(m.siparis.mlz[0])
	fritoz = {"durum": "kiz", "t": 2.0}
	await cek.call("2-oyun")
	if m != null:
		for x in m.siparis.mlz:
			if not x in urun.mlz:
				mlz_tikla(x)
		sar_tikla()
		sar_anim = 0.0
	await cek.call("3-sarildi")
	ekran = Ekran.DUKKAN
	await cek.call("4-dukkan")
	dukkan_sekme = 1
	await cek.call("5-aletler")
	gun_mutlu = 9
	gun_kazanc = 1450
	gun_bahsis = 160
	gun_kira = 160
	ekran = Ekran.GUN_SONU
	await cek.call("6-gunsonu")
	ekran = Ekran.NASIL
	await cek.call("7-nasil")
	get_tree().quit()
