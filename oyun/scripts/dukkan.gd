class_name Dukkan
extends Node3D
## Sabit dükkân sahnesi, ışık, sokak, raf gözleri, koli arabaları ve kamera.

const KAMERA := {
	"kasa": {"p": Vector3(0, 2.66, 3.15), "b": Vector3(0, 1.20, -.30), "f": 37.0},
	"odeme": {"p": Vector3(0, 2.50, 2.42), "b": Vector3(0, .98, .20), "f": 43.0},
	"raf": {"p": Vector3(.45, 1.95, -3.0), "b": Vector3(-3.7, .80, -3.0), "f": 37.5},
	"dolap": {"p": Vector3(-.45, 1.95, -2.92), "b": Vector3(3.7, .80, -2.92), "f": 37.5},
	"kasa_oto": {"p": Vector3(-.25, 2.95, 3.3), "b": Vector3(.05, 1.12, -.35), "f": 41.0},
	"kart": {"p": Vector3(.10, 2.12, 1.62), "b": Vector3(.10, 1.02, .02), "f": 40.0},
	"raf2": {"p": Vector3(.45, 1.95, -6.2), "b": Vector3(-3.7, .80, -6.2), "f": 37.5},
	"dolap2": {"p": Vector3(-.45, 1.95, -6.0), "b": Vector3(3.7, .80, -6.0), "f": 37.5},
	"manav": {"p": Vector3.ZERO, "b": Vector3.ZERO, "f": 44.0},
	"dondurucu": {"p": Vector3.ZERO, "b": Vector3.ZERO, "f": 58.0},
	"menu": {"p": Vector3(2.9, 1.75, 1.6), "b": Vector3(-1.0, 1.15, -3.4), "f": 46.0},
}
const ARABA := {"raf": Vector3(-1.80, 0, -3.0), "dolap": Vector3(1.80, 0, -3.0), "raf2": Vector3(-1.80, 0, -6.2), "dolap2": Vector3(1.80, 0, -6.0), "manav": Vector3(-.75, 0, -4.4), "dondurucu": Vector3(2.5, 0, .22)}
## Dikey dondurucu: sağ duvarda, tezgâhın sağ ucunun önünde (içecek dolabına girmesin diye arası açık)
const DONDUR := Vector3(3.55, 0, -.55)
## Market arabalarının durduğu yer (girişte, kapının sağı)
const PARK_N := 6
## Bakkal sağa doğru genişletildi: sağ duvar ve sağdaki dolaplar bu kadar sağda (markette 0)
const SAG := .9


static func sag() -> float:
	return 0.0 if market() else SAG


## Sağ taraftaki birimin bakkaldaki kayması
static func sag_v(yer: String) -> Vector3:
	return Vector3(sag(), 0, 0) if yer in ["dolap", "ekmek", "dondurucu"] else Vector3.ZERO
const RAFLAR := ["raf", "dolap", "raf2", "dolap2", "manav", "dondurucu"]

var cam: Camera3D
var gunes: DirectionalLight3D
var ortam: Environment
var sokak_mat: StandardMaterial3D
var yer_mat: Array[StandardMaterial3D] = []
var ampul: Array[StandardMaterial3D] = []
var yuva_mm: Array[MultiMeshInstance3D] = []
var yuva_t: Array[Transform3D] = []
var etiket_vp: SubViewport
var etiket_l: Array[Label] = []
var etiket_q: Array[MeshInstance3D] = []
var tabela: Array[MeshInstance3D] = []
var sokak_n: Node3D
var manav_n: Node3D
var dondur_n: Node3D
var neon_l: Label3D
var araba := {}
var gorunum := "kasa"
var _tw: Tween
var arabalar: Array[Node3D] = []
var oto_mat := []
var _tab_y := 1104
var _atlas_h := 1564


func kur() -> void:
	_isik()
	_sokak()
	_yuvalar()
	_etiketler()
	oda_kur()
	birimleri_kur()
	for v: String in raflar():
		var a := Node3D.new()
		if market() and v not in ["manav"]:
			a.transform = _market_araba(v)
		else:
			a.position = ARABA[v] + (Vector3(sag(), 0, 0) if v in ["dolap", "dolap2", "dondurucu"] else Vector3.ZERO)
			a.rotation_degrees.y = 90.0 if v.begins_with("raf") else (0.0 if v == "manav" else -90.0)
		if v == "dondurucu":
			a.scale = Vector3(.7, 1, .7)
		a.add_child(Gorsel.esya("araba"))
		a.visible = false
		add_child(a)
		araba[v] = a
	yerleri_yenile()
	cam = Camera3D.new()
	cam.near = .1
	cam.far = 45.0
	add_child(cam)
	_kamera_koy("menu")
	gorunum = "menu"
	get_viewport().size_changed.connect(func() -> void: cam.fov = _fov(_kf(gorunum)))
	saat(9.0)


func _isik() -> void:
	if RenderingServer.get_rendering_device() == null and DisplayServer.get_name() != "headless":
		_gl = 1.4
	ortam = Environment.new()
	ortam.background_mode = Environment.BG_COLOR
	ortam.background_color = Color(.6, .78, .95)
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ortam.ambient_light_color = Color(1, .93, .84)
	ortam.ambient_light_energy = .62
	ortam.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	ortam.glow_enabled = false
	ortam.glow_intensity = .35
	ortam.glow_bloom = .03
	ortam.glow_hdr_threshold = 1.1
	ortam.adjustment_enabled = true
	ortam.adjustment_saturation = 1.02
	ortam.adjustment_contrast = 1.04
	var w := WorldEnvironment.new()
	w.environment = ortam
	add_child(w)
	gunes = DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-62, 28, 0)
	gunes.light_energy = .55
	gunes.light_color = Color(1, .93, .82)
	gunes.light_specular = .6
	gunes.shadow_enabled = false
	gunes.shadow_blur = 1.6
	gunes.shadow_opacity = .75
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	gunes.directional_shadow_max_distance = 10.0
	add_child(gunes)


var kabuk: Node3D            # oda (büyüyünce değişir)
var suslu: Node3D
var birim_n := {}            # raf birimi -> düğüm
var bos_yer := {}            # alınmamış birimin yer işareti
var _lamba := 1.0
var _kes := 1.0
var zincir_q: MeshInstance3D
var sabit_n: Node3D          # depo kapısı, tabure, rozetler, dede eşyaları
var _saat := 9.0

# blender_dukkan.py'deki malzemelerle aynı: doku, renk (doğrusal), pürüz, metal
const MLZ := {"zemin": ["zemin", Vector3(1, 1, 1), .38, 0.0], "siva": ["siva", Vector3(1, .97, .90), .9, 0.0], "lambri": ["ahsap", Vector3(.70, .64, .60), .55, 0.0],
	"ahsap": ["ahsap", Vector3(.92, .90, .88), .5, 0.0], "ahsap_koyu": ["ahsap", Vector3(.42, .36, .33), .5, 0.0], "fayans": ["fayans", Vector3(1, 1, 1), .25, 0.0],
	"yesil": ["", Vector3(.040, .135, .095), .4, 0.0], "krem": ["", Vector3(.90, .85, .74), .6, 0.0], "beyaz": ["", Vector3(.88, .90, .91), .3, 0.0], "mavi": ["", Vector3(.018, .115, .36), .35, 0.0],
	"metal": ["", Vector3(.62, .64, .66), .3, .3], "koyu": ["", Vector3(.09, .09, .10), .4, 0.0], "kirmizi": ["", Vector3(.45, .035, .025), .4, 0.0], "mermer": ["", Vector3(.86, .83, .78), .22, 0.0],
	"cuval": ["siva", Vector3(.72, .58, .38), .95, 0.0], "bitki": ["", Vector3(.16, .36, .12), .6, 0.0], "toprak": ["", Vector3(.66, .31, .18), .8, 0.0], "patates": ["", Vector3(.70, .52, .28), .8, 0.0],
	"sogan": ["", Vector3(.66, .30, .14), .5, 0.0], "tavan": ["", Vector3(.93, .90, .84), .9, 0.0]}


func _koz(kat: String) -> Vector3:
	for x: Array in Veri.KOZMETIK:
		if x[0] == kat and x[1] == Durum.sec(kat):
			return x[3]
	return Vector3.ONE


func _sabit_model(ad: String, lm_ad: String, ust: Node3D, oda: bool) -> void:
	var d := (load("res://models/%s.glb" % ad) as PackedScene).instantiate()
	ust.add_child(d)
	var m: MeshInstance3D = d.find_children("*", "MeshInstance3D", true, false)[0]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if oda and not market():
		m.mesh = _genis(ad, m.mesh)
	var sh: Shader = load("res://scripts/sabit.gdshader")
	var lm: Texture2D = load(Dil.doku(lm_ad))
	var beyaz := GradientTexture1D.new()
	beyaz.gradient = Gradient.new()
	beyaz.gradient.set_color(0, Color.WHITE)
	beyaz.gradient.set_color(1, Color.WHITE)
	for i in m.mesh.get_surface_count():
		var k := m.mesh.surface_get_material(i).resource_name
		if k == "isik":
			m.set_surface_override_material(i, Gorsel.isiksiz("", Color(2.2, 1.9, 1.35) if Durum.var_mi("isik") or market() else Color(.9, .7, .42)))
			continue
		var t: Array = (MLZ.get(k, ["", Vector3.ONE, .6, 0.0]) as Array).duplicate()
		if oda and market():
			# Halil Market bakımlı: eski sıva/beton yok, tabletteki görünüm seçimleri geçerli
			if k == "siva":
				t[1] = _koz("duvar")
			elif k == "zemin":
				t[0] = Durum.sec("zemin")
			elif k == "fayans":
				t[0] = Durum.sec("fayans")
		elif oda:
			# dededen kalma hâl: dökük sıva, çatlak beton
			if k == "siva" and Durum.var_mi("boya"):
				t[1] = _koz("duvar")
			elif k == "fayans":
				t[0] = Durum.sec("fayans")
			elif k == "zemin" and Durum.var_mi("zemin"):
				t[0] = Durum.sec("zemin")
			if k == "siva" and not Durum.var_mi("boya"):
				t[0] = "siva_eski"
			elif k == "zemin" and not Durum.var_mi("zemin"):
				t[0] = "zemin_eski"
				t[2] = .8
			elif k == "lambri" and not Durum.var_mi("boya"):
				t[1] = Vector3(.52, .47, .43)
			elif k == "tavan" and not Durum.var_mi("boya"):
				t[1] = Vector3(.66, .61, .52)
		var s := ShaderMaterial.new()
		s.shader = sh
		s.set_shader_parameter("doku", load(Dil.doku(t[0])) if t[0] != "" else beyaz)
		s.set_shader_parameter("isik", lm)
		s.set_shader_parameter("renk", t[1])
		s.set_shader_parameter("puruz", t[2])
		s.set_shader_parameter("metal", t[3])
		m.set_surface_override_material(i, s)


## Bakkal odası sağa genişler: sağ duvarın (x > 3.5) köşeleri SAG kadar kayar; zemin, tavan
## ve ön duvar esner. Bir kez hesaplanır, önbellekte kalır.
static var _genis_c := {}


static func _genis(ad: String, ms: Mesh) -> Mesh:
	if _genis_c.has(ad):
		return _genis_c[ad]
	var am := ArrayMesh.new()
	for i in ms.get_surface_count():
		var ar: Array = ms.surface_get_arrays(i)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		for k in v.size():
			if v[k].x > 3.5:
				v[k].x += SAG
		ar[Mesh.ARRAY_VERTEX] = v
		am.add_surface_from_arrays(ms.surface_get_primitive_type(i), ar)
		am.surface_set_material(i, ms.surface_get_material(i))
	_genis_c[ad] = am
	return am


## Odayı ve süsleri alınan geliştirmelere göre yeniden kurar
func oda_kur() -> void:
	if kabuk:
		kabuk.queue_free()
	kabuk = Node3D.new()
	add_child(kabuk)
	var b := Durum.var_mi("genislet")
	if market():
		_sabit_model("oda_m", "isik_oda_m", kabuk, true)
	else:
		_sabit_model("oda_b" if b else "oda_a", "isik_oda_b" if b else "isik_oda_a", kabuk, true)
	_lamba = 1.0 if Durum.var_mi("isik") or market() else .74
	var z := Durum.on_z()
	if Durum.var_mi("cicek"):
		Gorsel.yuzey(Vector2(.62, .83), Vector3(3.62 + sag(), 1.62, z + .015), Gorsel.resim("afis1", .7), kabuk)
		Gorsel.yuzey(Vector2(.54, .72), Vector3(1.52, 1.50, z + .015), Gorsel.resim("afis2", .7), kabuk)
		# köşelerde: raflara ve araba yerine değmez
		var kl := [Vector3(-3.6, 0, z + .36), Vector3(3.6 + sag(), 0, z + .42)]
		if market():
			kl = [Vector3(7.1, 0, 1.95), Vector3(-9.35, 0, -14.6), Vector3(9.35, 0, -14.6)]
		for p: Vector3 in kl:
			var f := Gorsel.esya("bitki")
			f.position = p
			f.scale = Vector3.ONE * (1.0 if p.x < 0 else .8)
			kabuk.add_child(f)
	for q in 2:
		for k in 2:
			if not market():
				Gorsel.yuzey(Vector2(.27, .34), Vector3(.54 + k * .31, .46 + q * .32, z + .51 - q * .12), Gorsel.resim("gazete", .8), kabuk, Vector3(-14, 0, 0))
	# dedenin fotoğrafı kapının yanındaki duvarda
	Gorsel.yuzey(Vector2(.34, .43), Vector3(1.52, 2.14, z + .02), Gorsel.resim("foto_dede", .5), kabuk)
	var cam_m := StandardMaterial3D.new()
	cam_m.albedo_color = Color(.8, .92, 1, .10)
	cam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if market():
		Gorsel.yuzey(Vector2(11.6, 2.33), Vector3(-3.95, 1.585, z - .07), cam_m, kabuk)
		Gorsel.yuzey(Vector2(6.7, 2.33), Vector3(6.4, 1.585, z - .07), cam_m, kabuk)
	else:
		Gorsel.yuzey(Vector2(4.7, 2.1), Vector3(-1.15, 1.48, z - .07), cam_m, kabuk)
	if sokak_n:
		sokak_n.position.z = z + 6.0
		sokak_n.rotation.y = 0.0
		if market():
			# vitrin kasaların arkasında: sokak o tarafta
			sokak_n.position.z = -3.6
			sokak_n.rotation.y = PI
	zincir_kur()
	esya_kur()
	_kapi_kur()
	saat(_saat)


# ---------- bakkalın kapısı ve kepengi
## Kapı sağ kasasından menteşeli, içeri doğru 90° açılır; kepenk dışarıda,
## pencereyi ve kapıyı kapatır, yukarı sarılarak kalkar.
var kapi_n: Node3D
var kepenk_n: Array[Node3D] = []
var kapi_yazi: Label3D
var kepenk_mat: StandardMaterial3D
var kapi_acik := false
var kepenk_acik := false
var _kapi_tw: Tween
var _kep_tw: Tween
const KAPI_X := 2.995
const KAPI_G := 1.09
const KAPI_H := 2.385


func _kapi_kur() -> void:
	kapi_n = null
	kepenk_n = []
	kapi_yazi = null
	if market():
		return
	var z := Durum.on_z()
	var yesil := Gorsel.duz(Color(.22, .40, .34), .45)
	var krom := Gorsel.duz(Color(.80, .81, .83), .25, .85)
	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color(.78, .9, 1, .16)
	cam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam.roughness = .05
	cam.metallic_specular = .9
	cam.cull_mode = BaseMaterial3D.CULL_DISABLED
	var piv := Node3D.new()
	piv.name = "kapi"
	piv.position = Vector3(KAPI_X, .006, z - .07)
	kabuk.add_child(piv)
	var g := KAPI_G
	var h := KAPI_H
	var d := .045
	# kasa (dikey ve yatay kayıtlar), alt tabla, üst ve alt cam
	Gorsel.kutu(Vector3(.075, h, d), Vector3(-.0375, h / 2, 0), yesil, piv)
	Gorsel.kutu(Vector3(.075, h, d), Vector3(-g + .0375, h / 2, 0), yesil, piv)
	Gorsel.kutu(Vector3(g, .09, d), Vector3(-g / 2, h - .045, 0), yesil, piv)
	Gorsel.kutu(Vector3(g, .26, d), Vector3(-g / 2, .13, 0), yesil, piv)
	Gorsel.kutu(Vector3(g, .07, d), Vector3(-g / 2, 1.02, 0), yesil, piv)
	Gorsel.yuzey(Vector2(g - .15, h - .09 - 1.055), Vector3(-g / 2, (1.055 + h - .09) / 2, 0), cam, piv)
	Gorsel.yuzey(Vector2(g - .15, .985 - .26), Vector3(-g / 2, (.26 + .985) / 2, 0), cam, piv)
	# alt tablada ince çizgi süs, iki yanda kol ve kilit
	Gorsel.kutu(Vector3(g - .2, .012, d + .01), Vector3(-g / 2, .2, 0), Gorsel.duz(Color(.15, .29, .24), .5), piv)
	for sz: float in [-1.0, 1.0]:
		Gorsel.kutu(Vector3(.03, .03, .05), Vector3(-g + .14, 1.0, sz * .045), krom, piv)
		Gorsel.kutu(Vector3(.16, .025, .025), Vector3(-g + .2, 1.0, sz * .075), krom, piv)
	Gorsel.kutu(Vector3(.035, .06, .055), Vector3(-g + .14, .9, 0), krom, piv)
	# menteşeler
	for y: float in [.3, 1.2, 2.1]:
		Gorsel.kutu(Vector3(.025, .1, .06), Vector3(-.01, y, 0), krom, piv)
	# camda asılı AÇIK / KAPALI levhası (içeriden okunur)
	var lv := Node3D.new()
	lv.position = Vector3(-g / 2, 1.62, .035)
	piv.add_child(lv)
	Gorsel.kutu(Vector3(.36, .15, .008), Vector3.ZERO, Gorsel.duz(Color(.96, .94, .88), .6), lv)
	kapi_yazi = Label3D.new()
	kapi_yazi.font = Arayuz.font(900)
	kapi_yazi.font_size = 54
	kapi_yazi.pixel_size = .0018
	kapi_yazi.outline_size = 0
	kapi_yazi.position = Vector3(0, 0, .006)
	kapi_yazi.double_sided = false
	lv.add_child(kapi_yazi)
	# levhanın dış yüzü de aynı yazıyı gösterir (kapı açılınca dışarıdan da okunur)
	var arka := kapi_yazi.duplicate() as Label3D
	arka.position = Vector3(0, 0, -.006)
	arka.rotation.y = PI
	lv.add_child(arka)
	kapi_yazi.set_meta("arka", arka)
	for sx: float in [-.11, .11]:
		var ip := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = .002
		cm.bottom_radius = .002
		cm.height = .17
		cm.radial_segments = 6
		ip.mesh = cm
		ip.material_override = Gorsel.duz(Color(.3, .25, .2), .8)
		ip.position = Vector3(sx * .5, .13, 0)
		ip.rotation_degrees.z = -sx * 220
		lv.add_child(ip)
	kapi_n = piv
	# kepenk: pencerenin ve kapının önünde iki parça, üstte sarma kutusu
	if kepenk_mat == null:
		kepenk_mat = StandardMaterial3D.new()
		kepenk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		kepenk_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		kepenk_mat.albedo_texture = _kepenk_doku()
		kepenk_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ust := 2.64
	for k: Array in [[-3.62, 1.30], [1.76, 3.14]]:
		var x0: float = k[0]
		var x1: float = k[1]
		var kp := Node3D.new()
		kp.position = Vector3((x0 + x1) / 2, ust, z - .19)
		kabuk.add_child(kp)
		var m := kepenk_mat.duplicate() as StandardMaterial3D
		m.uv1_scale = Vector3(maxf(1, (x1 - x0) / 1.5), ust / .085, 1)
		var q := Gorsel.yuzey(Vector2(x1 - x0, ust), Vector3(0, -ust / 2, 0), m, kp)
		q.name = "kepenk_yuz"
		# alt lama ve kollar
		var lama := Gorsel.kutu(Vector3(x1 - x0 + .02, .07, .05), Vector3(0, -ust + .035, 0), Gorsel.isiksiz("", Color(.30, .31, .33)), kp)
		lama.name = "lama"
		for hx: float in [-.25, .25]:
			Gorsel.kutu(Vector3(.12, .03, .05), Vector3(hx * (x1 - x0) * .6, -ust + .1, .03), Gorsel.isiksiz("", Color(.22, .22, .24)), kp)
		kepenk_n.append(kp)
		Gorsel.kutu(Vector3(x1 - x0 + .08, .26, .26), Vector3((x0 + x1) / 2, ust + .12, z - .28), Gorsel.isiksiz("", Color(.48, .50, .52)), kabuk)
		# yan raylar
		for rx: float in [x0 - .03, x1 + .03]:
			Gorsel.kutu(Vector3(.05, ust, .06), Vector3(rx, ust / 2, z - .19), Gorsel.isiksiz("", Color(.40, .42, .44)), kabuk)
	_kapi_goster()


## Oluklu sac: yatay lameller, her lamelin üstü parlak, altı gölgeli
static func _kepenk_doku() -> ImageTexture:
	var im := Image.create(4, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		var v := y / 32.0
		var b := .52 + .30 * sin(v * PI) - (.28 if y < 2 else 0.0) + (.1 if y == 3 else 0.0)
		for x in 4:
			im.set_pixel(x, y, Color(b * .97, b, b * 1.03))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _kapi_goster() -> void:
	if kapi_n == null:
		return
	kapi_n.rotation.y = PI / 2 if kapi_acik else 0.0
	for kp in kepenk_n:
		kp.scale.y = .03 if kepenk_acik else 1.0
		kp.visible = not kepenk_acik
	_kapi_goster_yazi()


## Kepenk kalkar, sonra kapı açılır (sabah). Bekleme süresini döndürür.
func dukkani_ac(anim: bool = true) -> float:
	if kapi_n == null or (kapi_acik and kepenk_acik):
		kapi_acik = true
		kepenk_acik = true
		_kapi_goster()
		return 0.0
	if not anim:
		kapi_acik = true
		kepenk_acik = true
		_kapi_goster()
		return 0.0
	if _kep_tw:
		_kep_tw.kill()
	kepenk_acik = true
	_kep_tw = create_tween().set_parallel()
	for kp in kepenk_n:
		kp.visible = true
		_kep_tw.tween_property(kp, "scale:y", .03, .95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_kep_tw.chain().tween_callback(func() -> void:
		for kp in kepenk_n:
			kp.visible = false)
	if _kapi_tw:
		_kapi_tw.kill()
	_kapi_tw = create_tween()
	_kapi_tw.tween_interval(.85)
	_kapi_tw.tween_callback(func() -> void:
		kapi_acik = true
		Ses.cal("kapi", 1.05)
		_kapi_goster_yazi())
	_kapi_tw.tween_property(kapi_n, "rotation:y", PI / 2, .6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return 1.45


## Kapı kapanır, sonra kepenk iner (akşam)
func dukkani_kapa(anim: bool = true) -> float:
	if kapi_n == null:
		kapi_acik = false
		kepenk_acik = false
		return 0.0
	if not anim or (not kapi_acik and not kepenk_acik):
		if _kapi_tw:
			_kapi_tw.kill()
		if _kep_tw:
			_kep_tw.kill()
		kapi_acik = false
		kepenk_acik = false
		_kapi_goster()
		return 0.0
	if _kapi_tw:
		_kapi_tw.kill()
	kapi_acik = false
	_kapi_goster_yazi()
	_kapi_tw = create_tween()
	_kapi_tw.tween_property(kapi_n, "rotation:y", 0.0, .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_kapi_tw.tween_callback(func() -> void: Ses.cal("kapi", .9))
	if _kep_tw:
		_kep_tw.kill()
	kepenk_acik = false
	_kep_tw = create_tween().set_parallel()
	_kep_tw.tween_interval(.6)
	_kep_tw.chain().tween_callback(func() -> void:
		Ses.cal("kepenk", .92)
		for kp in kepenk_n:
			kp.visible = true)
	for kp in kepenk_n:
		_kep_tw.tween_property(kp, "scale:y", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return 1.7


func _kapi_goster_yazi() -> void:
	if kapi_yazi:
		for l: Label3D in [kapi_yazi, kapi_yazi.get_meta("arka") as Label3D]:
			l.text = Dil.t("AÇIK") if kapi_acik else Dil.t("KAPALI")
			var _w := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
			l.font_size = mini(54, int(54 * l.font.get_string_size("KAPALI", HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x / maxf(1.0, _w)))
			l.modulate = Color(.15, .55, .25) if kapi_acik else Color(.75, .12, .1)


## Orta raf adalarının sırtına delikli pano: rafların arkası kapkara görünmesin
var _ada_n := {}


func _ada_arkasi() -> void:
	for ada: Array in [["m_raf5", -4.335], ["m_raf9", .965]]:
		if _ada_n.has(ada[0]) or not Durum.birim_acik(ada[0]):
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(.80, .78, .74)
		m.roughness = .85
		var n := Node3D.new()
		add_child(n)
		Gorsel.kutu(Vector3(.05, 1.80, 3.12), Vector3(float(ada[1]), .95, -7.2), m, n)
		_ada_n[ada[0]] = n


## Raf ve dolapları kurar; alınmamışların yerini işaretler
func birimleri_kur() -> void:
	for b: Dictionary in Veri.birimler():
		var ad: String = b["ad"]
		var acik := Durum.birim_acik(ad)
		if b["yer"] in ["manav", "dondurucu"]:
			continue
		if acik and not birim_n.has(ad):
			var n := Node3D.new()
			add_child(n)
			_sabit_model(b.get("model", ad), "isik_mobilya", n, false)
			var sol: bool = b["yer"] == "raf"
			var g := Gorsel.golge(1.0)
			g.scale = Vector3(.62, 1, 1.0 if b["yer"] != "dolap" else 1.35)
			g.position = Vector3(-3.6 if sol else 3.45, .008, KANON[b["yer"]].z if b.has("x") else b["zc"])
			if b.has("x"):
				n.transform = birim_t(b)
				if b["yer"] == "raf" and absf(float(b["x"])) < 9.0:
					# orta adadaki rafın sırtı güneşi görmüyor, kapkara kalıyordu: açık renk pano
					var pm := StandardMaterial3D.new()
					pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					pm.albedo_color = Color(.70, .66, .60)
					Gorsel.yuzey(Vector2(1.42, 1.70), Vector3(KANON["raf"].x - .33, .95, KANON["raf"].z), pm, n, Vector3(0, 90, 0))
			n.add_child(g)
			if not b.has("x"):
				n.position = sag_v(b["yer"])
			birim_n[ad] = n
			if bos_yer.has(ad):
				bos_yer[ad].queue_free()
				bos_yer.erase(ad)
		elif not acik and not bos_yer.has(ad) and not market():
			var sol: bool = b["yer"] == "raf"
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1, .95, .8, .16)
			var en := 1.4 if b["yer"] == "raf" else 2.0
			var q := Gorsel.yuzey(Vector2(en, 1.75), Vector3(-3.9 if sol else 3.9 + sag(), .95, b["zc"]), m, self, Vector3(0, 90 if sol else -90, 0))
			var a := StandardMaterial3D.new()
			a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			a.albedo_texture = load(Dil.doku("ik_arti"))
			a.albedo_color = Color(1, .93, .72, .75)
			Gorsel.yuzey(Vector2(.42, .42), Vector3(0, .1, .01), a, q)
			bos_yer[ad] = q
			q.visible = false
	_bos_goster()
	if market():
		_ada_arkasi()
	for i in tabela.size():
		tabela[i].visible = Durum.birim_acik(Veri.birimler()[i]["ad"])
	for i in etiket_q.size():
		etiket_q[i].visible = Durum.birim_acik(Veri.birim(i)["ad"]) and Durum.yuvalar[i]["urun"] != ""


func _bos_goster() -> void:
	for b: Dictionary in Veri.birimler():
		if bos_yer.has(b["ad"]):
			bos_yer[b["ad"]].visible = gorunum == b["gor"]


func bos_birim(p: Vector2) -> String:
	for ad: String in bos_yer:
		var q: Node3D = bos_yer[ad]
		if q.visible and cam.unproject_position(q.global_position).distance_to(p) < 190:
			return ad
	return ""


func yenile() -> void:
	oda_kur()
	birimleri_kur()
	yerleri_yenile()
	for i in Veri.goz():
		yuva_kur(i)
	etiket_yaz()


func _sokak() -> void:
	sokak_n = Node3D.new()
	add_child(sokak_n)
	sokak_mat = Gorsel.isiksiz("sokak")
	Gorsel.yuzey(Vector2(26, 9.75), Vector3(0, 4.85, -14.5), sokak_mat, sokak_n)
	var asf := Gorsel.isiksiz("asfalt")
	asf.uv1_scale = Vector3(8, 2, 1)
	var kal := Gorsel.isiksiz("siva", Color(.72, .70, .68))
	kal.uv1_scale = Vector3(12, 1, 1)
	yer_mat = [asf, kal]
	Gorsel.yuzey(Vector2(26, 5.2), Vector3(0, -.05, -10.25), asf, sokak_n, Vector3(-90, 0, 0))
	for z: float in [-7.0, -13.5]:
		Gorsel.yuzey(Vector2(26, 2.0), Vector3(0, -.02, z), kal, sokak_n, Vector3(-90, 0, 0))
	for i in 2:
		var a := Node3D.new()
		var r := StandardMaterial3D.new()
		r.albedo_color = [Color(.75, .16, .12), Color(.93, .78, .22)][i]
		r.roughness = .3
		oto_mat.append([r, r.albedo_color])
		Gorsel.kutu(Vector3(3.4, .62, 1.5), Vector3(0, .55, 0), r, a)
		Gorsel.kutu(Vector3(1.9, .55, 1.35), Vector3(-.15, 1.1, 0), Gorsel.duz(Color(.22, .30, .36), .1), a)
		Gorsel.kutu(Vector3(1.95, .07, 1.38), Vector3(-.15, 1.4, 0), r, a)
		for x: float in [-1.05, 1.05]:
			var t := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = .32
			c.bottom_radius = .32
			c.height = 1.55
			c.radial_segments = 32
			t.mesh = c
			t.material_override = Gorsel.duz(Color(.07, .07, .08), .9)
			t.rotation_degrees.x = 90
			t.position = Vector3(x, .3, 0)
			a.add_child(t)
		a.position = Vector3(-30 - i * 20, -.1, -9.2 - i * 2.0)
		a.set_meta("yon", 1.0 - i * 2.0)
		sokak_n.add_child(a)
		arabalar.append(a)


func _process(delta: float) -> void:
	if neon_l and is_instance_valid(neon_l):
		# arada bir göz kırpan neon
		var t := Time.get_ticks_msec() / 1000.0
		neon_l.modulate.a = .35 if fmod(t, 7.3) < .12 or (fmod(t, 7.3) > .3 and fmod(t, 7.3) < .38) else 1.0
	for a in arabalar:
		a.position.x += float(a.get_meta("yon")) * 4.2 * delta
		if absf(a.position.x) > 26.0:
			a.position.x = -signf(float(a.get_meta("yon"))) * randf_range(14, 25)


## Saate göre ışık: sabah serin, öğlen parlak, akşam sıcak ve dışarısı karanlık
func kesinti(var_: bool) -> void:
	_kes = .42 if var_ else 1.0
	saat(_saat)


## Karşı köşedeki zincir market: inşaat, açık ya da kapalı
func zincir_kur() -> void:
	if sokak_n == null:
		return
	if zincir_q == null:
		zincir_q = Gorsel.yuzey(Vector2(6.4, 4.8), Vector3(-1.3, 2.3, -12.9), Gorsel.isiksiz("zincir_acik"), sokak_n)
	var m: StandardMaterial3D = zincir_q.material_override
	var dr := Durum.zincir()
	# açıkken gerçek bir market cephesi (tabela, vitrin, içerisi), inşaat ve kapalıyken resim
	var uc := dr == "acik" and not market()
	if uc and zincir_n == null:
		_zincir_cephe()
	if zincir_n:
		zincir_n.visible = uc
	# markete taşınınca karşıdaki bina boş kalır (zincirin eski yeri artık bizim)
	zincir_q.visible = not market() and not uc
	m.albedo_texture = load(Dil.doku("zincir_" + dr))
	if sokak_mat:
		m.albedo_color = sokak_mat.albedo_color
		_zincir_renk(sokak_mat.albedo_color)


var zincir_n: Node3D
var _zincir_dis := []        # [malzeme, gündüz rengi]: sokak ışığıyla kararır


func _zm(c: Color, dis: bool = true) -> StandardMaterial3D:
	var m := Gorsel.isiksiz("", c)
	if dis:
		_zincir_dis.append([m, c])
	return m


func _zincir_renk(dis: Color) -> void:
	for o: Array in _zincir_dis:
		(o[0] as StandardMaterial3D).albedo_color = (o[1] as Color) * dis


func _zyazi(t: String, boy: int, renk: Color, p: Vector3, ust: Node3D, cizgi: Color = Color(0, 0, 0, 0), cz: int = 0) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = Arayuz.font(900)
	l.font_size = boy
	if Dil.kod != "tr":
		var a := Dil.asil(t)
		if a != t:
			var w0 := l.font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			var w1 := l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			if w1 > w0 * 1.1:
				l.font_size = maxi(8, int(boy * w0 * 1.1 / w1))
	l.pixel_size = .004
	l.modulate = renk
	l.outline_modulate = cizgi
	l.outline_size = cz * l.font_size / boy
	l.shaded = false
	l.double_sided = false
	l.position = p
	ust.add_child(l)
	return l


## Ucuz Zincir: karşı kaldırımda cam vitrinli, ışıklı tabelalı market.
## Cephe z=-12.95'te, içerisi arka plana (z=-14.5) kadar; hepsi ışıksız malzeme,
## dış yüzler gün ışığıyla kararır, tabela ve içerisi akşam da yanar.
func _zincir_cephe() -> void:
	zincir_n = Node3D.new()
	zincir_n.name = "zincir"
	sokak_n.add_child(zincir_n)
	var n := zincir_n
	var x0 := -4.5
	var x1 := 1.9
	var cx := (x0 + x1) / 2
	var w := x1 - x0
	var zf := -12.95
	var cam_ust := 1.95
	var duvar := _zm(Color(.93, .93, .95))
	var gri := _zm(Color(.58, .60, .64))
	var koyu := _zm(Color(.30, .32, .36))
	# bina gövdesi: yan duvarlar, tabelanın üstü, çatı silmesi, cam altı süpürgelik
	Gorsel.kutu(Vector3(w + .3, 2.0, 1.55), Vector3(cx, 3.65, zf - .75), duvar, n)
	Gorsel.kutu(Vector3(w + .42, .16, 1.65), Vector3(cx, 4.70, zf - .75), gri, n)
	for sx: float in [x0 - .075, x1 + .075]:
		Gorsel.kutu(Vector3(.3, 2.66, 1.55), Vector3(sx, 1.33, zf - .75), duvar, n)
	Gorsel.kutu(Vector3(w, .12, .1), Vector3(cx, .06, zf), koyu, n)
	# içerisi: zemin, tavan, arka duvar rafları, iki ada raf, kasa
	var ic := Node3D.new()
	n.add_child(ic)
	var raf_m := Gorsel.isiksiz("")
	raf_m.albedo_texture = _zincir_raf_doku()
	raf_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var zb := -14.42
	Gorsel.yuzey(Vector2(w, 1.5), Vector3(cx, .005, zf - .74), Gorsel.isiksiz("", Color(.86, .87, .88)), ic, Vector3(-90, 0, 0))
	Gorsel.yuzey(Vector2(w, 1.5), Vector3(cx, cam_ust + .05, zf - .74), Gorsel.isiksiz("", Color(.95, .95, .96)), ic, Vector3(90, 0, 0))
	Gorsel.yuzey(Vector2(w, cam_ust + .05), Vector3(cx, (cam_ust + .05) / 2, zb), Gorsel.isiksiz("", Color(.97, .97, .98)), ic)
	var rm := raf_m.duplicate() as StandardMaterial3D
	rm.uv1_scale = Vector3(w / 2.2, 1, 1)
	Gorsel.yuzey(Vector2(w - .1, 1.5), Vector3(cx, .82, zb + .02), rm, ic)
	for ax: float in [-3.0, -1.0]:
		var ada := Node3D.new()
		ada.position = Vector3(ax, 0, -13.9)
		ic.add_child(ada)
		Gorsel.kutu(Vector3(.62, 1.3, .9), Vector3(0, .65, 0), _zm(Color(.9, .9, .92), false), ada)
		var am := raf_m.duplicate() as StandardMaterial3D
		am.uv1_scale = Vector3(.35, 1, 1)
		# camdan görünen uç: kırmızı kampanya kartonu
		Gorsel.yuzey(Vector2(.6, 1.2), Vector3(0, .63, .452), am, ada)
		Gorsel.kutu(Vector3(.62, .3, .02), Vector3(0, 1.45, .44), _zm(Color(.85, .12, .1), false), ada)
		_zyazi(Dil.t("İNDİRİM"), 40, Color(1, .95, .6), Vector3(0, 1.45, .452), ada)
	# kasa bankosu ve tepesindeki kasa lambası
	Gorsel.kutu(Vector3(1.1, .9, .55), Vector3(.9, .45, -13.45), _zm(Color(.20, .22, .26), false), ic)
	Gorsel.kutu(Vector3(1.1, .04, .6), Vector3(.9, .92, -13.45), _zm(Color(.75, .76, .78), false), ic)
	Gorsel.kutu(Vector3(.3, .22, .03), Vector3(.75, 1.12, -13.35), _zm(Color(.1, .12, .14), false), ic)
	Gorsel.kutu(Vector3(.03, .5, .03), Vector3(1.35, 1.15, -13.3), koyu, ic)
	Gorsel.kutu(Vector3(.16, .1, .06), Vector3(1.35, 1.42, -13.3), _zm(Color(1.0, .85, .2), false), ic)
	# tavandaki ışık bantları
	for lz: float in [-13.3, -14.0]:
		Gorsel.kutu(Vector3(w - .6, .03, .1), Vector3(cx, cam_ust + .02, lz), _zm(Color(1.25, 1.25, 1.2), false), ic)
	# cam vitrin: kayıtlar, cam, otomatik kapı
	var cam := StandardMaterial3D.new()
	cam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam.albedo_color = Color(.72, .85, .95, .16)
	Gorsel.yuzey(Vector2(w, cam_ust - .12), Vector3(cx, (cam_ust + .12) / 2, zf + .01), cam, n)
	var bol := [x0, x0 + w * .25, x0 + w * .5, x0 + w * .75, x1]
	for bx: float in bol:
		Gorsel.kutu(Vector3(.07, cam_ust - .1, .08), Vector3(bx, (cam_ust + .1) / 2, zf), gri, n)
	Gorsel.kutu(Vector3(w, .07, .09), Vector3(cx, cam_ust, zf), gri, n)
	# kapı üçüncü bölmede: iki kanat, ortada ince aralık, üstünde GİRİŞ
	var dx: float = (float(bol[2]) + float(bol[3])) / 2
	for k: float in [-1.0, 1.0]:
		Gorsel.kutu(Vector3(.025, cam_ust - .15, .04), Vector3(dx + k * .02, (cam_ust + .12) / 2, zf + .03), koyu, n)
		Gorsel.kutu(Vector3(.022, .3, .02), Vector3(dx + k * .09, 1.0, zf + .05), _zm(Color(.85, .86, .88)), n)
	Gorsel.kutu(Vector3(.62, .16, .04), Vector3(dx, cam_ust - .2, zf + .04), _zm(Color(.12, .55, .28), false), n)
	_zyazi(Dil.t("GİRİŞ"), 30, Color(1, 1, 1), Vector3(dx, cam_ust - .2, zf + .065), n)
	# vitrin afişleri
	var a1 := Node3D.new()
	a1.position = Vector3(x0 + w * .125, 1.15, zf + .03)
	a1.rotation.z = .1
	n.add_child(a1)
	Gorsel.kutu(Vector3(.95, .85, .01), Vector3.ZERO, _zm(Color(.80, .10, .09)), a1)
	_zyazi("%20", 62, Color(1, 1, 1), Vector3(0, .14, .01), a1)
	_zyazi(Dil.t("İNDİRİM"), 44, Color(1, 1, 1), Vector3(0, -.15, .01), a1)
	var a2 := Node3D.new()
	a2.position = Vector3(x0 + w * .875, 1.2, zf + .03)
	n.add_child(a2)
	Gorsel.kutu(Vector3(.95, .7, .01), Vector3.ZERO, _zm(Color(.98, .78, .10)), a2)
	_zyazi(Dil.t("HER ŞEY"), 44, Color(.78, .1, .08), Vector3(0, .12, .01), a2)
	_zyazi(Dil.t("UCUZ!"), 54, Color(.78, .1, .08), Vector3(0, -.14, .01), a2)
	# ışıklı tabela: sarı kutu, kırmızı yazı, alt ve üst kırmızı şerit
	var tb := Node3D.new()
	tb.position = Vector3(cx, 2.36, zf + .08)
	n.add_child(tb)
	Gorsel.kutu(Vector3(w - .2, .62, .16), Vector3.ZERO, _zm(Color(1.12, .86, .12), false), tb)
	for sy: float in [-.34, .34]:
		Gorsel.kutu(Vector3(w - .2, .06, .18), Vector3(0, sy, 0), _zm(Color(.85, .12, .1), false), tb)
	var ty := _zyazi(Dil.t("UCUZ ZİNCİR"), 120, Color(.86, .10, .08), Vector3(.25, 0, .085), tb, Color(.55, .05, .04), 8)
	ty.pixel_size = .0042
	# solda yuvarlak logo: zincir halkası
	var lg := Node3D.new()
	lg.position = Vector3(x0 + .55 - cx, 0, .09)
	tb.add_child(lg)
	var dm := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = .27
	cy.bottom_radius = .27
	cy.height = .02
	cy.radial_segments = 32
	dm.mesh = cy
	dm.rotation_degrees.x = 90
	dm.material_override = _zm(Color(.85, .12, .1), false)
	lg.add_child(dm)
	for k in 2:
		var hl := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = .055
		tm.outer_radius = .085
		tm.rings = 24
		tm.ring_segments = 10
		hl.mesh = tm
		hl.rotation_degrees = Vector3(90, 0, 0)
		hl.position = Vector3(-.06 + k * .12, 0, .015)
		hl.material_override = _zm(Color(1.1, .95, .4), false)
		lg.add_child(hl)
	# camda boydan boya marka şeridi: bakkalın kasasından bakınca tabela
	# görünmez, ama bu şerit ve kaldırımdaki alçak tabela görünür
	Gorsel.kutu(Vector3(w - .1, .26, .01), Vector3(cx, .78, zf + .02), _zm(Color(.98, .80, .10), false), n)
	for i in 3:
		_zyazi(Dil.t("UCUZ ZİNCİR"), 46, Color(.80, .10, .08), Vector3(x0 + w * (.18 + i * .32), .78, zf + .03), n)
	# kaldırımda alçak direkli tabela
	var to := Node3D.new()
	to.position = Vector3(x1 + .55, 0, zf + .45)
	n.add_child(to)
	Gorsel.kutu(Vector3(.9, .1, .3), Vector3(0, .05, 0), gri, to)
	Gorsel.kutu(Vector3(.84, .95, .14), Vector3(0, .62, 0), _zm(Color(1.1, .85, .12), false), to)
	Gorsel.kutu(Vector3(.86, .1, .16), Vector3(0, 1.12, 0), _zm(Color(.85, .12, .1), false), to)
	_zyazi(Dil.t("UCUZ"), 64, Color(.85, .1, .08), Vector3(0, .78, .075), to)
	_zyazi(Dil.t("ZİNCİR"), 50, Color(.85, .1, .08), Vector3(0, .5, .075), to)
	_zyazi(Dil.t("8-22 AÇIK"), 26, Color(.25, .2, .15), Vector3(0, .25, .075), to)
	_zincir_renk(sokak_mat.albedo_color if sokak_mat else Color.WHITE)


## İçerideki raflar: dört kat, her katta renkli paketler (bir kere çizilir)
static var _raf_doku: ImageTexture


static func _zincir_raf_doku() -> ImageTexture:
	if _raf_doku:
		return _raf_doku
	var w := 256
	var h := 128
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	im.fill(Color(.93, .93, .95))
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var renk := [Color(.85, .15, .12), Color(.12, .35, .75), Color(.95, .75, .1), Color(.15, .6, .3), Color(.95, .5, .1), Color(.6, .2, .6), Color(.9, .9, .9), Color(.35, .2, .12)]
	for kat in 4:
		var ty := kat * 32
		var x := 2
		while x < w - 4:
			var bw := r.randi_range(6, 14)
			var bh := r.randi_range(14, 25)
			var c: Color = renk[r.randi() % renk.size()]
			var y0 := ty + 28 - bh
			for yy in range(y0, ty + 28):
				for xx in range(x, mini(x + bw, w)):
					var c2 := c
					if yy < y0 + 3:
						c2 = c.lightened(.35)
					elif xx == x:
						c2 = c.darkened(.3)
					elif yy > y0 + bh / 2 and yy < y0 + bh / 2 + 3:
						c2 = Color(.95, .95, .92)
					im.set_pixel(xx, yy, c2)
			x += bw + 1
		# raf kenarı ve sarı fiyat şeridi
		for xx in w:
			for yy in range(ty + 28, ty + 32):
				im.set_pixel(xx, yy, Color(.98, .85, .2) if yy == ty + 29 or yy == ty + 30 else Color(.55, .56, .6))
	im.generate_mipmaps()
	_raf_doku = ImageTexture.create_from_image(im)
	return _raf_doku


## Depo kapısı, dedenin taburesi, rozet çerçeveleri ve dedenin eşyaları
func esya_kur() -> void:
	if sabit_n:
		sabit_n.queue_free()
	sabit_n = Node3D.new()
	add_child(sabit_n)
	var ah := Gorsel.resim("ahsap", .6)
	var koyu := Gorsel.resim("ahsap", .6).duplicate() as StandardMaterial3D
	koyu.albedo_color = Color(.45, .33, .25)
	if not market():
		# depo kapısı (sağ duvar, tezgâhın arkası)
		Gorsel.kutu(Vector3(.06, 2.2, 1.12), Vector3(3.96 + sag(), 1.1, 1.3), koyu, sabit_n)
		Gorsel.kutu(Vector3(.05, 2.06, .96), Vector3(3.94 + sag(), 1.05, 1.3), ah, sabit_n)
		Gorsel.kutu(Vector3(.03, .5, .5), Vector3(3.915 + sag(), 1.55, 1.3), Gorsel.duz(Color(.55, .7, .78), .1), sabit_n)
		Gorsel.kutu(Vector3(.05, .05, .14), Vector3(3.9 + sag(), 1.0, .95), Gorsel.duz(Color(.8, .7, .3), .3, .6), sabit_n)
		var lv := Gorsel.yuzey(Vector2(.42, .14), Vector3(3.905 + sag(), 2.0, 1.3), Gorsel.duz(Color("8c1812"), .5), sabit_n, Vector3(0, -90, 0))
		var l := Label3D.new()
		l.text = Dil.t("DEPO")
		l.font = Arayuz.font(900)
		l.font_size = 64
		l.pixel_size = .0016
		l.modulate = Color("ffe9b0")
		l.position = Vector3(0, 0, .004)
		l.shaded = false
		lv.add_child(l)
	for i in 2:
		var k := Gorsel.esya("koli")
		k.position = Vector3(3.55 + sag(), i * .23, 2.05)
		k.rotation.y = i * .3
		sabit_n.add_child(k)
	# tabure (dede oturur)
	# Pamuk: kapının yanında kıvrılmış beyaz kedi (akşam seçimiyle gelir)
	if Durum.olay.get("kedi", false):
		var k := Node3D.new()
		k.position = Vector3(1.75, 0, Durum.on_z() + .55) if not market() else Vector3(7.0, 0, 1.2)
		k.rotation_degrees.y = 35
		var km := Gorsel.duz(Color(.95, .94, .9), .8)
		for x: Array in [[Vector3(0, .09, 0), Vector3(.30, .17, .19)], [Vector3(.15, .15, .04), Vector3(.13, .12, .12)]]:
			var sp := SphereMesh.new()
			sp.radius = .5
			sp.height = 1.0
			sp.radial_segments = 32
			sp.rings = 16
			var mi := MeshInstance3D.new()
			mi.mesh = sp
			mi.material_override = km
			mi.position = x[0]
			mi.scale = x[1]
			k.add_child(mi)
		for e: int in [-1, 1]:
			var ku := Gorsel.kutu(Vector3(.035, .035, .03), Vector3(.17, .215, .04 + e * .035), Gorsel.duz(Color(.95, .8, .78), .8), k)
			ku.rotation_degrees.x = e * 15
		var ku2 := Gorsel.kutu(Vector3(.2, .03, .03), Vector3(-.12, .03, .11), km, k)
		ku2.rotation_degrees.y = 30
		var g := Gorsel.golge(.25)
		g.position.y = .008
		k.add_child(g)
		sabit_n.add_child(k)
	var tb := Personel.TABURE
	Gorsel.kutu(Vector3(.36, .04, .36), Vector3(tb.x, .45, tb.z), ah, sabit_n)
	for q: Vector2 in [Vector2(-.14, -.14), Vector2(.14, -.14), Vector2(-.14, .14), Vector2(.14, .14)]:
		Gorsel.kutu(Vector3(.04, .45, .04), Vector3(tb.x + q.x, .225, tb.z + q.y), koyu, sabit_n)
	park_kur()
	rozet_kur()
	# ek kasa: tezgâhın sol ucunda küçük tezgâh
	if Durum.var_mi("ekkasa"):
		_serit_kur(-3.0, Dil.t("KASA 2"))
	if market():
		for i in KASA_SERIT.size():
			if Durum.var_mi(KASA_SERIT[i][0]):
				_serit_kur(float(KASA_SERIT[i][1]), Dil.t("KASA %d") % (i + 3))
		if Durum.var_mi("kasa_onu"):
			_kasa_onu()
	if Durum.var_mi("klima"):
		var k := Node3D.new()
		k.position = Vector3(-9.61, 2.7, -2.0) if market() else Vector3(-3.86, 2.55, -1.15)
		k.rotation_degrees.y = 90
		Gorsel.kutu(Vector3(1.0, .30, .22), Vector3.ZERO, Gorsel.duz(Color(.95, .96, .97), .3), k)
		Gorsel.kutu(Vector3(.9, .03, .02), Vector3(0, -.1, .115), Gorsel.duz(Color(.6, .62, .65), .4), k)
		Gorsel.kutu(Vector3(.03, .03, .01), Vector3(.4, .07, .112), Gorsel.isiksiz("", Color(.3, .9, 1.2)), k)
		sabit_n.add_child(k)
	if Durum.var_mi("jenerator"):
		var j := Node3D.new()
		# dışarıda, vitrinin sağında (gürültü içeri girmesin)
		j.position = Vector3(3.3, 0, Durum.on_z() - .6) if not market() else Vector3(-8.5, 0, 3.2)
		j.rotation_degrees.y = 90
		Gorsel.kutu(Vector3(.55, .5, .8), Vector3(0, .25, 0), Gorsel.duz(Color(.95, .72, .12), .4), j)
		Gorsel.kutu(Vector3(.5, .1, .5), Vector3(0, .55, 0), Gorsel.duz(Color(.2, .2, .22), .5), j)
		Gorsel.kutu(Vector3(.04, .22, .04), Vector3(.15, .7, -.25), Gorsel.duz(Color(.3, .3, .32), .3, .6), j)
		sabit_n.add_child(j)
	if Durum.var_mi("neon") and not market():
		var n := Node3D.new()
		n.position = Vector3(2.75, 2.88, Durum.on_z() + .04)
		Gorsel.kutu(Vector3(1.35, .40, .04), Vector3.ZERO, Gorsel.duz(Color(.08, .07, .1), .5), n)
		neon_l = Label3D.new()
		neon_l.text = Dil.t("BAKKAL")
		neon_l.font = Arayuz.font(900)
		neon_l.font_size = 96
		neon_l.pixel_size = .0024
		neon_l.modulate = Color(1.6, .45, 1.2)
		neon_l.outline_modulate = Color(.9, .2, .8, .55)
		neon_l.outline_size = 22
		neon_l.shaded = false
		neon_l.position = Vector3(0, 0, .03)
		n.add_child(neon_l)
		sabit_n.add_child(n)
	# dedenin eşyaları
	if Durum.esya.has("tabela"):
		Gorsel.yuzey(Vector2(2.1, .47), Vector3(-2.35, 2.9, Durum.on_z() + .02), Gorsel.resim("eski_tabela", .6), sabit_n)
	if Durum.esya.has("radyo"):
		var rd := Node3D.new()
		rd.position = Vector3(1.95, .93, -.40)
		rd.rotation_degrees.y = -20
		Gorsel.kutu(Vector3(.30, .18, .13), Vector3(0, .09, 0), Gorsel.resim("ahsap", .5), rd)
		Gorsel.kutu(Vector3(.15, .12, .01), Vector3(-.05, .095, .066), Gorsel.duz(Color(.82, .74, .55), .8), rd)
		Gorsel.kutu(Vector3(.08, .035, .01), Vector3(.085, .125, .066), Gorsel.duz(Color(.95, .85, .55), .3), rd)
		for k in 2:
			Gorsel.kutu(Vector3(.03, .03, .02), Vector3(.065 + k * .045, .055, .07), Gorsel.duz(Color(.15, .1, .08), .4), rd)
		Gorsel.kutu(Vector3(.006, .22, .006), Vector3(.12, .28, -.03), Gorsel.duz(Color(.7, .7, .72), .3, .8), rd)
		sabit_n.add_child(rd)
	# köstekli saat (final ödülü)
	if Durum.esya.has("saat"):
		var s := Node3D.new()
		s.position = Vector3(-1.86, .93, .44)
		var g := Gorsel.duz(Color(.86, .68, .25), .25, .85)
		var c := CylinderMesh.new()
		c.top_radius = .055
		c.bottom_radius = .055
		c.height = .018
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = g
		mi.position.y = .06
		mi.rotation_degrees.x = 70
		s.add_child(mi)
		var yz := Gorsel.yuzey(Vector2(.09, .09), Vector3(0, .063, .008), Gorsel.isiksiz("", Color("fbf3e2")), s, Vector3(-20, 0, 0))
		yz.position = Vector3(0, .066, .012)
		var ak := Gorsel.kutu(Vector3(.004, .035, .002), Vector3(0, .075, .018), Gorsel.duz(Color.BLACK), s)
		ak.rotation_degrees = Vector3(-20, 0, 30)
		Gorsel.kutu(Vector3(.09, .008, .07), Vector3(0, .004, 0), Gorsel.duz(Color(.3, .12, .08), .4), s)
		for i in 9:
			Gorsel.kutu(Vector3(.012, .006, .012), Vector3(.06 + i * .016, .004, .03 + sin(i * .9) * .02), g, s)
		sabit_n.add_child(s)


## Kazanılan rozetler ön duvarda, camın üstünde altın çerçeveler
func rozet_kur() -> void:
	if sabit_n == null:
		return
	for c in sabit_n.get_children():
		if c.has_meta("rozet"):
			c.queue_free()
	var t: Texture2D = load(Dil.doku("ik_rozet"))
	var z := Durum.on_z() + .02
	var i := 0
	for r: Array in Veri.ROZET:
		if not Durum.rozet.has(r[0]):
			continue
		var x := -.95 + (i % 12) * .25
		var y := 2.76 + (i / 12) * .25
		var c := Gorsel.kutu(Vector3(.21, .21, .02), Vector3(x, y, z), Gorsel.duz(Color(.72, .55, .2), .3, .7), sabit_n)
		c.set_meta("rozet", true)
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.albedo_color = Color(1, .85, .35)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		Gorsel.kutu(Vector3(.18, .18, .005), Vector3(0, 0, .011), Gorsel.duz(Color("8c1812"), .6), c)
		Gorsel.yuzey(Vector2(.15, .15), Vector3(0, 0, .015), m, c)
		i += 1


# OpenGL (Compatibility) görüntü motoru aynı ışıkta daha koyu çiziyor: telafi
var _gl := 1.0
var _saat_anahtar := []


func saat(h: float) -> void:
	_saat = h
	# her karede değil, oyun dakikası ya da ışık değişince güncelle
	var an := [int(h * 60.0), _lamba, _kes, _koz("isik")]
	if an == _saat_anahtar:
		return
	_saat_anahtar = an
	var ak := smoothstep(17.0, 20.5, h)
	var sab := 1.0 - smoothstep(8.0, 9.5, h)
	var dis := Color(1, 1, 1).lerp(Color(1.0, .86, .70), sab * .6).lerp(Color(1.0, .62, .38), clampf(ak * 2.0, 0, 1) * .55).lerp(Color(.16, .19, .34), clampf(ak * 2.0 - .8, 0, 1))
	sokak_mat.albedo_color = dis
	if zincir_q:
		(zincir_q.material_override as StandardMaterial3D).albedo_color = dis
	_zincir_renk(dis)
	for kp in kepenk_n:
		if is_instance_valid(kp):
			for c in kp.get_children():
				if c is MeshInstance3D and c.name == "kepenk_yuz":
					((c as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(.78, .80, .82) * dis
	yer_mat[0].albedo_color = dis * .95
	for o: Array in oto_mat:
		(o[0] as StandardMaterial3D).albedo_color = (o[1] as Color) * dis
	yer_mat[1].albedo_color = Color(.72, .70, .68) * dis
	var g := Vector3(.40, .41, .42).lerp(Vector3(.42, .345, .27), ak)
	RenderingServer.global_shader_parameter_set("gun_isik", g * _lamba * _kes * _koz("isik") * _gl)
	ortam.ambient_light_color = Color(1, .94, .86).lerp(Color(1, .84, .66), ak)
	ortam.ambient_light_energy = lerpf(.56, .46, ak) * lerpf(.6, 1.0, _lamba) * lerpf(.55, 1.0, _kes) * _gl
	gunes.light_energy = lerpf(.52, .36, ak) * _gl
	gunes.light_color = Color(1, .94, .85).lerp(Color(1, .80, .58), ak)


# ---------- raf gözleri
func yuva_yeri(i: int) -> Transform3D:
	var b := Veri.birim(i)
	var k := i - Veri.birim_bas(b["ad"])
	var zc: float = b["zc"]
	if market() and b.has("x"):
		# bakkaldaki ilk birimin gözü, markette taşındığı yere
		var kb := b.duplicate()
		kb.erase("x")
		kb["zc"] = KANON[b["yer"]].z
		return birim_t(b) * _yuva_kanon(kb, k)
	return _yuva_kanon(b, k)


func _yuva_kanon(b: Dictionary, k: int) -> Transform3D:
	var zc: float = b["zc"]
	if b["yer"] == "raf":
		return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-3.50, [1.16, .66, .16][k / 2], zc + (.375 if k % 2 == 0 else -.375)))
	if b["yer"] == "dolap":
		return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3((3.36 if k < 4 else 3.30) + sag(), [1.29, .82, .33][k / 2], zc + (-.525 if k % 2 == 0 else .525)))
	if b["yer"] == "manav":
		if b["ad"] == "manav2":
			# öndeki alçak basamak
			return Transform3D(Basis.IDENTITY, Vector3(-1.45 + k * .70, .43, Durum.on_z() + 1.15))
		return Transform3D(Basis.IDENTITY, Vector3(-1.45 + k * .70, .60, Durum.on_z() + .62))
	if b["yer"] == "dondurucu":
		return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(3.53 + sag(), [1.22, .60][k / 2], DONDUR.z + (-.28 if k % 2 == 0 else .28)))
	return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(3.43 + sag(), [1.02, .46][k], zc))


func yuva_boyut(i: int) -> Vector2:
	return {"raf": Vector2(.74, .46), "dolap": Vector2(1.02, .44), "ekmek": Vector2(1.2, .50), "manav": Vector2(.62, .30), "dondurucu": Vector2(.50, .42)}[Veri.birim(i)["yer"]]


func _yuvalar() -> void:
	for i in Durum.yuvalar.size():
		var m := MultiMeshInstance3D.new()
		m.transform = yuva_yeri(i)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		yuva_mm.append(m)
		yuva_t.append(m.transform)
		yuva_kur(i)


func yuva_kur(i: int) -> void:
	var u: String = Durum.yuvalar[i]["urun"]
	yuva_mm[i].visible = u != ""
	if u == "":
		return
	if Gorsel.kg(u):
		_manav_kur(i, u)
		return
	if Veri.URUN[u]["yer"] == "dondurucu":
		_dondur_kur(i, u)
		return
	var d := Veri.dizilim(u)
	var b: Vector3 = Veri.URUN[u]["b"]
	var en := yuva_boyut(i).x - .03
	var n := Veri.kapasite(u)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Gorsel.mesh("urun/" + u)
	mm.instance_count = n
	var ara := en / d.x
	var r := RandomNumberGenerator.new()
	r.seed = hash(u)
	var k := 0
	for z in d.z:
		for x in d.x:
			for y in d.y:
				if k >= n:
					break
				var t := Transform3D(Basis(Vector3.UP, r.randf_range(-.07, .07)), Vector3((x + .5) * ara - en / 2, y * b.y, -b.z / 2 - .015 - (d.z - 1 - z) * (b.z + .012)))
				mm.set_instance_transform(k, t)
				k += 1
	yuva_mm[i].multimesh = mm
	yuva_mm[i].material_override = Gorsel.urun_mat(u)
	yuva_say(i)


## Sandıkta yığın: önce taban, sonra üstü
func _manav_kur(i: int, u: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Gorsel.manav_mesh(u)
	mm.instance_count = 12
	var r := RandomNumberGenerator.new()
	r.seed = hash(u)
	for k in 12:
		var kat := 0 if k < 6 else (1 if k < 10 else 2)
		var j := k if kat == 0 else (k - 6 if kat == 1 else k - 10)
		var nx: int = [3, 2, 1][kat]
		var p := Vector3((j % nx - (nx - 1) / 2.0) * .16 + r.randf_range(-.02, .02), .03 + kat * .07, (j / nx - .5) * .14 + r.randf_range(-.02, .02))
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(r.randf() * 3, r.randf() * 6, r.randf() * 3)), p))
	yuva_mm[i].multimesh = mm
	yuva_mm[i].material_override = Gorsel.manav_mat(u)
	yuva_say(i)


## Dondurucuda yatay paketler: 2 sıra, 3 kat
func _dondur_kur(i: int, u: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Gorsel.mesh("urun/" + u)
	mm.instance_count = 12
	var b: Vector3 = Veri.URUN[u]["b"]
	var yat := u == "tavuk"
	var r := RandomNumberGenerator.new()
	r.seed = hash(u)
	for k in 12:
		var kat := k / 4
		var j := k % 4
		var bas := Basis(Vector3.UP, r.randf_range(-.15, .15))
		if yat:
			bas = bas * Basis(Vector3.RIGHT, -PI / 2)
		var h := (b.z if yat else b.y) + .004
		mm.set_instance_transform(k, Transform3D(bas, Vector3((j % 2 - .5) * .22, kat * h, (j / 2 - .5) * .25)))
	yuva_mm[i].multimesh = mm
	yuva_mm[i].material_override = Gorsel.urun_mat(u)
	yuva_say(i)


## Odaya bağlı yerler (genişleyince ön duvar ilerler): manav, etiketler, arabalar
func yerleri_yenile() -> void:
	for i in yuva_mm.size():
		yuva_mm[i].transform = yuva_yeri(i)
	for i in etiket_q.size():
		var t := yuva_yeri(i)
		var bb := Veri.birim(i)
		var on := .075 if bb["yer"] == "dolap" and i - Veri.birim_bas(bb["ad"]) < 4 else .05
		if bb["yer"] == "manav":
			etiket_q[i].transform = Transform3D(t.basis, t.origin + t.basis * Vector3(0, -.12, .245))
		elif bb["yer"] == "dondurucu":
			etiket_q[i].transform = Transform3D(t.basis, t.origin + t.basis.z * .33 + Vector3(0, -.035, 0))
		else:
			etiket_q[i].transform = Transform3D(t.basis, t.origin + t.basis.z * on + Vector3(0, -.028, 0))
	var mi := 0
	while mi < Veri.birimler().size() and Veri.birimler()[mi]["ad"] != "manav":
		mi += 1
	if tabela.size() > Veri.birimler().size() - 1:
		tabela[Veri.birimler().size() - 1].visible = false   # manav2 aynı tabelayı kullanır
	if tabela.size() > mi:
		tabela[mi].transform = Transform3D(Basis.IDENTITY, Vector3(-.75, .92, Durum.on_z() + .30))
		if market():
			tabela[mi].transform = birim_t(_birim_bul("manav")) * tabela[mi].transform
	if araba.has("manav"):
		# sol düğmelerin altında kalmasın: görüşün ortasında, biraz küçük
		araba["manav"].position = Vector3(-.52, 0, Durum.on_z() + 1.55)
		if market():
			araba["manav"].transform = _market_araba("manav")
		araba["manav"].scale = Vector3.ONE * .78
	if manav_n:
		manav_n.queue_free()
		manav_n = null
	if dondur_n:
		dondur_n.queue_free()
		dondur_n = null
	if Durum.birim_acik("dondurucu"):
		# dikey camlı dondurucu: iki raf, dört göz
		dondur_n = Node3D.new()
		dondur_n.position = DONDUR + Vector3(sag(), 0, 0)
		if market():
			dondur_n.transform = birim_t(_birim_bul("dondurucu")) * Transform3D(Basis.IDENTITY, DONDUR)
		add_child(dondur_n)
		var bz := Gorsel.duz(Color(.93, .95, .97), .3)
		var ic := Gorsel.duz(Color(.70, .84, .94), .25)
		Gorsel.kutu(Vector3(.66, .16, 1.16), Vector3(0, .08, 0), Gorsel.duz(Color(.25, .27, .3), .5), dondur_n)
		Gorsel.kutu(Vector3(.66, .14, 1.16), Vector3(0, 1.93, 0), bz, dondur_n)
		Gorsel.kutu(Vector3(.05, 1.72, 1.16), Vector3(.31, 1.02, 0), bz, dondur_n)
		for s2: int in [-1, 1]:
			Gorsel.kutu(Vector3(.66, 1.72, .05), Vector3(0, 1.02, s2 * .555), bz, dondur_n)
		Gorsel.kutu(Vector3(.02, 1.66, 1.06), Vector3(.28, 1.02, 0), ic, dondur_n)
		for y: float in [.16, .58, 1.20]:
			Gorsel.kutu(Vector3(.56, .025, 1.06), Vector3(-.03, y + .005, 0), ic, dondur_n)
		# kapı çerçeveleri ve kollar
		for s2: int in [-1, 1]:
			Gorsel.kutu(Vector3(.03, 1.72, .04), Vector3(-.33, 1.02, s2 * .55), bz, dondur_n)
			Gorsel.kutu(Vector3(.035, .30, .025), Vector3(-.355, 1.15, s2 * .06), Gorsel.duz(Color(.6, .62, .66), .3, .7), dondur_n)
		Gorsel.kutu(Vector3(.03, 1.72, .03), Vector3(-.33, 1.02, 0), bz, dondur_n)
		var cm := StandardMaterial3D.new()
		cm.albedo_color = Color(.82, .94, 1, .16)
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.roughness = .05
		Gorsel.kutu(Vector3(.01, 1.66, 1.08), Vector3(-.335, 1.02, 0), cm, dondur_n)
		var lm := Gorsel.isiksiz("", Color(.9, 1.0, 1.15))
		Gorsel.kutu(Vector3(.02, .02, .9), Vector3(-.28, 1.83, 0), lm, dondur_n)
		var g := Gorsel.golge(1.0)
		g.scale = Vector3(.5, 1, .8)
		g.position = Vector3(-.05, .008, 0)
		dondur_n.add_child(g)
	if Durum.birim_acik("manav"):
		# tezgâh ve üç sandık
		manav_n = Node3D.new()
		add_child(manav_n)
		if market():
			manav_n.transform = birim_t(_birim_bul("manav"))
		var z := Durum.on_z() + .62
		var ah := Gorsel.resim("ahsap", .7)
		Gorsel.kutu(Vector3(2.25, .05, .62), Vector3(-.75, .55, z), ah, manav_n)
		for q: Vector2 in [Vector2(-1.0, -.25), Vector2(1.0, -.25), Vector2(-1.0, .25), Vector2(1.0, .25)]:
			Gorsel.kutu(Vector3(.06, .55, .06), Vector3(-.75 + q.x, .275, z + q.y), ah, manav_n)
		var sa := Gorsel.resim("ahsap", .8).duplicate() as StandardMaterial3D
		sa.albedo_color = Color(.85, .66, .46)
		for k in 3:
			var x := -1.45 + k * .70
			Gorsel.kutu(Vector3(.62, .015, .48), Vector3(x, .585, z), sa, manav_n)
			for s: int in [-1, 1]:
				Gorsel.kutu(Vector3(.02, .14, .48), Vector3(x + s * .30, .65, z), sa, manav_n)
				Gorsel.kutu(Vector3(.62, .14, .02), Vector3(x, .65, z + s * .23), sa, manav_n)
		var g := Gorsel.golge(1.0)
		g.scale = Vector3(1.3, 1, .45)
		g.position = Vector3(-.75, .008, z)
		manav_n.add_child(g)
		if Durum.birim_acik("manav2"):
			# önde alçak basamak ve üç kasa
			var oz := Durum.on_z() + 1.15
			Gorsel.kutu(Vector3(2.25, .04, .44), Vector3(-.75, .39, oz), ah, manav_n)
			Gorsel.kutu(Vector3(2.25, .37, .03), Vector3(-.75, .19, oz + .205), ah, manav_n)
			for sx: int in [-1, 1]:
				Gorsel.kutu(Vector3(.04, .37, .40), Vector3(-.75 + sx * 1.1, .19, oz), ah, manav_n)
			for k in 3:
				var x := -1.45 + k * .70
				Gorsel.kutu(Vector3(.62, .015, .40), Vector3(x, .415, oz), sa, manav_n)
				for s: int in [-1, 1]:
					Gorsel.kutu(Vector3(.02, .11, .40), Vector3(x + s * .30, .465, oz), sa, manav_n)
					Gorsel.kutu(Vector3(.62, .11, .02), Vector3(x, .465, oz + s * .19), sa, manav_n)


func yuva_say(i: int, zipla: bool = false) -> void:
	if i < 0 or Durum.yuvalar[i]["urun"] == "" or yuva_mm[i].multimesh == null:
		return
	yuva_mm[i].multimesh.visible_instance_count = clampi(int(Durum.yuvalar[i]["adet"]), 0, yuva_mm[i].multimesh.instance_count)
	if zipla:
		var m := yuva_mm[i]
		var tw := create_tween()
		m.scale = Vector3(1, .86, 1)
		tw.tween_property(m, "scale", Vector3.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _etiketler() -> void:
	etiket_vp = SubViewport.new()
	_tab_y = int(ceil(Veri.goz() / 4.0)) * 92
	_atlas_h = _tab_y + int(ceil(Veri.birimler().size() / 2.0)) * 92
	etiket_vp.size = Vector2i(1024, _atlas_h)
	etiket_vp.disable_3d = true
	etiket_vp.transparent_bg = false
	etiket_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(etiket_vp)
	var f: Font = Arayuz.font(800)
	for i in Veri.goz():
		var p := ColorRect.new()
		p.color = Color("fffbe9")
		p.size = Vector2(256, 92)
		p.position = Vector2((i % 4) * 256, (i / 4) * 92)
		etiket_vp.add_child(p)
		var s := ColorRect.new()
		s.color = Color("c62a1f")
		s.size = Vector2(256, 34)
		p.add_child(s)
		var a := Label.new()
		a.size = Vector2(256, 34)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		a.add_theme_font_override("font", f)
		a.add_theme_font_size_override("font_size", 27)
		p.add_child(a)
		var l := Label.new()
		l.position = Vector2(0, 32)
		l.size = Vector2(256, 60)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", 46)
		l.add_theme_color_override("font_color", Color("1d1d1f"))
		p.add_child(l)
		etiket_l.append(a)
		etiket_l.append(l)
	for i in Veri.birimler().size():
		var b: Dictionary = Veri.birimler()[i]
		var r := Rect2((i % 2) * 512, _tab_y + (i / 2) * 92, 512, 92)
		var c := ColorRect.new()
		c.color = {"raf": Color("2c4f40"), "dolap": Color("1f5fa8"), "ekmek": Color("a8281d"), "manav": Color("3f7a2a"), "dondurucu": Color("1d6fa3")}[b["yer"]]
		c.size = r.size
		c.position = r.position
		etiket_vp.add_child(c)
		var l := Label.new()
		l.text = b["tabela"]
		l.size = c.size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", Arayuz.font(900))
		var fb := 54
		var gen := Arayuz.font(900).get_string_size(str(b["tabela"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fb).x
		if gen > 480.0:
			fb = int(fb * 480.0 / gen)
		l.add_theme_font_size_override("font_size", fb)
		l.add_theme_color_override("font_color", Color("ffe9b0"))
		c.add_child(l)
		var zk: float = KANON[b["yer"]].z if b.has("x") else b["zc"]
		var yer: Vector3 = {"raf": Vector3(-3.455, 1.865, zk), "dolap": Vector3(3.255, 1.835, zk), "ekmek": Vector3(3.355, 1.87, zk), "manav": Vector3(-.75, .92, -5.7), "dondurucu": Vector3(3.205, 2.07, DONDUR.z)}[b["yer"]] + sag_v(b["yer"])
		var by: Vector2 = {"raf": Vector2(1.36, .205), "dolap": Vector2(2.06, .205), "ekmek": Vector2(1.10, .20), "manav": Vector2(1.3, .2), "dondurucu": Vector2(1.08, .2)}[b["yer"]]
		var ry := 90.0 if b["yer"] == "raf" else (0.0 if b["yer"] == "manav" else -90.0)
		var tq := Gorsel.yuzey(by, yer, _atlas(r), self, Vector3(0, ry, 0))
		if b.has("x"):
			tq.transform = birim_t(b) * tq.transform
		tabela.append(tq)
	for i in Veri.goz():
		var t := yuva_yeri(i)
		var q := Gorsel.yuzey(Vector2(.25, .09), Vector3.ZERO, _atlas(Rect2((i % 4) * 256, (i / 4) * 92, 256, 92)), self)
		var bb := Veri.birim(i)
		var on := .075 if bb["yer"] == "dolap" and i - Veri.birim_bas(bb["ad"]) < 4 else .05
		q.transform = Transform3D(t.basis, t.origin + t.basis.z * on + Vector3(0, -.028, 0))
		etiket_q.append(q)
	yerleri_yenile()
	etiket_yaz()


func _atlas(r: Rect2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = etiket_vp.get_texture()
	m.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / float(_atlas_h), 1)
	m.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / float(_atlas_h), 0)
	m.roughness = .7
	return m


func etiket_yaz() -> void:
	for i in Veri.goz():
		var u: String = Durum.yuvalar[i]["urun"]
		etiket_q[i].visible = u != "" and Durum.birim_acik(Veri.birim(i)["ad"])
		if u == "":
			continue
		etiket_l[i * 2].text = Veri.URUN[u]["ad"]
		etiket_l[i * 2 + 1].text = Veri.tl(Durum.satis(u))
	etiket_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------- kamera
## Yatay görüş 16:9'dakinden dar olmasın (tablette kenarlar kesilmesin)
func _fov(f: float) -> float:
	var s := get_viewport().get_visible_rect().size
	var o := s.x / maxf(1, s.y)
	var v := tan(deg_to_rad(f / 2))
	if o < 1.777:
		v *= 1.777 / maxf(o, .5)
	return rad_to_deg(2 * atan(v))


func _kam(ad: String) -> String:
	return "kasa_oto" if ad == "kasa" and Durum.personel.has("kasiyer") else ad


func _kamera_t(ad: String) -> Transform3D:
	ad = _kam(ad)
	if market() and (not KAMERA.has(ad) or ad in ["dondurucu", "manav"]):
		return _market_kamera(ad)
	if ad == "manav":
		var z := Durum.on_z()
		return Transform3D(Basis.IDENTITY, Vector3(-1.05, 1.85, z + 3.1)).looking_at(Vector3(-.62, .52, z + .45))
	if ad == "dondurucu":
		return Transform3D(Basis.IDENTITY, Vector3(1.72 + sag(), 1.52, DONDUR.z)).looking_at(Vector3(3.6 + sag(), .95, DONDUR.z))
	var kk := Vector3(sag(), 0, 0) if ad in ["dolap", "dolap2"] else Vector3.ZERO
	return Transform3D(Basis.IDENTITY, KAMERA[ad]["p"] + kk).looking_at(KAMERA[ad]["b"] + kk)


func _kamera_koy(ad: String) -> void:
	cam.transform = _kamera_t(ad)
	cam.fov = _fov(_kf(ad))


func gec(ad: String, sure: float = .38) -> void:
	if gorunum == ad:
		return
	var onceki := gorunum
	gorunum = ad
	for v: String in araba:
		araba[v].visible = v == ad
	_bos_goster()
	if _tw:
		_tw.kill()
	# raflarla kasa arası uzak: kesme geçiş; kasa-ödeme arası yumuşak
	if sure <= 0.0 or not ((onceki in ["kasa", "odeme", "kart"]) and (ad in ["kasa", "odeme", "kart"])):
		_kamera_koy(ad)
		var son := cam.position
		cam.position = son + cam.basis.z * .35
		_tw = create_tween()
		_tw.tween_property(cam, "position", son, .3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(cam, "transform", _kamera_t(ad), sure)
	_tw.tween_property(cam, "fov", _fov(_kf(ad)), sure)


## Ekran noktasının bir düzlemle kesişimi
func duzlem(p: Vector2, d: Plane) -> Vector3:
	var h: Variant = d.intersects_ray(cam.project_ray_origin(p), cam.project_ray_normal(p))
	return h if h != null else cam.project_position(p, 3.0)


# ---------- market arabaları
var park_n: Node3D
var park_kullan := 0


static func park_yeri() -> Vector3:
	if Durum.mekan == "market":
		return Vector3(8.6, 0, -.1)
	return Vector3(3.42 + SAG - (PARK_N - 1) * .15 - .62, 0, Durum.on_z() + 1.0)


## Kapının sağında iç içe dizilmiş arabalar
func park_kur() -> void:
	park_n = null
	if not Durum.var_mi("araba"):
		return
	park_n = Node3D.new()
	sabit_n.add_child(park_n)
	for i in PARK_N:
		var a := Musteri.araba_model()
		# kapının sağında ön duvar boyunca iç içe; dükkân sağa genişledi, kapının önüne taşmaz
		a.position = Vector3(3.42 + sag() - i * .15, 0, Durum.on_z() + 1.0)
		a.rotation_degrees.y = 90
		if market():
			a.position = Vector3(9.3, 0, 1.25 - i * .15)
			a.rotation_degrees.y = 180
		park_n.add_child(a)
	_park_goster()


func _park_goster() -> void:
	if park_n == null or not is_instance_valid(park_n):
		return
	for i in park_n.get_child_count():
		(park_n.get_child(i) as Node3D).visible = i < PARK_N - park_kullan


## Boşta duran araba sayısı (arabaya doğru yürüyenler düşülür)
func park_bos(musteriler: Array) -> int:
	var yolda := 0
	for m in musteriler:
		if m is Musteri and (m as Musteri)._park_bekle:
			yolda += 1
	return PARK_N - park_kullan - yolda


func park_al() -> bool:
	if park_kullan >= PARK_N:
		return false
	park_degis(1)
	return true


func park_degis(d: int) -> void:
	park_kullan = clampi(park_kullan + d, 0, PARK_N)
	_park_goster()


func park_sifirla() -> void:
	park_kullan = 0
	_park_goster()


# ---------- Halil Market (büyük market)
## Bakkaldaki birimin yeri ve baktığı yön: markette bunlar taşınıp döndürülür
const KANON := {"raf": Vector3(-3.5, 0, -2.2), "dolap": Vector3(3.36, 0, -2.25), "ekmek": Vector3(3.43, 0, -4.1), "dondurucu": Vector3(3.55, 0, -.55), "manav": Vector3(-.75, 0, 0)}
const KANON_YUZ := {"raf": Vector3(1, 0, 0), "dolap": Vector3(-1, 0, 0), "ekmek": Vector3(-1, 0, 0), "dondurucu": Vector3(-1, 0, 0), "manav": Vector3(0, 0, 1)}
const MARKET_GOR := ["manav", "sol1", "sol2", "sol3", "a1", "a2", "b1", "b2", "sag1", "sag2", "soguk1", "soguk2", "firin", "dondurucu"]
static var MARKET_AD := {"sol1": "Gıda", "sol2": "Kahvaltılık", "sol3": "Kişisel bakım", "a1": "Atıştırmalık", "a2": "Kahve · Konserve", "b1": "Soslar · Kağıt", "b2": "Kırtasiye", "sag1": "Tıraş · Bakım", "sag2": "Evcil hayvan", "soguk1": "Süt · İçecek", "soguk2": "Şarküteri", "firin": "Fırın", "dondurucu": "Dondurucu", "manav": "Manav"}


static func market() -> bool:
	return Durum.mekan == "market"


static func raflar() -> Array:
	return MARKET_GOR if market() else RAFLAR


func _birim_bul(ad: String) -> Dictionary:
	for b: Dictionary in Veri.birimler():
		if b["ad"] == ad:
			return b
	return {}


## Birimin yüzünün baktığı yön (markette: yon = x yönü, yz = z yönü)
static func yuz(b: Dictionary) -> Vector3:
	if b.has("yz"):
		return Vector3(0, 0, float(b["yz"]))
	return Vector3(float(b.get("yon", 1)), 0, 0)


static func _kanon(yer: String) -> Vector3:
	return Vector3(-.75, 0, Durum.on_z() + .62) if yer == "manav" else KANON[yer]


## Bakkal çerçevesinden markete: kanon yerine göre döndür ve taşı
static func birim_t(b: Dictionary) -> Transform3D:
	if b.is_empty() or not b.has("x"):
		return Transform3D.IDENTITY
	var k: Vector3 = KANON_YUZ[b["yer"]]
	var h := yuz(b)
	var a := atan2(-h.z, h.x) - atan2(-k.z, k.x)
	return Transform3D(Basis(Vector3.UP, a), Vector3(b["x"], 0, b["zc"])) * Transform3D(Basis.IDENTITY, -_kanon(b["yer"]))


## Bir reyonun (görünümün) açık birimleri: orta nokta, yön, tür
func gor_bilgi(g: String) -> Dictionary:
	var t := Vector3.ZERO
	var n := 0
	var f := Vector3.RIGHT
	var tip := ""
	for b: Dictionary in Veri.birimler():
		if b["gor"] == g and b.has("x") and b["ad"] != "manav2":
			t += Vector3(b["x"], 0, b["zc"])
			n += 1
			f = yuz(b)
			tip = b["yer"]
	return {"merkez": t / maxi(1, n), "yuz": f, "tip": tip, "var": n > 0}


func gor_acik(g: String) -> bool:
	for b: Dictionary in Veri.birimler():
		if b["gor"] == g and Durum.birim_acik(b["ad"]):
			return true
	return false


func _market_kamera(g: String) -> Transform3D:
	var bi := gor_bilgi(g)
	if g == "dondurucu":
		return birim_t(_birim_bul("dondurucu")) * Transform3D(Basis.IDENTITY, Vector3(1.72, 1.52, DONDUR.z)).looking_at(Vector3(3.6, .95, DONDUR.z))
	if g == "manav":
		var z := Durum.on_z()
		return birim_t(_birim_bul("manav")) * Transform3D(Basis.IDENTITY, Vector3(-.85, 1.85, z + 3.0)).looking_at(Vector3(-.75, .5, z + .6))
	var m: Vector3 = bi["merkez"]
	var n: Vector3 = bi["yuz"]
	var d: float = {"raf": 3.55, "dolap": 3.5, "ekmek": 2.6}.get(bi["tip"], 3.2)
	return Transform3D(Basis.IDENTITY, m + n * d + Vector3(0, 2.05, 0)).looking_at(m + Vector3(0, .86, 0) + n * .2)


func _kf(ad: String) -> float:
	var k := _kam(ad)
	if KAMERA.has(k) and not (market() and k == "dondurucu"):
		return KAMERA[k]["f"]
	if k == "dondurucu":
		return 58.0
	return {"raf": 40.0, "dolap": 40.0, "ekmek": 46.0}.get(gor_bilgi(k)["tip"], 40.0)


func _market_araba(g: String) -> Transform3D:
	if g == "dondurucu":
		return birim_t(_birim_bul("dondurucu")) * Transform3D(Basis(Vector3.UP, -PI / 2), ARABA["dondurucu"])
	if g == "manav":
		return birim_t(_birim_bul("manav")) * Transform3D(Basis.IDENTITY, Vector3(-.52, 0, Durum.on_z() + 1.55)).scaled_local(Vector3.ONE * .78)
	var bi := gor_bilgi(g)
	var n: Vector3 = bi["yuz"]
	return Transform3D(Basis(Vector3.UP, atan2(n.x, n.z)), (bi["merkez"] as Vector3) + n * 1.7)


## Rafa dizerken ürünün kaydığı düzlem
func dizme_duzlem(g: String) -> Plane:
	if not market():
		if g == "manav":
			return Plane(Vector3.BACK, Durum.on_z() + 1.15)
		return Plane(Vector3.RIGHT, -2.35 if g.begins_with("raf") else (2.85 if g == "dondurucu" else 2.30) + sag())
	if g == "manav":
		var tm := birim_t(_birim_bul("manav"))
		return tm * Plane(Vector3.BACK, Durum.on_z() + 1.15)
	if g == "dondurucu":
		var b := _birim_bul("dondurucu")
		var f := yuz(b)
		return Plane(f, f.dot(Vector3(b["x"], 0, b["zc"]) + f * .68))
	var bi := gor_bilgi(g)
	var n: Vector3 = bi["yuz"]
	return Plane(n, n.dot((bi["merkez"] as Vector3) + n * 1.15))


## Markette yürüme: raf adalarının içinden geçilmez, ara koridordan dolanılır
static func engeller() -> Array:
	var l := [Rect2(-2.25, -.65, 4.5, 1.3)]
	if not market():
		return []
	l.append(Rect2(-4.9, -8.85, 1.1, 3.3))
	if Durum.birim_acik("m_raf9"):
		l.append(Rect2(.4, -8.85, 1.1, 3.3))
	if Durum.birim_acik("manav"):
		l.append(Rect2(7.8, -8.65, 1.2, 2.5))
	if Durum.var_mi("ekkasa"):
		l.append(Rect2(-3.9, -.6, 1.8, 1.2))
	for k: Array in KASA_SERIT:
		if Durum.var_mi(k[0]):
			l.append(Rect2(float(k[1]) - .9, -.6, 1.8, 1.2))
	if Durum.var_mi("kasa_onu"):
		l.append(Rect2(-1.45, -1.15, .6, .4))
	return l


static func _kesiyor(a: Vector3, b: Vector3) -> bool:
	for r: Rect2 in _engel_cache():
		if _dogru_kutu(Vector2(a.x, a.z), Vector2(b.x, b.z), r):
			return true
	return false


static var _ec: Array = []
static var _ec_t := -1


## Engeller her karede bir kez hesaplanır
static func _engel_cache() -> Array:
	var f := Engine.get_process_frames()
	if f != _ec_t:
		_ec = engeller()
		_ec_t = f
	return _ec


## Doğru parçası dikdörtgene değiyor mu (Liang-Barsky)
static func _dogru_kutu(p: Vector2, q: Vector2, r: Rect2) -> bool:
	var d := q - p
	var t0 := 0.0
	var t1 := 1.0
	for k in 4:
		var pp: float = [-d.x, d.x, -d.y, d.y][k]
		var qq: float = [p.x - r.position.x, r.end.x - p.x, p.y - r.position.y, r.end.y - p.y][k]
		if absf(pp) < 1e-6:
			if qq < 0.0:
				return false
		else:
			var t := qq / pp
			if pp < 0.0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
			if t0 > t1:
				return false
	return true


## En kısa boş yol: doğrudan, ara koridordan ya da boyuna koridorlardan dolanarak
static func rota(a: Vector3, b: Vector3) -> Array[Vector3]:
	var l: Array[Vector3] = []
	if not market() or not _kesiyor(a, b):
		l.append(b)
		return l
	var adaylar: Array = []
	for z: float in [-4.9, -9.8, -12.9]:
		adaylar.append([Vector3(a.x, 0, z), Vector3(b.x, 0, z)])
		for x: float in [-6.8, -1.7, 3.5, 7.1]:
			adaylar.append([Vector3(a.x, 0, z), Vector3(x, 0, z), Vector3(x, 0, b.z)])
			adaylar.append([Vector3(x, 0, a.z), Vector3(x, 0, z), Vector3(b.x, 0, z)])
	for x: float in [-6.8, -1.7, 3.5, 7.1]:
		adaylar.append([Vector3(x, 0, a.z), Vector3(x, 0, b.z)])
	var en := 1e9
	var sec: Array = []
	for ad: Array in adaylar:
		var p := a
		var uz := 0.0
		var ok := true
		for q: Vector3 in ad + [b]:
			if _kesiyor(p, q):
				ok = false
				break
			uz += p.distance_to(q)
			p = q
		if ok and uz < en:
			en = uz
			sec = ad
	if sec.is_empty():
		sec = [Vector3(a.x, 0, -4.9), Vector3(b.x, 0, -4.9)]
	for q: Vector3 in sec:
		l.append(q)
	l.append(b)
	return l


## Markette ek kasa şeritleri: (geliştirme, x)
const KASA_SERIT := [["kasa3", -6.0], ["kasa4", -8.4], ["kasa5", 3.5], ["kasa6", 6.0]]


## Küçük kasa şeridi: tezgâh, yazarkasa ve tabela
func _serit_kur(x: float, ad: String) -> void:
	var fy := Gorsel.resim("fayans", .3)
	Gorsel.kutu(Vector3(1.55, .88, .98), Vector3(x, .44, .01), fy, sabit_n)
	Gorsel.kutu(Vector3(1.65, .06, 1.16), Vector3(x, .90, .03), Gorsel.duz(Color(.93, .92, .9), .25), sabit_n)
	Gorsel.kutu(Vector3(.9, .01, .5), Vector3(x - .15, .935, -.05), Gorsel.duz(Color(.15, .155, .17), .7), sabit_n)
	var yk := Gorsel.esya("yazarkasa")
	yk.position = Vector3(x + .55, .93, .05)
	yk.rotation_degrees.y = 12
	sabit_n.add_child(yk)
	var k2 := Label3D.new()
	k2.text = ad
	k2.font = Arayuz.font(900)
	k2.font_size = 48
	k2.pixel_size = .002
	k2.modulate = Color("ffe9b0")
	k2.outline_modulate = Color("8c1812")
	k2.outline_size = 14
	k2.position = Vector3(x, 1.9, -.3)
	k2.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sabit_n.add_child(k2)


## Ana kasanın önünde dürtüsel alışveriş standı (sakız, çikolata, pil)
func _kasa_onu() -> void:
	var r := Node3D.new()
	r.position = Vector3(-1.15, 0, -.95)
	var m := Gorsel.duz(Color(.75, .1, .08), .4)
	Gorsel.kutu(Vector3(.5, .9, .3), Vector3(0, .45, 0), m, r)
	for y: float in [.35, .62, .88]:
		Gorsel.kutu(Vector3(.52, .02, .32), Vector3(0, y, 0), Gorsel.duz(Color(.9, .9, .88), .3), r)
		for i in 4:
			var c := Color.from_hsv(fmod(y * 3.1 + i * .23, 1.0), .7, .9)
			Gorsel.kutu(Vector3(.09, .07, .05), Vector3(-.18 + i * .12, y + .045, -.09), Gorsel.duz(c, .5), r)
	sabit_n.add_child(r)
