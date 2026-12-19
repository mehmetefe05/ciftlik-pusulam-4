class_name Oyun
extends Node3D
## Oyunun ana sahnesi: kasaba, oyuncunun pikabı, takip kamerası, arayüz.
## Kasabada sürülür; galerinin önünde "Park et ve galeriye gir" ile sabit kameralı
## galeri görünümlerine geçilir, "Arabaya bin" ile geri dönülür. Oyun saati akar.

const DAKIKA_SANIYE := 1.0   # 1 gerçek saniye = 1 oyun dakikası
const ACILIS := 8 * 60.0
const KAPANIS := 20 * 60.0

var ortam: Ortam
var kasaba: Kasaba
var arac: AracSurus
var kamera: KameraTakip
var sabit_kamera: Camera3D
var ofis_isigi: OmniLight3D
var hud: Hud
var para := 5000
var gun := 1
var dakika := ACILIS
var mod := "surus"   # "surus" | "galeri" | "gecis"
var gorunumler: Array = []
var gorunum_i := 0
var _bolge := ""
var _saat_isik := 0.0
var _oto_pilot: OtoPilot
var _perf: Dictionary = {}


func _ready() -> void:
	ortam = Ortam.new()
	add_child(ortam)
	kasaba = Kasaba.new()
	add_child(kasaba)

	arac = AracSurus.new()
	add_child(arac)
	arac.kur(kasaba, "pikap", Color(0.56, 0.66, 0.6), 0.15, 0.05)
	arac.konumla(Vector3(-150, 0, -2.5), PI / 2)
	arac.carpti.connect(_carpti)

	kamera = KameraTakip.new()
	kamera.hedef = arac
	add_child(kamera)
	kamera.current = true

	sabit_kamera = Camera3D.new()
	sabit_kamera.fov = 60
	sabit_kamera.far = 600
	add_child(sabit_kamera)
	ofis_isigi = OmniLight3D.new()
	ofis_isigi.light_color = Color(1.0, 0.9, 0.75)
	ofis_isigi.light_energy = 1.4
	ofis_isigi.omni_range = 5.5
	ofis_isigi.visible = false
	add_child(ofis_isigi)
	_gorunumleri_kur()
	_tabela_yazisi()

	hud = Hud.new()
	add_child(hud)
	hud.kontroller.arac = arac
	hud.kontroller.kamera_kaydir.connect(kamera.kaydir)
	hud.harita.hazirla(kasaba, arac)
	hud.eylem.connect(_eylem)
	hud.arabaya_bin.connect(arabaya_bin)
	hud.galeri_onceki.connect(func() -> void: gorunume_gec(gorunum_i - 1))
	hud.galeri_sonraki.connect(func() -> void: gorunume_gec(gorunum_i + 1))
	hud.perf_testi.connect(performans_testi)
	hud.para_yaz(para)
	Ayar.degisti.connect(_kalite)
	_kalite()
	Ses.motor_calis(true)
	Ses.ortam_calis(true)
	hud.mesaj("Günaydın! Galerin kasaba girişinde, haritada G harfi.", 5.0)


func _kalite() -> void:
	ortam.kalite_uygula()
	kasaba.kalite_uygula()
	# düşük kalitede 3B çözünürlüğü biraz düşür (dokunmatik arayüz net kalır)
	get_viewport().scaling_3d_scale = [0.8, 0.9, 1.0][clampi(Ayar.kalite, 0, 2)]


func _tabela_yazisi() -> void:
	var t: Dictionary = kasaba.yer("tabela")
	if t.is_empty():
		return
	var l := Label3D.new()
	l.text = "OTO GALERİ"
	l.font = Arayuz.font()
	l.font_size = 120
	l.pixel_size = 0.0045
	l.modulate = Color("1d2733")
	l.outline_size = 0
	l.position = Vector3(t["p"][0], t["p"][1] + 0.1, t["p"][2] - 0.02)
	l.rotation.y = PI  # yola (kuzeye) baksın
	l.visibility_range_end = 120.0
	add_child(l)
	var l2 := l.duplicate() as Label3D
	l2.text = "Güvenilir alım satım"
	l2.font_size = 52
	l2.position.y -= 0.42
	add_child(l2)


func _gorunumleri_kur() -> void:
	var g: Dictionary = kasaba.yer("galeri1")
	var o: Dictionary = kasaba.yer("ofis")
	var c := Vector3(g["merkez"][0], 0, g["merkez"][1])
	var op := Vector3(o["p"][0], 0, o["p"][2])
	gorunumler = [
		{"ad": "Saha", "p": c + Vector3(13.5, 4.3, 11.5), "b": c + Vector3(-2.0, 0.4, -2.5), "fov": 62.0},
		{"ad": "Giriş ve tabela", "p": c + Vector3(13.0, 2.4, -17.5), "b": c + Vector3(-2.0, 1.5, 5.0), "fov": 60.0},
		{"ad": "Ofis", "p": op + Vector3(-2.7, 2.05, -0.95), "b": op + Vector3(1.2, 1.0, 0.7), "fov": 72.0, "ic": true},
	]


func _process(dt: float) -> void:
	# saat
	dakika += dt / DAKIKA_SANIYE
	if dakika >= KAPANIS + 120.0:
		dakika = KAPANIS + 120.0
	hud.saat_yaz(gun, dakika)
	_saat_isik += dt
	if _saat_isik > 2.0:
		_saat_isik = 0.0
		ortam.saat_ayarla(dakika / 60.0)
	if mod == "surus":
		Ses.motor_ayarla(absf(arac.hiz) / arac.max_hiz, arac.gaz)
		hud.hiz_etiket.text = str(int(round(arac.km_saat())))
		_bolge_kontrol()
	if _oto_pilot:
		_oto_pilot.adim(dt)


func _bolge_kontrol() -> void:
	var p := Vector2(arac.global_position.x, arac.global_position.z)
	var yeni := ""
	var yerler: Dictionary = kasaba.veri["yerler"]
	for ad in ["galeri1", "benzinlik", "yedek_parca", "oto_pazari", "ev1"]:
		if not yerler.has(ad):
			continue
		var b: Array = yerler[ad]["bolge"]
		if p.distance_to(Vector2(b[0], b[1])) < float(b[2]) + 2.0:
			yeni = ad
	if yeni != _bolge:
		_bolge = yeni
		hud.eylem_dugme.visible = yeni != ""
		match yeni:
			"galeri1":
				hud.eylem_dugme.text = "Park et ve galeriye gir"
			"benzinlik":
				hud.eylem_dugme.text = "Benzinlik"
			"yedek_parca":
				hud.eylem_dugme.text = "Yedek parça dükkânı"
			"oto_pazari":
				hud.eylem_dugme.text = "Oto pazarı"
			"ev1":
				hud.eylem_dugme.text = "Evim"


func _eylem() -> void:
	Ses.cal("tik", -6.0)
	match _bolge:
		"galeri1":
			if absf(arac.hiz) > 3.0:
				hud.mesaj("Önce yavaşla")
				return
			galeriye_gir()
		"benzinlik":
			hud.mesaj("Yakıt ve oto yıkama sonraki aşamalarda açılacak")
		"yedek_parca":
			hud.mesaj("Yedek parça dükkânı sonraki aşamalarda açılacak")
		"oto_pazari":
			hud.mesaj("Oto pazarı ve açık artırma sonraki aşamalarda açılacak")
		"ev1":
			hud.mesaj("Eve dönüp uyumak gün yapısıyla gelecek")


func galeriye_gir() -> void:
	if mod != "surus":
		return
	mod = "gecis"
	arac.kilitli = true
	await hud.karart(1.0)
	var g: Dictionary = kasaba.yer("galeri1")
	var pk: Array = g["park"]
	arac.konumla(Vector3(pk[0], 0, pk[1]), float(pk[2]))
	Ses.motor_calis(false)
	Ses.cal("kapi", -4.0)
	sabit_kamera.current = true
	gorunume_gec(0)
	hud.mod(true)
	mod = "galeri"
	await hud.karart(0.0)


func gorunume_gec(i: int) -> void:
	gorunum_i = wrapi(i, 0, gorunumler.size())
	var v: Dictionary = gorunumler[gorunum_i]
	sabit_kamera.position = v["p"]
	sabit_kamera.look_at(v["b"], Vector3.UP)
	sabit_kamera.fov = v["fov"]
	var ic: bool = v.get("ic", false)
	ofis_isigi.visible = ic
	if ic:
		var o: Dictionary = kasaba.yer("ofis")
		ofis_isigi.position = Vector3(o["p"][0], 2.55, o["p"][2])
	hud.gorunum_etiket.text = "%s  (%d/%d)" % [v["ad"], gorunum_i + 1, gorunumler.size()]
	Ses.cal("tik", -10.0)


func arabaya_bin() -> void:
	if mod != "galeri":
		return
	mod = "gecis"
	await hud.karart(1.0)
	Ses.cal("kapi", -4.0)
	kamera.current = true
	ofis_isigi.visible = false
	hud.mod(false)
	arac.kilitli = false
	Ses.motor_calis(true)
	mod = "surus"
	await hud.karart(0.0)


func _carpti(siddet: float) -> void:
	kamera.sars(clampf(siddet / 12.0, 0.2, 1.0))
	Ses.cal("carpma", lerpf(-12.0, 0.0, clampf(siddet / 14.0, 0.0, 1.0)), randf_range(0.9, 1.1))
	if Engine.has_singleton("Input") and OS.has_feature("mobile"):
		Input.vibrate_handheld(60)


## Ayarlardaki performans testi: araç kendi kendine bir tur atar, FPS ölçülür.
func performans_testi(sure := 60.0) -> void:
	if mod != "surus":
		return
	_oto_pilot = OtoPilot.new(arac, OtoPilot.TUR, sure)
	hud.kontroller.visible = false
	hud.mesaj("Performans testi: araç kendi sürüyor (%d sn)" % int(sure), 3.0)
	arac.konumla(Vector3(-140, 0, 2.5), -PI / 2)
	await _oto_pilot.bitti
	var s := _oto_pilot.sonuc()
	_perf = s
	_oto_pilot = null
	hud.kontroller.visible = true
	arac.gaz = 0
	arac.fren = 0
	hud.mesaj("Ortalama %d FPS • en düşük %d FPS • kare süresi %.1f ms" % [s["ort"], s["min"], s["ms"]], 8.0)
	print("PERF ort=%d min=%d ms=%.1f" % [s["ort"], s["min"], s["ms"]])
