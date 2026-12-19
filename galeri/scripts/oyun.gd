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
var hiz_carpani := 1.0      # "Müşteri bekle" ile zaman hızlanır
var kayit_kullan := true    # testlerde kapalı
var olaylar_acik := true    # testlerde müşteriler elle çağrılır
var galeri_is: GaleriIs
var _kamera_tw: Tween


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
	ofis_isigi.omni_range = 6.5
	ofis_isigi.visible = false
	add_child(ofis_isigi)
	_gorunumleri_kur()

	hud = Hud.new()
	add_child(hud)
	hud.kontroller.arac = arac
	hud.kontroller.kamera_kaydir.connect(kamera.kaydir)
	hud.harita.hazirla(kasaba, arac)
	hud.eylem.connect(_eylem)
	hud.arabaya_bin.connect(arabaya_bin)
	hud.galeri_gorunum.connect(gorunume_gec)
	hud.perf_testi.connect(performans_testi)
	galeri_is = GaleriIs.new(self)
	add_child(galeri_is)
	galeri_is.yukle()
	hud.para_yaz(para)
	Ayar.degisti.connect(_kalite)
	_kalite()
	Ses.motor_calis(true)
	Ses.ortam_calis(true)
	hud.mesaj("Günaydın! Galerin kasaba girişinde, haritada G harfi.", 5.0)
	_isit.call_deferred()


## Isınma: bütün araç ve karakter modellerini açılışta yükler ve kara ekranın arkasında bir kez
## çizdirir. Böylece gölgelendiriciler (shader) ve modeller oyun sırasında, ilk müşteri ya da araç
## geldiğinde değil, açılışta hazırlanır; o anlardaki takılma ortadan kalkar.
func _isit() -> void:
	hud.karartma.color = Color(0, 0, 0, 1)
	var kok := Node3D.new()
	kok.name = "Isinma"
	add_child(kok)
	var kt := kamera.global_transform
	kok.global_transform = Transform3D(kt.basis, kt.origin + kt.basis * Vector3(0, -1.0, -7.0))
	var modeller := {"pikap": true}
	for k: Dictionary in AracVeri.KATALOG:
		modeller[k["model"]] = true
	var x := -3.0
	for ad: String in modeller:
		var m := AracModel.yap(ad, Color(0.6, 0.6, 0.6), 0.2, 0.1)
		kok.add_child(m)
		m.position = Vector3(x, 0, 0)
		x += 0.4
	var rng := RandomNumberGenerator.new()
	for ad: String in Kisi.MODELLER:
		var kisi := Kisi.yap(ad, rng)
		kok.add_child(kisi)
		kisi.position = Vector3(rng.randf_range(-2, 2), 0, 1.5)
	for i in 3:
		await get_tree().process_frame
	kok.queue_free()
	hud.karart(0.0, 0.6)


func _kalite() -> void:
	ortam.kalite_uygula()
	kasaba.kalite_uygula()
	var k := clampi(Ayar.kalite, 0, 2)
	# 3B çözünürlüğü kaliteye göre düşür (dokunmatik arayüz tam çözünürlükte, net kalır)
	get_viewport().scaling_3d_scale = [0.7, 0.85, 1.0][k]
	# düşük kalitede 30 FPS sabit: dalgalanan 40-50 FPS yerine düzenli kare akışı takılma hissini giderir
	Engine.max_fps = 30 if k == 0 else 60


func _gorunumleri_kur() -> void:
	var g: Dictionary = kasaba.yer("galeri1")
	var o: Dictionary = kasaba.yer("ofis")
	var c := Vector3(g["merkez"][0], 0, g["merkez"][1])
	var op := Vector3(o["p"][0], 0, o["p"][2])
	gorunumler = [
		{"ad": "Saha", "p": c + Vector3(-11.0, 3.4, -11.5), "b": c + Vector3(3.0, 0.4, 2.5), "fov": 62.0},
		{"ad": "Giriş ve tabela", "p": c + Vector3(9.0, 1.7, -23.0), "b": c + Vector3(0.0, 2.6, -8.0), "fov": 58.0},
		{"ad": "Ofis", "p": op + Vector3(-3.55, 2.1, -1.4), "b": op + Vector3(1.4, 0.75, 0.9), "fov": 74.0, "ic": true},
		{"ad": "Masa", "p": op + Vector3(0.15, 1.72, 1.58), "b": op + Vector3(-0.5, 0.92, -0.7), "fov": 68.0, "ic": true},
	]


func _process(dt: float) -> void:
	# saat
	dakika += dt / DAKIKA_SANIYE * hiz_carpani
	if dakika >= KAPANIS + 120.0:
		dakika = KAPANIS + 120.0
	hud.saat_yaz(gun, dakika)
	_saat_isik += dt
	if _saat_isik > 2.0:
		_saat_isik = 0.0
		ortam.saat_ayarla(dakika / 60.0)
	if mod == "surus":
		Ses.motor_ayarla(arac.motor_oran(), arac.gaz)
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
	surus_etkin(false)
	mod = "galeri"
	await hud.karart(0.0)


func gorunume_gec(i: int) -> void:
	if _kamera_tw:
		_kamera_tw.kill()
	gorunum_i = wrapi(i, 0, gorunumler.size())
	var v: Dictionary = gorunumler[gorunum_i]
	sabit_kamera.position = v["p"]
	sabit_kamera.look_at(v["b"], Vector3.UP)
	sabit_kamera.fov = v["fov"]
	var ic: bool = v.get("ic", false)
	ofis_isigi.visible = ic
	if ic:
		var o: Dictionary = kasaba.yer("ofis")
		ofis_isigi.position = Vector3(o["p"][0], 2.6, o["p"][2])
	hud.gorunum_etiket.text = v["ad"]
	hud.aktif_gorunum(gorunum_i)
	Ses.cal("tik", -10.0)


## Görüşmelerde kullanılan serbest kamera konumu (yumuşak geçişle).
func ozel_gorunum(p: Vector3, b: Vector3, fov: float, ic: bool) -> void:
	var hedef := Transform3D(Basis(), p).looking_at(b, Vector3.UP)
	var bas := sabit_kamera.global_transform
	var bas_fov := sabit_kamera.fov
	ofis_isigi.visible = ic
	if ic:
		var o: Dictionary = kasaba.yer("ofis")
		ofis_isigi.position = Vector3(o["p"][0], 2.6, o["p"][2])
	if _kamera_tw:
		_kamera_tw.kill()
	_kamera_tw = create_tween()
	_kamera_tw.tween_method(func(t: float) -> void:
		var s := smoothstep(0.0, 1.0, t)
		sabit_kamera.global_transform = bas.interpolate_with(hedef, s)
		sabit_kamera.fov = lerpf(bas_fov, fov, s), 0.0, 1.0, 0.45)


func arabaya_bin() -> void:
	if mod != "galeri":
		return
	mod = "gecis"
	await hud.karart(1.0)
	Ses.cal("kapi", -4.0)
	surus_etkin(true)
	kamera.current = true
	ofis_isigi.visible = false
	hud.mod(false)
	arac.kilitli = false
	Ses.motor_calis(true)
	mod = "surus"
	await hud.karart(0.0)


## Galerideyken sürüşle ilgili her şey durur: dokunmatik araba tuşları, araç fiziği, takip kamerası
## ve mini harita. Hem arka planda tuşa basılmasını önler hem de boşuna işlemci harcamaz.
func surus_etkin(acik: bool) -> void:
	var k := hud.kontroller
	k.birak_hepsini()
	k.set_process(acik)
	k.set_process_input(acik)
	arac.gaz = 0.0
	arac.fren = 0.0
	arac.el_freni = false
	arac.direksiyon_girdi = 0.0
	arac.set_physics_process(acik)
	arac.set_process(acik)
	kamera.set_process(acik)
	if hud.harita:
		hud.harita.set_process(acik)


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
