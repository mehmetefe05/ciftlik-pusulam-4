class_name Dukkan
extends Node3D
## Sabit dükkân sahnesi, ışık, sokak, raf gözleri, koli arabaları ve kamera.

const KAMERA := {
	"kasa": {"p": Vector3(0, 2.66, 3.15), "b": Vector3(0, 1.20, -.30), "f": 37.0},
	"odeme": {"p": Vector3(0, 2.50, 2.42), "b": Vector3(0, .98, .20), "f": 43.0},
	"raf": {"p": Vector3(.45, 1.95, -3.0), "b": Vector3(-3.7, .80, -3.0), "f": 37.5},
	"dolap": {"p": Vector3(-.45, 1.95, -2.92), "b": Vector3(3.7, .80, -2.92), "f": 37.5},
	"menu": {"p": Vector3(2.9, 1.75, 1.6), "b": Vector3(-1.0, 1.15, -3.4), "f": 46.0},
}
const ARABA_X := {"raf": -1.80, "dolap": 1.80}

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
var araba := {}
var gorunum := "kasa"
var _tw: Tween
var arabalar: Array[Node3D] = []
var oto_mat := []


func kur() -> void:
	_isik()
	_sabit()
	_sokak()
	_yuvalar()
	_etiketler()
	for v: String in ARABA_X:
		var a := Node3D.new()
		a.position = Vector3(ARABA_X[v], 0, -3.0)
		a.rotation_degrees.y = 90.0 if v == "raf" else -90.0
		a.add_child(Gorsel.esya("araba"))
		a.visible = false
		add_child(a)
		araba[v] = a
	cam = Camera3D.new()
	cam.near = .1
	cam.far = 45.0
	add_child(cam)
	_kamera_koy("menu")
	gorunum = "menu"
	get_viewport().size_changed.connect(func() -> void: cam.fov = _fov(KAMERA[gorunum]["f"]))
	saat(9.0)


func _isik() -> void:
	ortam = Environment.new()
	ortam.background_mode = Environment.BG_COLOR
	ortam.background_color = Color(.6, .78, .95)
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ortam.ambient_light_color = Color(1, .93, .84)
	ortam.ambient_light_energy = .62
	ortam.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	ortam.glow_enabled = true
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
	gunes.shadow_enabled = true
	gunes.shadow_blur = 1.6
	gunes.shadow_opacity = .75
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	gunes.directional_shadow_max_distance = 10.0
	add_child(gunes)


func _sabit() -> void:
	var d := (load("res://models/dukkan.glb") as PackedScene).instantiate()
	add_child(d)
	var m: MeshInstance3D = d.find_children("*", "MeshInstance3D", true, false)[0]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh: Shader = load("res://scripts/sabit.gdshader")
	var lm: Texture2D = load("res://tex/isik_haritasi.png")
	var beyaz := GradientTexture1D.new()
	beyaz.gradient = Gradient.new()
	beyaz.gradient.set_color(0, Color.WHITE)
	beyaz.gradient.set_color(1, Color.WHITE)
	# blender_dukkan.py'deki malzemelerle aynı: doku, renk (doğrusal), pürüz, metal
	var M := {"zemin": ["zemin", Vector3(1, 1, 1), .38, 0.0], "siva": ["siva", Vector3(1, .97, .90), .9, 0.0], "lambri": ["ahsap", Vector3(.70, .64, .60), .55, 0.0],
		"ahsap": ["ahsap", Vector3(.92, .90, .88), .5, 0.0], "ahsap_koyu": ["ahsap", Vector3(.42, .36, .33), .5, 0.0], "fayans": ["fayans", Vector3(1, 1, 1), .25, 0.0],
		"yesil": ["", Vector3(.040, .135, .095), .4, 0.0], "krem": ["", Vector3(.90, .85, .74), .6, 0.0], "beyaz": ["", Vector3(.88, .90, .91), .3, 0.0], "mavi": ["", Vector3(.018, .115, .36), .35, 0.0],
		"metal": ["", Vector3(.62, .64, .66), .3, .3], "koyu": ["", Vector3(.09, .09, .10), .4, 0.0], "kirmizi": ["", Vector3(.45, .035, .025), .4, 0.0], "mermer": ["", Vector3(.86, .83, .78), .22, 0.0],
		"cuval": ["siva", Vector3(.72, .58, .38), .95, 0.0], "bitki": ["", Vector3(.16, .36, .12), .6, 0.0], "toprak": ["", Vector3(.66, .31, .18), .8, 0.0], "patates": ["", Vector3(.70, .52, .28), .8, 0.0],
		"sogan": ["", Vector3(.66, .30, .14), .5, 0.0], "tavan": ["", Vector3(.93, .90, .84), .9, 0.0]}
	for i in m.mesh.get_surface_count():
		var ad := m.mesh.surface_get_material(i).resource_name
		if ad == "isik":
			var e := Gorsel.isiksiz("", Color(2.2, 1.9, 1.35))
			m.set_surface_override_material(i, e)
			continue
		var s := ShaderMaterial.new()
		s.shader = sh
		var t: Array = M.get(ad, ["", Vector3.ONE, .6, 0.0])
		s.set_shader_parameter("doku", load("res://tex/%s.png" % t[0]) if t[0] != "" else beyaz)
		s.set_shader_parameter("isik", lm)
		s.set_shader_parameter("renk", t[1])
		s.set_shader_parameter("puruz", t[2])
		s.set_shader_parameter("metal", t[3])
		m.set_surface_override_material(i, s)
	Gorsel.yuzey(Vector2(.62, .83), Vector3(3.62, 1.62, -5.985), Gorsel.resim("afis1", .7), self)
	Gorsel.yuzey(Vector2(.54, .72), Vector3(1.52, 1.50, -5.985), Gorsel.resim("afis2", .7), self)
	for q in 2:
		for k in 2:
			var g := Gorsel.yuzey(Vector2(.27, .34), Vector3(.54 + k * .31, .46 + q * .32, -5.49 - q * .12), Gorsel.resim("gazete", .8), self, Vector3(-14, 0, 0))
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# cam
	var cam_m := StandardMaterial3D.new()
	cam_m.albedo_color = Color(.8, .92, 1, .10)
	cam_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cam_m.roughness = .05
	cam_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Gorsel.yuzey(Vector2(4.7, 2.1), Vector3(-1.15, 1.48, -6.07), cam_m, self)


func _sokak() -> void:
	sokak_mat = Gorsel.isiksiz("sokak")
	Gorsel.yuzey(Vector2(26, 9.75), Vector3(0, 4.85, -14.5), sokak_mat, self)
	var asf := Gorsel.isiksiz("asfalt")
	asf.uv1_scale = Vector3(8, 2, 1)
	var kal := Gorsel.isiksiz("siva", Color(.72, .70, .68))
	kal.uv1_scale = Vector3(12, 1, 1)
	yer_mat = [asf, kal]
	Gorsel.yuzey(Vector2(26, 5.2), Vector3(0, -.05, -10.25), asf, self, Vector3(-90, 0, 0))
	for z: float in [-7.0, -13.5]:
		Gorsel.yuzey(Vector2(26, 2.0), Vector3(0, -.02, z), kal, self, Vector3(-90, 0, 0))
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
			c.radial_segments = 16
			t.mesh = c
			t.material_override = Gorsel.duz(Color(.07, .07, .08), .9)
			t.rotation_degrees.x = 90
			t.position = Vector3(x, .3, 0)
			a.add_child(t)
		a.position = Vector3(-30 - i * 20, -.1, -9.2 - i * 2.0)
		a.set_meta("yon", 1.0 - i * 2.0)
		add_child(a)
		arabalar.append(a)


func _process(delta: float) -> void:
	for a in arabalar:
		a.position.x += float(a.get_meta("yon")) * 4.2 * delta
		if absf(a.position.x) > 26.0:
			a.position.x = -signf(float(a.get_meta("yon"))) * randf_range(14, 25)


## Saate göre ışık: sabah serin, öğlen parlak, akşam sıcak ve dışarısı karanlık
func saat(h: float) -> void:
	var ak := smoothstep(17.0, 20.5, h)
	var sab := 1.0 - smoothstep(8.0, 9.5, h)
	var dis := Color(1, 1, 1).lerp(Color(1.0, .86, .70), sab * .6).lerp(Color(1.0, .62, .38), clampf(ak * 2.0, 0, 1) * .55).lerp(Color(.16, .19, .34), clampf(ak * 2.0 - .8, 0, 1))
	sokak_mat.albedo_color = dis
	yer_mat[0].albedo_color = dis * .95
	for o: Array in oto_mat:
		(o[0] as StandardMaterial3D).albedo_color = (o[1] as Color) * dis
	yer_mat[1].albedo_color = Color(.72, .70, .68) * dis
	var g := Vector3(.40, .41, .42).lerp(Vector3(.42, .345, .27), ak)
	RenderingServer.global_shader_parameter_set("gun_isik", g)
	ortam.ambient_light_color = Color(1, .94, .86).lerp(Color(1, .84, .66), ak)
	ortam.ambient_light_energy = lerpf(.56, .46, ak)
	gunes.light_energy = lerpf(.52, .36, ak)
	gunes.light_color = Color(1, .94, .85).lerp(Color(1, .80, .58), ak)


# ---------- raf gözleri
func yuva_yeri(i: int) -> Transform3D:
	var t: int
	if i < 12:
		t = (i % 6) / 2
		var zc := -2.2 if i < 6 else -3.8
		return Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-3.50, [1.16, .66, .16][t], zc + (.375 if i % 2 == 0 else -.375)))
	if i < 18:
		t = (i - 12) / 2
		return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(3.36 if t < 2 else 3.30, [1.29, .82, .33][t], -2.25 + (-.525 if i % 2 == 0 else .525)))
	return Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(3.43, [1.02, .46][i - 18], -4.1))


func yuva_boyut(i: int) -> Vector2:
	return Vector2(.74, .46) if i < 12 else (Vector2(1.02, .44) if i < 18 else Vector2(1.2, .50))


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


func yuva_say(i: int, zipla: bool = false) -> void:
	yuva_mm[i].multimesh.visible_instance_count = clampi(int(Durum.yuvalar[i]["adet"]), 0, yuva_mm[i].multimesh.instance_count)
	if zipla:
		var m := yuva_mm[i]
		var tw := create_tween()
		m.scale = Vector3(1, .86, 1)
		tw.tween_property(m, "scale", Vector3.ONE, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _etiketler() -> void:
	etiket_vp = SubViewport.new()
	etiket_vp.size = Vector2i(1024, 736)
	etiket_vp.disable_3d = true
	etiket_vp.transparent_bg = false
	etiket_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(etiket_vp)
	var f: Font = Arayuz.font(800)
	for i in 20:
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
	var bas := ["GIDA", "ATIŞTIRMALIK", "SÜT · İÇECEK", "TAZE EKMEK"]
	for i in 4:
		var c := ColorRect.new()
		c.color = [Color("2c4f40"), Color("2c4f40"), Color("1f5fa8"), Color("a8281d")][i]
		c.size = Vector2(512, 92)
		c.position = Vector2((i % 2) * 512, 460 + (i / 2) * 92)
		etiket_vp.add_child(c)
		var l := Label.new()
		l.text = bas[i]
		l.size = c.size
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", Arayuz.font(900))
		l.add_theme_font_size_override("font_size", 54)
		l.add_theme_color_override("font_color", Color("ffe9b0"))
		c.add_child(l)
	for i in 20:
		var t := yuva_yeri(i)
		var q := Gorsel.yuzey(Vector2(.25, .09), Vector3.ZERO, _atlas(Rect2((i % 4) * 256, (i / 4) * 92, 256, 92)), self)
		var on := .05 if i < 12 else (.075 if i < 18 else .05)
		if i in [16, 17]:
			on = .05
		q.transform = Transform3D(t.basis, t.origin + t.basis.z * on + Vector3(0, -.028, 0))
	var yer := [[Vector3(-3.455, 1.865, -2.2), 90], [Vector3(-3.455, 1.865, -3.8), 90], [Vector3(3.255, 1.835, -2.25), -90], [Vector3(3.355, 1.87, -4.1), -90]]
	for i in 4:
		Gorsel.yuzey([Vector2(1.36, .205), Vector2(1.36, .205), Vector2(2.06, .205), Vector2(1.10, .20)][i], yer[i][0], _atlas(Rect2((i % 2) * 512, 460 + (i / 2) * 92, 512, 92)), self, Vector3(0, yer[i][1], 0))
	etiket_yaz()


func _atlas(r: Rect2) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = etiket_vp.get_texture()
	m.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 736.0, 1)
	m.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 736.0, 0)
	m.roughness = .7
	return m


func etiket_yaz() -> void:
	for i in 20:
		var u: String = Durum.yuvalar[i]["urun"]
		etiket_l[i * 2].text = Veri.URUN[u]["ad"]
		etiket_l[i * 2 + 1].text = Veri.tl(Veri.URUN[u]["satis"])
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


func _kamera_t(ad: String) -> Transform3D:
	return Transform3D(Basis.IDENTITY, KAMERA[ad]["p"]).looking_at(KAMERA[ad]["b"])


func _kamera_koy(ad: String) -> void:
	cam.transform = _kamera_t(ad)
	cam.fov = _fov(KAMERA[ad]["f"])


func gec(ad: String, sure: float = .38) -> void:
	if gorunum == ad:
		return
	var onceki := gorunum
	gorunum = ad
	for v: String in araba:
		araba[v].visible = v == ad
	if _tw:
		_tw.kill()
	# raflarla kasa arası uzak: kesme geçiş; kasa-ödeme arası yumuşak
	if sure <= 0.0 or not ((onceki in ["kasa", "odeme"]) and (ad in ["kasa", "odeme"])):
		_kamera_koy(ad)
		var son := cam.position
		cam.position = son + cam.basis.z * .35
		_tw = create_tween()
		_tw.tween_property(cam, "position", son, .3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		return
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_property(cam, "transform", _kamera_t(ad), sure)
	_tw.tween_property(cam, "fov", _fov(KAMERA[ad]["f"]), sure)


## Ekran noktasının bir düzlemle kesişimi
func duzlem(p: Vector2, d: Plane) -> Vector3:
	var h: Variant = d.intersects_ray(cam.project_ray_origin(p), cam.project_ray_normal(p))
	return h if h != null else cam.project_position(p, 3.0)
