# Döner Dükkânı 3D - Godot 4 örnek oyun (sürüm 5).
# Her gün hazırlıkla başlar: küvetler boştur, döner kesilir, sebze doğranır.
# "Dükkânı Aç" denince müşteriler gelir (aynı anda birkaç kişi).
# Dürüm tahtada yukarı kaydırılarak sarılır, sonra müşteriye sürüklenir.
# Gün sonunda yıldız kazanılır; mağazadan geliştirme ve dekor alınır.
# Oyun kendini kaydeder.
extends Node3D

const SAVE_PATH := "user://kayit.json"
const DAY_LEN := 120.0
const COUNTER_Y := 1.08
const HOLD_Y := 1.2
const PAN_DEPTH := 0.08
const PORTION := 4
const CUT_COOLDOWN := 0.4
const DONER_S := 0.9
const TOPS := ["domates", "sogan", "marul"]
const TOP_NAMES := {"domates": "Domates", "sogan": "Soğan", "marul": "Marul"}
const TOP_TEX := {"domates": "tomato_slice", "sogan": "onion_ring", "marul": "lettuce_leaf"}
const PILE_TEX := {"domates": "tomato_pile", "sogan": "onion_pile", "marul": "lettuce_pile"}
const SKIN_TEX := {"domates": "tomato_skin", "sogan": "onion_skin", "marul": "lettuce_skin"}

# Tezgâh üstündeki yerler. Arka sıra z≈0.45, ön sıra z≈0.97
const P_DONER := Vector3(-1.55, 0, 0.45)
const P_MEAT := Vector3(-1.55, 0, 0.97)
const MEAT_PAN := Vector2(0.4, 0.28)
const P_LAVAS := Vector3(-0.62, 0, 0.97)
const P_EKMEK := Vector3(-0.22, 0, 0.97)
const P_BOARD := Vector3(0.1, 0, 0.5)
const P_TRAY := {"domates": Vector3(0.2, 0, 0.97), "sogan": Vector3(0.56, 0, 0.97), "marul": Vector3(0.92, 0, 0.97)}
const TOP_PAN := Vector2(0.32, 0.26)
const P_CUT := Vector3(1.45, 0, 0.45)
const P_VEG := {"domates": Vector3(1.29, 0, 0.45), "sogan": Vector3(1.45, 0, 0.45), "marul": Vector3(1.62, 0, 0.45)}
const P_TRASH := Vector3(1.98, 0, 0.97)
const SPOTS := [-0.7, 0.3, 1.3]
const SPOT_Z := 1.75
const DOOR_SPOT := Vector3(2.8, 0, 7.5)

const SHOP := {
	"kuvet": {"ad": "Büyük küvetler", "acik": "Et ve sebze küvetleri daha çok alır.", "fiyat": [600, 1500], "gun": 1, "kat": "gelistirme"},
	"bicak": {"ad": "Keskin bıçak", "acik": "Her kesişte daha çok et düşer.", "fiyat": [500, 1400], "gun": 2, "kat": "gelistirme"},
	"dograyici": {"ad": "Otomatik doğrayıcı", "acik": "Dükkân açıkken sebze küvetlerini yavaş yavaş doldurur.", "fiyat": [2000], "gun": 4, "kat": "gelistirme"},
	"bitki": {"ad": "Saksı bitkileri", "acik": "Dükkân şenlenir, bahşiş +%5.", "fiyat": [400], "gun": 1, "kat": "dekor"},
	"boya": {"ad": "Sıcak duvar boyası", "acik": "Daha sıcak bir dükkân, bahşiş +%5.", "fiyat": [700], "gun": 2, "kat": "dekor"},
	"tabela": {"ad": "Neon tabela", "acik": "Kapı üstünde parlayan neon, bahşiş +%5.", "fiyat": [800], "gun": 2, "kat": "dekor"},
	"masa": {"ad": "Masa ve sandalyeler", "acik": "Oturup yiyen müşteriler, bahşiş +%5.", "fiyat": [1200], "gun": 3, "kat": "dekor"},
}
const CTYPES := [
	{"ad": "Öğrenci", "sabir": 0.75, "bahsis": 0.0, "w": 3, "soz": ["Abi hızlı olsun, derse yetişeceğim!", "Bol olsun abi, çok açım!"]},
	{"ad": "Turist", "sabir": 1.0, "bahsis": 0.3, "w": 2, "soz": ["Hello! Döner please!", "Merhaba! Çok güzel kokuyor!"]},
	{"ad": "Müdavim", "sabir": 1.25, "bahsis": 0.1, "w": 2, "soz": ["Her zamankinden usta!", "Selam usta, bildiğin gibi."]},
	{"ad": "Mızmız", "sabir": 0.9, "bahsis": 0.0, "w": 1, "soz": ["Hmm... bakalım, şöyle olsun:", "Geçen sefer az koymuştun!"]},
]

var day := 1
var cash := 0
var earned := 0
var tips := 0
var served := 0
var lost := 0
var time_left := DAY_LEN
var phase := "hazirlik"   # hazirlik, acik, bitti
var lv := {}
var stars_total := 0
var last_stars := 0
var regular_order := {}
var rng := RandomNumberGenerator.new()
var save_timer := 0.0
var selftest := false

var meat_count := 0
var top_counts := {"domates": 0, "sogan": 0, "marul": 0}
var cut_cd := 0.0
var chopping := false
var chopper_t := 0.0

var plate_base := ""
var plate_meat := 0
var plate_tops: Array[String] = []
var plate_wrapped := false
var wrap_q := 0.0

var dragging := ""
var held: Node3D = null
var cutting := false
var cut_start_y := 0.0
var wrapping := false
var wrap_start := Vector2.ZERO

var customers: Array = []
var spawn_in := 2.0
var cid_next := 0

var cam: Camera3D
var mats := {}
var texs := {}
var models := {}
var fill_cache := {}
var fill_layers := {}
var sfx := {}
var doner: Node3D
var doner_mat: StandardMaterial3D
var knife: Node3D
var chop_knife: Node3D
var meat_fill: MeshInstance3D
var top_fill := {}
var board_items: Node3D
var wall_mat: StandardMaterial3D
var decor := {}
var chopper_node: Node3D
var chopper_light: StandardMaterial3D

var ui_root: Control
var lbl_top: Label
var lbl_msg: Label
var prep_box: HBoxContainer
var end_panel: PanelContainer
var end_label: Label
var end_stars: HBoxContainer
var shop_panel: PanelContainer
var shop_list: VBoxContainer
var shop_cash: Label
var shop_tab := "gelistirme"


func _ready() -> void:
	rng.randomize()
	selftest = "selftest" in OS.get_cmdline_user_args()
	_build_world()
	_build_ui()
	_build_audio()
	_build_steam()
	if not selftest:
		_load()
	_apply_decor()
	_refresh_meat_tray()
	for t in TOPS:
		_refresh_top_tray(t)
	_rebuild_board()
	_refresh_ui()
	if phase == "bitti":
		_show_end()
	elif phase == "hazirlik":
		_say("Hazırlık: döneri kes, sebzeleri doğra. Hazır olunca dükkânı aç!")
	if selftest:
		_selftest.call_deferred()


func lvl(k: String) -> int:
	return int(lv.get(k, 0))


func meat_cap() -> int:
	return 12 + 6 * lvl("kuvet")


func top_cap() -> int:
	return 10 + 5 * lvl("kuvet")


func decor_bonus() -> float:
	var b := 0.0
	for k in SHOP:
		if SHOP[k]["kat"] == "dekor" and lvl(k) > 0:
			b += 0.05
	return b


# ================= Kayıt =================

func _save() -> void:
	if selftest:
		return
	var d := {
		"day": day, "cash": cash, "time_left": time_left, "earned": earned, "tips": tips, "served": served,
		"lost": lost, "meat": meat_count, "tops": top_counts, "base": plate_base, "pmeat": plate_meat,
		"ptops": plate_tops, "sarili": plate_wrapped, "sq": wrap_q, "faz": phase, "lv": lv,
		"yildiz": stars_total, "son_yildiz": last_stars, "mudavim": regular_order,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	day = int(d.get("day", 1))
	cash = int(d.get("cash", 0))
	time_left = float(d.get("time_left", DAY_LEN))
	earned = int(d.get("earned", 0))
	tips = int(d.get("tips", 0))
	served = int(d.get("served", 0))
	lost = int(d.get("lost", 0))
	var lvd = d.get("lv", {})
	if typeof(lvd) == TYPE_DICTIONARY:
		for k in lvd:
			lv[str(k)] = int(lvd[k])
	stars_total = int(d.get("yildiz", 0))
	last_stars = int(d.get("son_yildiz", 0))
	var ro = d.get("mudavim", {})
	if typeof(ro) == TYPE_DICTIONARY:
		regular_order = ro
	meat_count = clampi(int(d.get("meat", 0)), 0, meat_cap())
	var tops_d = d.get("tops", {})
	if typeof(tops_d) == TYPE_DICTIONARY:
		for t in TOPS:
			top_counts[t] = clampi(int(tops_d.get(t, 0)), 0, top_cap())
	plate_base = str(d.get("base", ""))
	plate_meat = int(d.get("pmeat", 0))
	plate_tops.clear()
	for t in d.get("ptops", []):
		plate_tops.append(str(t))
	plate_wrapped = bool(d.get("sarili", false))
	wrap_q = float(d.get("sq", 0.0))
	phase = str(d.get("faz", "hazirlik"))
	if not phase in ["hazirlik", "acik", "bitti"]:
		phase = "hazirlik"
	if d.has("bitti") and bool(d["bitti"]):
		phase = "bitti"
	if phase == "acik" and time_left <= 0.0:
		phase = "bitti"


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()


# ================= Dokular, malzemeler, modeller =================

func _tex(path: String) -> Texture2D:
	if texs.has(path):
		return texs[path]
	var src: Texture2D = load(path)
	var t: Texture2D = src
	if src:
		var img := src.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	texs[path] = t
	return t


func _mat(tex: String, tint: Color = Color.WHITE, tri: float = 0.0, alpha: bool = false, normal: String = "", rough: float = 0.85) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s|%s" % [tex, tint.to_html(), tri, alpha, normal, rough]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	if tex != "":
		m.albedo_texture = _tex(tex if tex.begins_with("res://") else "res://tex/%s.png" % tex)
	m.albedo_color = tint
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = _tex(normal)
	if tri > 0.0:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(tri, tri, tri)
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats[key] = m
	return m


func _ph(name: String, tint: Color = Color.WHITE, tri: float = 1.0, rough: float = 0.8) -> StandardMaterial3D:
	return _mat("res://tex/ph/%s_diff.jpg" % name, tint, tri, false, "res://tex/ph/%s_nor.jpg" % name, rough)


func _plain(c: Color, rough: float = 0.7) -> StandardMaterial3D:
	return _mat("", c, 0.0, false, "", rough)


func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _model(name: String) -> Node3D:
	if not models.has(name):
		models[name] = load("res://models/%s.glb" % name)
	var ps: PackedScene = models[name]
	return ps.instantiate() as Node3D


func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


func _first_material(n: Node3D) -> StandardMaterial3D:
	for mi in _meshes(n):
		var m := mi.mesh.surface_get_material(0)
		if m is StandardMaterial3D:
			var d: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
			mi.set_surface_override_material(0, d)
			return d
	return StandardMaterial3D.new()


func _replace_material(n: Node3D, mat_name: String, fallback_index: int, m: Material) -> void:
	for mi in _meshes(n):
		var done := false
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm and sm.resource_name.contains(mat_name):
				mi.set_surface_override_material(i, m)
				done = true
		if not done and fallback_index < mi.mesh.get_surface_count():
			mi.set_surface_override_material(fallback_index, m)


func _fill_tex(meat: bool, tops: Array) -> Texture2D:
	var key := str(meat) + ",".join(PackedStringArray(tops))
	if fill_cache.has(key):
		return fill_cache[key]
	var img := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var order: Array[String] = []
	if meat:
		order.append("et")
	for t in ["marul", "domates", "sogan"]:
		if tops.has(t):
			order.append(t)
	for t in order:
		if not fill_layers.has(t):
			var src: Texture2D = load("res://tex/fill_%s.png" % t)
			var li := src.get_image()
			if li.is_compressed():
				li.decompress()
			li.convert(Image.FORMAT_RGBA8)
			fill_layers[t] = li
		var layer: Image = fill_layers[t]
		img.blend_rect(layer, Rect2i(0, 0, 512, 256), Vector2i.ZERO)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	fill_cache[key] = tex
	return tex


func _fill_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _fill_quad(size: Vector2, tex: Texture2D, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = _fill_mat(tex)
	mi.position = pos
	mi.rotation_degrees = Vector3(-90, 0, 0)
	parent.add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, pos: Vector3, m: Material, parent: Node3D = null, seg: int = 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _sphere(r: float, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _capsule(r: float, h: float, pos: Vector3, m: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _flat(tex: String, size: float, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = _mat(tex, Color.WHITE, 0.0, true)
	mi.position = pos
	mi.rotation_degrees = Vector3(-90, rng.randf_range(0, 360), 0)
	parent.add_child(mi)
	return mi


func _pickable(id: String, pos: Vector3, size: Vector3, parent: Node3D = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("id", id)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	(parent if parent else self).add_child(body)
	return body


func _pan(pos: Vector3, size: Vector2, steel: Material) -> void:
	var y := COUNTER_Y
	_box(Vector3(size.x, 0.01, size.y), Vector3(pos.x, y + 0.005, pos.z), steel)
	_box(Vector3(size.x, PAN_DEPTH, 0.01), Vector3(pos.x, y + PAN_DEPTH / 2, pos.z - size.y / 2), steel)
	_box(Vector3(size.x, PAN_DEPTH, 0.01), Vector3(pos.x, y + PAN_DEPTH / 2, pos.z + size.y / 2), steel)
	_box(Vector3(0.01, PAN_DEPTH, size.y), Vector3(pos.x - size.x / 2, y + PAN_DEPTH / 2, pos.z), steel)
	_box(Vector3(0.01, PAN_DEPTH, size.y), Vector3(pos.x + size.x / 2, y + PAN_DEPTH / 2, pos.z), steel)


func _fill(pos: Vector3, size: Vector2, tex: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x - 0.02, 1.0, size.y - 0.02)
	mi.mesh = bm
	mi.material_override = _mat(tex, Color.WHITE, 4.0, false, "", 0.6)
	mi.position = Vector3(pos.x, COUNTER_Y, pos.z)
	add_child(mi)
	return mi


# ================= Ses ve buhar =================

func _sfx(name: String) -> void:
	if not sfx.has(name):
		return
	var p: AudioStreamPlayer = sfx[name]
	p.pitch_scale = rng.randf_range(0.93, 1.07)
	p.play()


func _build_audio() -> void:
	for n in ["kes", "dogra", "kasa", "zil", "yanlis", "birak"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://ses/%s.wav" % n)
		p.volume_db = -4.0
		add_child(p)
		sfx[n] = p
	var sz := AudioStreamPlayer3D.new()
	var st0: AudioStreamWAV = load("res://ses/cizirti.wav")
	var st := st0.duplicate() as AudioStreamWAV
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(st.get_length() * st.mix_rate)
	sz.stream = st
	sz.volume_db = -14.0
	sz.unit_size = 3.0
	sz.position = Vector3(P_DONER.x, COUNTER_Y + 0.6, P_DONER.z)
	add_child(sz)
	sz.play()


func _build_steam() -> void:
	var ps := CPUParticles3D.new()
	ps.amount = 18
	ps.lifetime = 2.6
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ps.emission_box_extents = Vector3(0.22, 0.4, 0.22)
	ps.direction = Vector3(0, 1, 0)
	ps.spread = 15.0
	ps.gravity = Vector3(0, 0.12, 0)
	ps.initial_velocity_min = 0.08
	ps.initial_velocity_max = 0.18
	ps.scale_amount_min = 0.6
	ps.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	ps.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	grad.add_point(0.25, Color(1, 1, 1, 0.22))
	ps.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.25, 0.25)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g2
	m.albedo_texture = gt
	q.material = m
	ps.mesh = q
	ps.position = Vector3(P_DONER.x, COUNTER_Y + 0.7, P_DONER.z)
	add_child(ps)


# ================= Sahne =================

func _build_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.96, 0.9)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 25, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)

	cam = Camera3D.new()
	cam.fov = 66
	add_child(cam)
	cam.position = Vector3(0.2, 2.1, -1.0)
	cam.look_at(Vector3(0.2, 0.95, 1.15))

	wall_mat = _ph("wall_tiles", Color(1.08, 1.08, 1.1), 0.7, 0.4).duplicate()
	var plaster := _ph("marble", Color(1.0, 0.98, 0.95), 0.5)
	_box(Vector3(10, 0.1, 12), Vector3(0, -0.05, 3), _ph("floor", Color.WHITE, 0.6, 0.5))
	_box(Vector3(0.2, 3.6, 12), Vector3(-4, 1.8, 3), wall_mat)
	_box(Vector3(0.2, 3.6, 12), Vector3(4, 1.8, 3), wall_mat)
	_box(Vector3(5.5, 3.6, 0.2), Vector3(-1.25, 1.8, 8.5), wall_mat)
	_box(Vector3(1.2, 3.6, 0.2), Vector3(3.4, 1.8, 8.5), wall_mat)
	_box(Vector3(1.6, 1.1, 0.2), Vector3(2.0, 3.05, 8.5), wall_mat)
	_box(Vector3(10, 3.6, 0.2), Vector3(0, 1.8, -2.2), wall_mat)
	_box(Vector3(10, 0.1, 12), Vector3(0, 3.6, 3), plaster)

	var sign_node := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 0.75)
	sign_node.mesh = q
	sign_node.material_override = _mat("sign")
	sign_node.position = Vector3(-1.0, 2.95, 8.38)
	sign_node.rotation_degrees = Vector3(0, 180, 0)
	add_child(sign_node)
	var menu := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(1.6, 1.0)
	menu.mesh = mq
	menu.material_override = _mat("menu")
	menu.position = Vector3(-2.6, 1.9, 8.38)
	menu.rotation_degrees = Vector3(0, 180, 0)
	add_child(menu)

	for x in [-1.3, 0.3, 1.6]:
		_cyl(0.06, 0.22, 0.18, Vector3(x, 3.1, 0.8), _plain(Color(0.15, 0.15, 0.15), 0.4))
		_sphere(0.06, Vector3(x, 3.0, 0.8), _glow(Color(1, 0.85, 0.6), 3.0))
		_cyl(0.005, 0.005, 0.5, Vector3(x, 3.35, 0.8), _plain(Color(0.1, 0.1, 0.1)))
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 2.9, 0.8)
		lamp.light_color = Color(1, 0.86, 0.65)
		lamp.light_energy = 0.9
		lamp.omni_range = 3.2
		add_child(lamp)

	var wood := _ph("wood", Color.WHITE, 1.2, 0.6)
	var steel := _mat("steel", Color.WHITE, 2.0, false, "", 0.35)
	steel.metallic = 0.6
	for x in [-2.6, 2.8]:
		_cyl(0.5, 0.5, 0.05, Vector3(x, 0.75, 5.0), wood, null, 32)
		_cyl(0.04, 0.04, 0.75, Vector3(x, 0.37, 5.0), steel)
		_cyl(0.25, 0.25, 0.02, Vector3(x, 0.01, 5.0), steel)

	_box(Vector3(4.4, 1.0, 0.95), Vector3(0, 0.5, 0.7), _ph("counter_tiles", Color(1.0, 0.35, 0.3), 1.2, 0.5))
	_box(Vector3(4.5, 0.06, 1.05), Vector3(0, COUNTER_Y - 0.03, 0.7), steel)

	# döner ocağı
	_box(Vector3(0.1, 1.6, 0.8), Vector3(-2.05, COUNTER_Y + 0.8, P_DONER.z), steel)
	var heat := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(0.6, 1.2)
	heat.mesh = hq
	heat.material_override = _glow(Color(1, 0.35, 0.05), 2.5)
	heat.position = Vector3(-1.99, COUNTER_Y + 0.85, P_DONER.z)
	heat.rotation_degrees = Vector3(0, 90, 0)
	add_child(heat)
	var glow := OmniLight3D.new()
	glow.position = Vector3(-1.8, COUNTER_Y + 0.8, P_DONER.z)
	glow.light_color = Color(1, 0.5, 0.2)
	glow.light_energy = 1.2
	glow.omni_range = 1.0
	add_child(glow)
	_cyl(0.02, 0.02, 1.75, Vector3(P_DONER.x, COUNTER_Y + 0.87, P_DONER.z), steel)
	_cyl(0.3, 0.3, 0.03, Vector3(P_DONER.x, COUNTER_Y + 0.015, P_DONER.z), steel, null, 40)
	_cyl(0.12, 0.12, 0.015, Vector3(P_DONER.x, COUNTER_Y + 1.25, P_DONER.z), steel)

	doner = _model("doner")
	doner.scale = Vector3.ONE * DONER_S
	doner.position = Vector3(P_DONER.x, COUNTER_Y + 0.56 * DONER_S + 0.04, P_DONER.z)
	add_child(doner)
	doner_mat = _first_material(doner)
	_pickable("doner", doner.position, Vector3(0.7, 1.1, 0.7))

	var blade := _mat("steel", Color(1.1, 1.1, 1.15), 0.0, false, "", 0.2)
	blade.metallic = 0.9
	knife = Node3D.new()
	_box(Vector3(0.42, 0.06, 0.004), Vector3(0.06, 0, 0), blade, knife)
	_box(Vector3(0.14, 0.035, 0.03), Vector3(-0.21, 0, 0), _plain(Color(0.12, 0.08, 0.05), 0.5), knife)
	knife.visible = false
	add_child(knife)

	# et küveti
	_pan(P_MEAT, MEAT_PAN, steel)
	meat_fill = _fill(P_MEAT, MEAT_PAN, "meat_pile")
	_pickable("meat", Vector3(P_MEAT.x, COUNTER_Y + 0.06, P_MEAT.z), Vector3(MEAT_PAN.x, 0.16, MEAT_PAN.y))

	for i in 8:
		var lvs := _model("lavas")
		lvs.position = Vector3(P_LAVAS.x, COUNTER_Y + 0.006 + i * 0.008, P_LAVAS.z)
		lvs.rotation.y = rng.randf_range(0, TAU)
		lvs.scale = Vector3(0.9, 1, 0.9)
		add_child(lvs)
	_pickable("lavas", Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z), Vector3(0.32, 0.16, 0.32))
	for i in 4:
		var br := _model("ekmek_tam")
		br.position = Vector3(P_EKMEK.x, COUNTER_Y + 0.015 + (i / 2) * 0.07, P_EKMEK.z - 0.055 + (i % 2) * 0.11)
		br.rotation.y = rng.randf_range(-0.12, 0.12)
		add_child(br)
	_pickable("ekmek", Vector3(P_EKMEK.x, COUNTER_Y + 0.07, P_EKMEK.z), Vector3(0.34, 0.2, 0.3))

	for t in TOPS:
		var p: Vector3 = P_TRAY[t]
		_pan(p, TOP_PAN, steel)
		top_fill[t] = _fill(p, TOP_PAN, PILE_TEX[t])
		_pickable(t, Vector3(p.x, COUNTER_Y + 0.06, p.z), Vector3(TOP_PAN.x, 0.16, TOP_PAN.y))

	_box(Vector3(0.6, 0.035, 0.38), Vector3(P_BOARD.x, COUNTER_Y + 0.018, P_BOARD.z), wood)
	board_items = Node3D.new()
	board_items.position = Vector3(P_BOARD.x, COUNTER_Y + 0.036, P_BOARD.z)
	add_child(board_items)
	_pickable("board", Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z), Vector3(0.62, 0.16, 0.4))

	_box(Vector3(0.58, 0.035, 0.32), Vector3(P_CUT.x, COUNTER_Y + 0.018, P_CUT.z), wood)
	for t in TOPS:
		var p: Vector3 = P_VEG[t]
		var r := 0.065 if t != "marul" else 0.08
		var veg := _sphere(r, Vector3(p.x, COUNTER_Y + 0.035 + r * 0.85, p.z), _mat(SKIN_TEX[t], Color.WHITE, 0.0, false, "", 0.4))
		veg.scale = Vector3(1, 0.85, 1)
		if t == "domates":
			_cyl(0.005, 0.005, 0.03, veg.position + Vector3(0, r * 0.85, 0), _plain(Color(0.2, 0.45, 0.15)))
		_pickable("veg_" + t, veg.position, Vector3(0.16, 0.18, 0.24))
	chop_knife = Node3D.new()
	_box(Vector3(0.03, 0.035, 0.12), Vector3(0, 0, -0.13), _plain(Color(0.12, 0.08, 0.05)), chop_knife)
	_box(Vector3(0.004, 0.07, 0.2), Vector3(0, -0.01, 0.05), blade, chop_knife)
	chop_knife.visible = false
	add_child(chop_knife)

	# otomatik doğrayıcı (mağazadan alınınca görünür)
	chopper_node = Node3D.new()
	chopper_node.position = Vector3(1.95, COUNTER_Y, 0.42)
	add_child(chopper_node)
	_box(Vector3(0.26, 0.28, 0.26), Vector3(0, 0.14, 0), _plain(Color(0.85, 0.2, 0.15), 0.4), chopper_node)
	_cyl(0.07, 0.09, 0.12, Vector3(0, 0.34, 0), steel, chopper_node)
	chopper_light = _glow(Color(0.2, 1, 0.3), 2.0)
	_sphere(0.02, Vector3(0.08, 0.22, -0.135), chopper_light, chopper_node)
	chopper_node.visible = false

	var bin_m := _mat("steel", Color(0.45, 0.55, 0.5), 2.0, false, "", 0.5)
	_cyl(0.15, 0.12, 0.34, Vector3(P_TRASH.x, COUNTER_Y + 0.17, P_TRASH.z), bin_m, null, 32)
	_cyl(0.155, 0.155, 0.02, Vector3(P_TRASH.x, COUNTER_Y + 0.34, P_TRASH.z), _plain(Color(0.1, 0.1, 0.1)), null, 32)
	_pickable("trash", Vector3(P_TRASH.x, COUNTER_Y + 0.2, P_TRASH.z), Vector3(0.36, 0.45, 0.36))

	_build_decor(wood, steel)


func _build_decor(wood: Material, steel: Material) -> void:
	# saksı bitkileri
	var bitki := Node3D.new()
	add_child(bitki)
	var pot := _plain(Color(0.72, 0.35, 0.2), 0.8)
	for p in [Vector3(-3.55, 0, 8.0), Vector3(3.55, 0, 2.4), Vector3(-3.55, 0, 2.4)]:
		_cyl(0.22, 0.16, 0.4, p + Vector3(0, 0.2, 0), pot, bitki)
		for k in 7:
			var leaf := _sphere(rng.randf_range(0.13, 0.2), p + Vector3(rng.randf_range(-0.15, 0.15), 0.5 + rng.randf_range(0, 0.45), rng.randf_range(-0.15, 0.15)),
				_plain(Color.from_hsv(rng.randf_range(0.27, 0.35), 0.65, rng.randf_range(0.35, 0.6)), 0.8), bitki)
			leaf.scale = Vector3(1, 1.3, 1)
	decor["bitki"] = bitki
	# neon tabela
	var neon := Node3D.new()
	add_child(neon)
	var pink := _glow(Color(1, 0.2, 0.6), 4.0)
	var cyan := _glow(Color(0.2, 0.9, 1.0), 4.0)
	_box(Vector3(3.1, 0.04, 0.04), Vector3(-1.0, 3.35, 8.36), pink, neon)
	_box(Vector3(3.1, 0.04, 0.04), Vector3(-1.0, 2.55, 8.36), pink, neon)
	_box(Vector3(0.04, 0.84, 0.04), Vector3(0.55, 2.95, 8.36), cyan, neon)
	_box(Vector3(0.04, 0.84, 0.04), Vector3(-2.55, 2.95, 8.36), cyan, neon)
	var nl := OmniLight3D.new()
	nl.position = Vector3(-1.0, 2.95, 7.9)
	nl.light_color = Color(1, 0.4, 0.75)
	nl.light_energy = 1.5
	nl.omni_range = 3.0
	neon.add_child(nl)
	decor["tabela"] = neon
	# masa ve sandalyeler
	var masa := Node3D.new()
	add_child(masa)
	var seat := _plain(Color(0.8, 0.15, 0.12), 0.5)
	for c in [Vector3(-2.4, 0, 3.2), Vector3(-0.6, 0, 6.6)]:
		_box(Vector3(1.0, 0.05, 0.7), c + Vector3(0, 0.75, 0), wood, masa)
		for sx in [-0.42, 0.42]:
			for sz in [-0.28, 0.28]:
				_cyl(0.025, 0.025, 0.75, c + Vector3(sx, 0.37, sz), steel, masa)
		for sz2 in [-0.6, 0.6]:
			for sx2 in [-0.25, 0.25]:
				var cp: Vector3 = c + Vector3(sx2, 0, sz2)
				_box(Vector3(0.36, 0.05, 0.36), cp + Vector3(0, 0.45, 0), seat, masa)
				_box(Vector3(0.36, 0.4, 0.04), cp + Vector3(0, 0.67, 0.18 * signf(sz2)), seat, masa)
				for lx in [-0.15, 0.15]:
					for lz in [-0.15, 0.15]:
						_cyl(0.015, 0.015, 0.45, cp + Vector3(lx, 0.22, lz), steel, masa)
	decor["masa"] = masa


func _apply_decor() -> void:
	for k in decor:
		(decor[k] as Node3D).visible = lvl(k) > 0
	wall_mat.albedo_color = Color(1.25, 1.05, 0.85) if lvl("boya") > 0 else Color(1.08, 1.08, 1.1)
	chopper_node.visible = lvl("dograyici") > 0


# ================= Görsel yenileme =================

func _meat_piece(parent: Node3D, pos: Vector3) -> Node3D:
	var p := _model("kiyma%d" % rng.randi_range(0, 2))
	p.position = pos
	p.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3))
	parent.add_child(p)
	return p


func _set_fill(fill: MeshInstance3D, level: float) -> void:
	if level <= 0.0:
		fill.visible = false
		return
	fill.visible = true
	var h := 0.006 + (PAN_DEPTH - 0.012) * minf(level, 1.0)
	fill.scale = Vector3(1, h, 1)
	fill.position.y = COUNTER_Y + 0.01 + h / 2.0


func _refresh_meat_tray() -> void:
	_set_fill(meat_fill, float(meat_count) / meat_cap())


func _refresh_top_tray(t: String) -> void:
	_set_fill(top_fill[t], float(top_counts[t]) / top_cap())


func _rebuild_board() -> void:
	for c in board_items.get_children():
		c.queue_free()
	if plate_base == "":
		return
	var filled := plate_meat > 0 or not plate_tops.is_empty()
	var ft := _fill_tex(plate_meat > 0, plate_tops)
	if plate_base == "Dürüm":
		if plate_wrapped:
			var d := _model("durum")
			_replace_material(d, "dolgu", 1, _fill_mat(ft))
			d.position = Vector3(0, 0.04, 0)
			d.rotation.y = 0.15
			board_items.add_child(d)
			return
		var lvs := _model("lavas")
		lvs.position = Vector3(0, 0.006, 0)
		board_items.add_child(lvs)
		if filled:
			_fill_quad(Vector2(0.28, 0.14), ft, Vector3(0, 0.016, 0), board_items)
	else:
		var alt := _model("ekmek_alt")
		alt.position = Vector3(0, 0.015, 0.06)
		board_items.add_child(alt)
		var ust := _model("ekmek_ust")
		ust.rotation_degrees = Vector3(180, 0, 0)
		ust.position = Vector3(0, 0.073, -0.08)
		board_items.add_child(ust)
		if filled:
			_fill_quad(Vector2(0.23, 0.1), ft, Vector3(0, 0.044, 0.06), board_items)


func _make_sandwich(parent: Node3D) -> void:
	var ft := _fill_tex(plate_meat > 0, plate_tops)
	if plate_base == "Dürüm":
		var d := _model("durum")
		_replace_material(d, "dolgu", 1, _fill_mat(ft))
		parent.add_child(d)
	else:
		var alt := _model("ekmek_alt")
		var ust := _model("ekmek_ust")
		ust.position.y = 0.014
		parent.add_child(alt)
		parent.add_child(ust)
		_fill_quad(Vector2(0.25, 0.13), ft, Vector3(0, 0.03, 0), parent)
		var top_q := _fill_quad(Vector2(0.25, 0.125), ft, Vector3(0, 0.035, 0), parent)
		top_q.rotation_degrees = Vector3(-90, 180, 0)


func _make_held(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"lavas":
			var lvs := _model("lavas")
			lvs.scale = Vector3(0.9, 1, 0.9)
			n.add_child(lvs)
		"ekmek":
			n.add_child(_model("ekmek_tam"))
		"meat":
			for k in 6:
				_meat_piece(n, Vector3(rng.randf_range(-0.04, 0.04), k * 0.008, rng.randf_range(-0.03, 0.03)))
		"board":
			_make_sandwich(n)
		_:
			for k in 4:
				_flat(TOP_TEX[kind], 0.08, Vector3(rng.randf_range(-0.03, 0.03), k * 0.004, rng.randf_range(-0.03, 0.03)), n)
	add_child(n)
	return n


# ================= Arayüz =================

func _label(size: int, dark: bool = false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	if dark:
		l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.06))
	else:
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.03))
		l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _flat_style(c: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _button(text: String, size: int, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _flat_style(col, 16))
	b.add_theme_stylebox_override("hover", _flat_style(col.lightened(0.1), 16))
	b.add_theme_stylebox_override("pressed", _flat_style(col.darkened(0.15), 16))
	b.add_theme_stylebox_override("disabled", _flat_style(Color(0.6, 0.6, 0.6), 16))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.9, 0.9, 0.9))
	b.pressed.connect(cb)
	return b


func _star_row(n: int, size: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(size * 0.2))
	for i in 3:
		var c := Control.new()
		c.custom_minimum_size = Vector2(size, size)
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 10:
			var r := size * (0.5 if k % 2 == 0 else 0.22)
			var a := -PI / 2 + k * PI / 5
			pts.append(Vector2(size / 2, size / 2) + Vector2(cos(a), sin(a)) * r)
		poly.polygon = pts
		poly.color = Color(1, 0.78, 0.1) if i < n else Color(0.75, 0.75, 0.75)
		c.add_child(poly)
		row.add_child(c)
	return row


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	ui_root = root

	var top := VBoxContainer.new()
	top.position = Vector2(24, 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	lbl_top = _label(38)
	lbl_msg = _label(28)
	top.add_child(lbl_top)
	top.add_child(lbl_msg)

	# hazırlık düğmeleri
	prep_box = HBoxContainer.new()
	prep_box.anchor_left = 1.0
	prep_box.anchor_right = 1.0
	prep_box.anchor_top = 1.0
	prep_box.anchor_bottom = 1.0
	prep_box.offset_left = -620
	prep_box.offset_right = -24
	prep_box.offset_top = -130
	prep_box.offset_bottom = -24
	prep_box.alignment = BoxContainer.ALIGNMENT_END
	prep_box.add_theme_constant_override("separation", 16)
	root.add_child(prep_box)
	var shop_b := _button("Mağaza", 34, Color(0.25, 0.45, 0.8), _open_shop)
	shop_b.custom_minimum_size = Vector2(220, 100)
	prep_box.add_child(shop_b)
	var open_b := _button("Dükkânı Aç", 40, Color(0.15, 0.65, 0.3), _open_day)
	open_b.custom_minimum_size = Vector2(320, 100)
	prep_box.add_child(open_b)

	# gün sonu paneli
	end_panel = PanelContainer.new()
	end_panel.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1, 0.97), 24))
	_center(end_panel, Vector2(760, 700))
	end_panel.visible = false
	root.add_child(end_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	end_panel.add_child(box)
	end_stars = HBoxContainer.new()
	end_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(end_stars)
	end_label = _label(30, true)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var b1 := _button("Mağaza", 34, Color(0.25, 0.45, 0.8), _open_shop)
	b1.custom_minimum_size = Vector2(240, 96)
	row.add_child(b1)
	var b2 := _button("Yeni gün", 36, Color(0.15, 0.65, 0.3), _next_day)
	b2.custom_minimum_size = Vector2(280, 96)
	row.add_child(b2)
	var r := Button.new()
	r.text = "Baştan başla"
	r.flat = true
	r.add_theme_font_size_override("font_size", 24)
	r.add_theme_color_override("font_color", Color(0.5, 0.3, 0.3))
	r.pressed.connect(_reset_game)
	box.add_child(r)

	# mağaza paneli
	shop_panel = PanelContainer.new()
	shop_panel.add_theme_stylebox_override("panel", _flat_style(Color(0.98, 0.96, 0.92, 0.99), 24))
	_center(shop_panel, Vector2(1100, 860))
	shop_panel.visible = false
	root.add_child(shop_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 12)
	shop_panel.add_child(sv)
	var head := HBoxContainer.new()
	sv.add_child(head)
	var title := _label(40, true)
	title.text = "Mağaza"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	shop_cash = _label(32, true)
	head.add_child(shop_cash)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 12)
	sv.add_child(tabs)
	for tab in [["gelistirme", "Geliştirmeler"], ["dekor", "Dekor"]]:
		var tb := _button(tab[1], 28, Color(0.55, 0.35, 0.2), _set_tab.bind(tab[0]))
		tb.custom_minimum_size = Vector2(240, 70)
		tabs.add_child(tb)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(scroll)
	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 10)
	scroll.add_child(shop_list)
	var close := _button("Kapat", 32, Color(0.6, 0.25, 0.2), _close_shop)
	close.custom_minimum_size = Vector2(0, 84)
	sv.add_child(close)


func _center(c: Control, size: Vector2) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = -size.x / 2
	c.offset_right = size.x / 2
	c.offset_top = -size.y / 2
	c.offset_bottom = size.y / 2


func _refresh_ui() -> void:
	match phase:
		"hazirlik":
			lbl_top.text = "Gün %d   ·   HAZIRLIK   ·   Kasa: %d TL" % [day, cash]
		"acik":
			lbl_top.text = "Gün %d   ·   %d sn   ·   Kasa: %d TL" % [day, ceili(time_left), cash]
		_:
			lbl_top.text = "Gün %d   ·   Kasa: %d TL" % [day, cash]
	prep_box.visible = phase == "hazirlik" and not shop_panel.visible


func _say(t: String) -> void:
	lbl_msg.text = t


func _float_text(text: String, col: Color, world: Vector3) -> void:
	var l := _label(44)
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ui_root.add_child(l)
	l.position = cam.unproject_position(world) - Vector2(80, 40)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 120.0, 1.3)
	tw.tween_property(l, "modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


# ================= Mağaza =================

func _open_shop() -> void:
	shop_panel.visible = true
	end_panel.visible = false
	_fill_shop()
	_refresh_ui()


func _close_shop() -> void:
	shop_panel.visible = false
	if phase == "bitti":
		end_panel.visible = true
	_refresh_ui()


func _set_tab(t: String) -> void:
	shop_tab = t
	_fill_shop()


func _price(k: String) -> int:
	var prices: Array = SHOP[k]["fiyat"]
	var l := lvl(k)
	return int(prices[l]) if l < prices.size() else -1


func _noop() -> void:
	pass


func _fill_shop() -> void:
	shop_cash.text = "Kasa: %d TL   ·   %d yıldız" % [cash, stars_total]
	for c in shop_list.get_children():
		c.queue_free()
	for k in SHOP:
		var it: Dictionary = SHOP[k]
		if it["kat"] != shop_tab:
			continue
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1), 14))
		shop_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var n := _label(30, true)
		var maxl: int = (it["fiyat"] as Array).size()
		n.text = str(it["ad"]) + (("   (seviye %d/%d)" % [lvl(k), maxl]) if maxl > 1 else "")
		v.add_child(n)
		var d := _label(22, true)
		d.text = str(it["acik"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_color_override("font_color", Color(0.4, 0.35, 0.3))
		v.add_child(d)
		var p := _price(k)
		var b: Button
		if p < 0:
			b = _button("Alındı", 28, Color(0.4, 0.6, 0.4), _noop)
			b.disabled = true
		elif day < int(it["gun"]):
			b = _button("Gün %d" % int(it["gun"]), 28, Color(0.5, 0.5, 0.5), _noop)
			b.disabled = true
		else:
			b = _button("%d TL" % p, 30, Color(0.9, 0.55, 0.1), _buy_click.bind(k))
			b.disabled = cash < p
		b.custom_minimum_size = Vector2(220, 80)
		h.add_child(b)


func _buy_click(k: String) -> void:
	_buy(k)


func _buy(k: String) -> bool:
	var p := _price(k)
	if p < 0 or cash < p or day < int(SHOP[k]["gun"]):
		return false
	cash -= p
	lv[k] = lvl(k) + 1
	_apply_decor()
	_refresh_meat_tray()
	for t in TOPS:
		_refresh_top_tray(t)
	_sfx("kasa")
	if shop_panel.visible:
		_fill_shop()
	_refresh_ui()
	_save()
	return true


# ================= Giriş =================

func _hit(screen: Vector2) -> Object:
	var from := cam.project_ray_origin(screen)
	var to := from + cam.project_ray_normal(screen) * 50.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return null
	return r["collider"]


func _hit_id(screen: Vector2) -> String:
	var c := _hit(screen)
	if c == null:
		return ""
	return str(c.get_meta("id", ""))


func _plane_point(screen: Vector2, y: float) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	if absf(n.y) < 0.0001:
		return o
	return o + n * ((y - o.y) / n.y)


func _unhandled_input(event: InputEvent) -> void:
	if phase == "bitti" or shop_panel.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion:
		_move(event.position)


func _press(pos: Vector2) -> void:
	var id := _hit_id(pos)
	if id == "doner":
		cutting = true
		cut_start_y = pos.y
		_place_knife(pos)
		knife.visible = true
		return
	if id.begins_with("veg_"):
		_chop(id.substr(4))
		return
	match id:
		"lavas", "ekmek":
			_start_drag(id, pos)
		"meat":
			if meat_count < PORTION:
				_say("Et küvetinde yeterli et yok, dönerden kes!")
				return
			meat_count -= PORTION
			_refresh_meat_tray()
			_start_drag(id, pos)
		"board":
			if plate_base == "":
				return
			if plate_meat == 0:
				_say("Önce et koy.")
				return
			if plate_base == "Dürüm" and not plate_wrapped:
				wrapping = true
				wrap_start = pos
				_say("Dürümü sarmak için parmağını düz bir şekilde yukarı kaydır!")
				return
			board_items.visible = false
			_start_drag(id, pos)
		"domates", "sogan", "marul":
			if top_counts[id] <= 0:
				_say("%s bitti! Kesme tahtasındakine dokun." % TOP_NAMES[id])
				return
			top_counts[id] -= 1
			_refresh_top_tray(id)
			_start_drag(id, pos)


func _start_drag(kind: String, pos: Vector2) -> void:
	dragging = kind
	held = _make_held(kind)
	held.position = _plane_point(pos, HOLD_Y)


func _move(pos: Vector2) -> void:
	if held:
		held.position = _plane_point(pos, HOLD_Y)
	elif wrapping:
		var p := clampf((wrap_start.y - pos.y) / 150.0, 0.0, 1.0)
		board_items.scale = Vector3(1, 1 + p * 2.0, 1 - 0.65 * p)
	elif cutting:
		_place_knife(pos)
		if pos.y - cut_start_y > 45.0:
			cut_start_y = pos.y
			_cut()


func _place_knife(pos: Vector2) -> void:
	var hh := 0.56 * DONER_S
	var top_p := doner.global_position + Vector3(0, hh, 0)
	var bot_p := doner.global_position - Vector3(0, hh, 0)
	var top_s := cam.unproject_position(top_p)
	var bot_s := cam.unproject_position(bot_p)
	var t := clampf(inverse_lerp(top_s.y, bot_s.y, pos.y), 0.0, 1.0)
	var to_cam := cam.global_position - doner.global_position
	to_cam.y = 0.0
	to_cam = to_cam.normalized()
	var center := top_p.lerp(bot_p, t)
	var radius := lerpf(0.32, 0.19, t) * DONER_S
	var side := to_cam.cross(Vector3.UP).normalized()
	var kb := Basis(side, Vector3.UP, to_cam).rotated(to_cam, -0.3)
	knife.global_transform = Transform3D(kb, center + to_cam * (radius + 0.015))


func _find_customer(pos: Vector2, hit: Object) -> Dictionary:
	if hit and hit.has_meta("cid"):
		var cid := int(hit.get_meta("cid"))
		for c in customers:
			if c["id"] == cid and c["state"] == "bekleyen":
				return c
	var best: Dictionary = {}
	var bd := 260.0
	for c in customers:
		if c["state"] != "bekleyen":
			continue
		var s := cam.unproject_position((c["node"] as Node3D).global_position + Vector3(0, 1.1, 0))
		var dd := s.distance_to(pos)
		if dd < bd:
			bd = dd
			best = c
	return best


func _release(pos: Vector2) -> void:
	if cutting:
		cutting = false
		knife.visible = false
	if wrapping:
		wrapping = false
		board_items.scale = Vector3.ONE
		var dy := wrap_start.y - pos.y
		if dy >= 110.0:
			wrap_q = clampf(1.0 - absf(pos.x - wrap_start.x) / dy * 1.6, 0.0, 1.0)
			plate_wrapped = true
			_rebuild_board()
			_sfx("birak")
			var msg := "Mükemmel sarma!" if wrap_q > 0.8 else ("Güzel sarma" if wrap_q > 0.5 else "Biraz dağınık oldu")
			_float_text(msg, Color(1, 0.95, 0.5), P_BOARD + Vector3(0, COUNTER_Y + 0.25, 0))
			_say("Dürüm hazır! Müşteriye sürükle.")
		else:
			_say("Biraz daha yukarı kaydır.")
		return
	if not held:
		return
	var kind := dragging
	held.queue_free()
	held = null
	dragging = ""
	var hit := _hit(pos)
	var target := "" if hit == null else str(hit.get_meta("id", ""))
	var ground := _plane_point(pos, COUNTER_Y)
	var on_board := target == "board" or (absf(ground.x - P_BOARD.x) < 0.38 and absf(ground.z - P_BOARD.z) < 0.28)
	var on_trash := target == "trash"
	if kind == "board":
		board_items.visible = true
		if on_trash:
			_say("Çöpe atıldı.")
			_clear_plate()
			return
		var c := _find_customer(pos, hit)
		if c.is_empty():
			if target == "customer" or ground.z > 1.2:
				_say("Bekleyen müşteri yok.")
			return
		var fly := _make_held("board")
		fly.position = _plane_point(pos, HOLD_Y)
		var tw := create_tween()
		tw.tween_property(fly, "position", (c["node"] as Node3D).position + Vector3(0.25, 1.0, -0.15), 0.25)
		tw.tween_callback(fly.queue_free)
		_serve(c)
		return
	if on_board and _add_to_board(kind):
		return
	if on_trash:
		_say("Çöpe atıldı.")
		return
	_put_back(kind)


func _put_back(kind: String) -> void:
	if kind == "meat":
		meat_count = mini(meat_cap(), meat_count + PORTION)
		_refresh_meat_tray()
	elif TOPS.has(kind):
		top_counts[kind] = mini(top_cap(), top_counts[kind] + 1)
		_refresh_top_tray(kind)


func _add_to_board(kind: String) -> bool:
	if plate_wrapped:
		_say("Dürüm sarıldı, artık bir şey eklenemez.")
		_put_back(kind)
		return true
	if kind == "lavas" or kind == "ekmek":
		if plate_base != "":
			_say("Tahtada zaten ekmek var.")
			return false
		plate_base = "Dürüm" if kind == "lavas" else "Ekmek"
		cash -= 5
	elif kind == "meat":
		if plate_base == "":
			_say("Önce lavaş ya da ekmek koy.")
			_put_back(kind)
			return true
		if plate_meat >= 1:
			_say("Et zaten konuldu.")
			_put_back(kind)
			return true
		plate_meat = 1
	else:
		if plate_base == "":
			_say("Önce lavaş ya da ekmek koy.")
			_put_back(kind)
			return true
		if plate_tops.has(kind):
			_say("Bundan zaten var.")
			_put_back(kind)
			return true
		plate_tops.append(kind)
	_rebuild_board()
	_refresh_ui()
	_sfx("birak")
	return true


func _clear_plate() -> void:
	plate_base = ""
	plate_meat = 0
	plate_tops.clear()
	plate_wrapped = false
	wrap_q = 0.0
	_rebuild_board()


# ================= Kesme ve doğrama =================

func _cut() -> void:
	if cut_cd > 0.0:
		return
	if meat_count >= meat_cap():
		_say("Et küveti dolu.")
		return
	cut_cd = CUT_COOLDOWN
	var gain := 1 + lvl("bicak")
	meat_count = mini(meat_cap(), meat_count + gain)
	cash -= 3
	_sfx("kes")
	var piece := Node3D.new()
	for k in 2 + gain:
		_meat_piece(piece, Vector3(rng.randf_range(-0.03, 0.03), k * 0.008, 0))
	add_child(piece)
	piece.global_position = knife.global_position
	var tw := create_tween()
	tw.tween_property(piece, "global_position", Vector3(P_MEAT.x + rng.randf_range(-0.1, 0.1), COUNTER_Y + 0.08, P_MEAT.z), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(piece.queue_free)
	tw.tween_callback(_refresh_meat_tray)
	_say("Et: %d / %d  (bir porsiyon %d parça)" % [meat_count, meat_cap(), PORTION])
	_refresh_ui()


func _chop(t: String) -> void:
	if chopping:
		return
	if top_counts[t] >= top_cap():
		_say("%s küveti zaten dolu." % TOP_NAMES[t])
		return
	chopping = true
	cash -= 10
	_say("%s doğranıyor..." % TOP_NAMES[t])
	var p: Vector3 = P_VEG[t]
	chop_knife.visible = true
	chop_knife.position = Vector3(p.x, COUNTER_Y + 0.25, p.z)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(chop_knife, "position:y", COUNTER_Y + 0.1, 0.08)
		tw.tween_callback(_sfx.bind("dogra"))
		tw.tween_property(chop_knife, "position:y", COUNTER_Y + 0.25, 0.08)
		tw.tween_property(chop_knife, "position:z", p.z - 0.04 + i * 0.015, 0.02)
	tw.tween_callback(_chop_done.bind(t))
	_refresh_ui()


func _chop_done(t: String) -> void:
	chop_knife.visible = false
	top_counts[t] = mini(top_cap(), top_counts[t] + 5)
	_refresh_top_tray(t)
	chopping = false
	_say("%s küvetine eklendi (%d / %d)." % [TOP_NAMES[t], top_counts[t], top_cap()])


# ================= Oyun döngüsü =================

func _open_day() -> void:
	if phase != "hazirlik":
		return
	phase = "acik"
	time_left = DAY_LEN
	spawn_in = 1.5
	_sfx("zil")
	_say("Dükkân açıldı! Müşteriler geliyor.")
	_refresh_ui()
	_save()


func _process(delta: float) -> void:
	doner.rotate_y(delta * 0.6)
	_update_bubbles()
	if phase == "bitti":
		return
	cut_cd = maxf(0.0, cut_cd - delta)
	var pale := cut_cd / CUT_COOLDOWN
	doner_mat.albedo_color = Color(1.0 + 0.25 * pale, 1.0 + 0.22 * pale, 1.0 + 0.15 * pale)
	if phase == "acik":
		time_left -= delta
		_update_customers(delta)
		_update_chopper(delta)
		if time_left <= 0.0:
			_end_day()
			return
	save_timer += delta
	if save_timer > 5.0:
		save_timer = 0.0
		_save()
	_refresh_ui()


func _update_chopper(delta: float) -> void:
	if lvl("dograyici") == 0:
		return
	chopper_t += delta
	chopper_light.emission_energy_multiplier = 1.0 + 2.0 * absf(sin(chopper_t * 4.0))
	if chopper_t < 4.0:
		return
	chopper_t = 0.0
	var best := ""
	for t in TOPS:
		if top_counts[t] < top_cap() and (best == "" or top_counts[t] < top_counts[best]):
			best = t
	if best != "":
		top_counts[best] += 1
		_refresh_top_tray(best)


# ================= Müşteriler =================

func _max_customers() -> int:
	return mini(3, 1 + (day + 1) / 2)


func _random_order() -> Dictionary:
	var tops: Array = []
	for t in TOPS:
		if rng.randf() < 0.55:
			tops.append(t)
	return {"base": "Dürüm" if rng.randf() < 0.55 else "Ekmek", "tops": tops}


func _pick_type() -> Dictionary:
	var total := 0
	for t in CTYPES:
		total += int(t["w"])
	var r := rng.randi_range(1, total)
	for t in CTYPES:
		r -= int(t["w"])
		if r <= 0:
			return t
	return CTYPES[0]


func _free_spot() -> int:
	var used: Array = []
	for c in customers:
		if c["state"] != "giden":
			used.append(c["spot"])
	var free: Array = []
	for i in SPOTS.size():
		if not used.has(i):
			free.append(i)
	if free.is_empty():
		return -1
	return free[rng.randi_range(0, free.size() - 1)]


func _make_bubble() -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1, 0.95), 18))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	ui_root.add_child(panel)
	ui_root.move_child(panel, 0)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bv)
	var soz := _label(20, true)
	soz.add_theme_color_override("font_color", Color(0.45, 0.4, 0.38))
	soz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(soz)
	var text := _label(28, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(text)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(200, 14)
	bar.max_value = 1.0
	bar.step = 0.001
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := _flat_style(Color(0.85, 0.85, 0.85), 7)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	var fill := _flat_style(Color(0.2, 0.75, 0.3), 7)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bv.add_child(bar)
	return {"panel": panel, "soz": soz, "text": text, "bar": bar, "fill": fill}


func _order_text(c: Dictionary) -> String:
	var names: Array[String] = []
	for t in c["tops"]:
		names.append(str(TOP_NAMES[t]).to_lower())
	var tops_text: String = "sade" if names.is_empty() else ", ".join(PackedStringArray(names))
	return "%s\n%s" % [c["base"], tops_text]


func _build_person(n: Node3D) -> void:
	var shirt := _mat("fabric", Color.from_hsv(rng.randf(), 0.55, 0.8), 0.0, false, "", 0.9)
	var pants := _mat("fabric", Color.from_hsv(0.6, rng.randf_range(0.2, 0.5), rng.randf_range(0.2, 0.45)), 0.0, false, "", 0.9)
	var skin_tones := [Color(0.95, 0.78, 0.62), Color(0.86, 0.65, 0.48), Color(0.72, 0.52, 0.36), Color(0.55, 0.38, 0.26)]
	var skin := _plain(skin_tones[rng.randi() % skin_tones.size()])
	var hair := _plain(Color(0.12, 0.08, 0.05) if rng.randf() < 0.7 else Color(0.6, 0.6, 0.6), 0.9)
	_capsule(0.09, 0.85, Vector3(-0.11, 0.43, 0), pants, n)
	_capsule(0.09, 0.85, Vector3(0.11, 0.43, 0), pants, n)
	_box(Vector3(0.14, 0.07, 0.24), Vector3(-0.11, 0.035, -0.04), _plain(Color(0.1, 0.1, 0.1)), n)
	_box(Vector3(0.14, 0.07, 0.24), Vector3(0.11, 0.035, -0.04), _plain(Color(0.1, 0.1, 0.1)), n)
	var torso := _capsule(0.22, 0.75, Vector3(0, 1.1, 0), shirt, n)
	torso.scale = Vector3(1, 1, 0.75)
	_capsule(0.065, 0.62, Vector3(-0.29, 1.07, 0), shirt, n)
	_capsule(0.065, 0.62, Vector3(0.29, 1.07, 0), shirt, n)
	_sphere(0.06, Vector3(-0.29, 0.74, 0), skin, n)
	_sphere(0.06, Vector3(0.29, 0.74, 0), skin, n)
	_cyl(0.06, 0.07, 0.08, Vector3(0, 1.5, 0), skin, n)
	_sphere(0.15, Vector3(0, 1.64, 0), skin, n)
	_sphere(0.03, Vector3(0, 1.63, -0.15), skin, n)
	var white := _plain(Color(0.98, 0.98, 0.98))
	var black := _plain(Color(0.05, 0.05, 0.05))
	for sx in [-0.055, 0.055]:
		_sphere(0.022, Vector3(sx, 1.68, -0.13), white, n)
		_sphere(0.012, Vector3(sx, 1.68, -0.148), black, n)
	var h := _sphere(0.158, Vector3(0, 1.7, 0.02), hair, n)
	h.scale = Vector3(1, 0.75, 1)
	if rng.randf() < 0.4:
		_box(Vector3(0.1, 0.018, 0.02), Vector3(0, 1.58, -0.145), hair, n)
	if rng.randf() < 0.3:
		var capm := _plain(Color.from_hsv(rng.randf(), 0.7, 0.7))
		_cyl(0.165, 0.165, 0.08, Vector3(0, 1.77, 0), capm, n)
		_box(Vector3(0.2, 0.015, 0.12), Vector3(0, 1.74, -0.2), capm, n)


func _spawn_customer() -> Dictionary:
	var spot := _free_spot()
	if spot < 0:
		return {}
	var ty: Dictionary = _pick_type()
	var order := _random_order()
	if ty["ad"] == "Müdavim":
		if regular_order.is_empty():
			regular_order = order
		order = {"base": regular_order.get("base", "Dürüm"), "tops": (regular_order.get("tops", []) as Array).duplicate()}
	var n := Node3D.new()
	_build_person(n)
	cid_next += 1
	var body := _pickable("customer", Vector3(0, 0.95, 0), Vector3(0.7, 1.9, 0.5), n)
	body.set_meta("cid", cid_next)
	n.position = DOOR_SPOT
	add_child(n)
	_sfx("zil")
	var sz: Array = ty["soz"]
	var p := maxf(30.0, 55.0 - day * 1.5) * float(ty["sabir"])
	var c := {
		"id": cid_next, "node": n, "spot": spot, "target": Vector3(SPOTS[spot], 0, SPOT_Z), "type": ty,
		"base": order["base"], "tops": order["tops"], "patience": p, "max": p, "state": "gelen",
		"line": sz[rng.randi_range(0, sz.size() - 1)], "degis": ty["ad"] == "Mızmız", "ui": _make_bubble(),
	}
	customers.append(c)
	return c


func _update_customers(delta: float) -> void:
	var active := 0
	for c in customers:
		if c["state"] != "giden":
			active += 1
	spawn_in -= delta
	if spawn_in <= 0.0 and active < _max_customers():
		_spawn_customer()
		spawn_in = rng.randf_range(5.0, 10.0) * maxf(0.5, 1.0 - day * 0.04)
	var gone: Array = []
	for c in customers:
		var n: Node3D = c["node"]
		var tgt: Vector3 = c["target"]
		match c["state"]:
			"gelen":
				n.position = n.position.move_toward(tgt, delta * 2.0)
				n.position.y = absf(sin(n.position.z * 6.0)) * 0.03
				if n.position.distance_to(tgt) < 0.05:
					n.position = tgt
					c["state"] = "bekleyen"
					(c["ui"]["soz"] as Label).text = c["line"]
					(c["ui"]["text"] as Label).text = _order_text(c)
			"bekleyen":
				c["patience"] -= delta
				if c["degis"] and c["patience"] < c["max"] * 0.6:
					c["degis"] = false
					var t: String = TOPS[rng.randi_range(0, 2)]
					var tops: Array = c["tops"]
					if tops.has(t):
						tops.erase(t)
					else:
						tops.append(t)
					(c["ui"]["soz"] as Label).text = "Aa, fikrimi değiştirdim!"
					(c["ui"]["text"] as Label).text = _order_text(c)
					_sfx("yanlis")
				if c["patience"] <= 0.0:
					lost += 1
					_say("Bir müşteri beklemekten sıkılıp gitti!")
					c["state"] = "giden"
			"giden":
				n.position = n.position.move_toward(DOOR_SPOT, delta * 2.4)
				n.position.y = absf(sin(n.position.z * 6.0)) * 0.03
				if n.position.distance_to(DOOR_SPOT) < 0.1:
					gone.append(c)
	for c in gone:
		(c["node"] as Node3D).queue_free()
		(c["ui"]["panel"] as Control).queue_free()
		customers.erase(c)


func _update_bubbles() -> void:
	for c in customers:
		var panel: PanelContainer = c["ui"]["panel"]
		if c["state"] != "bekleyen" or phase != "acik":
			panel.visible = false
			continue
		var head := (c["node"] as Node3D).global_position + Vector3(0, 2.05, 0)
		if cam.is_position_behind(head):
			panel.visible = false
			continue
		panel.visible = true
		var r: float = clampf(c["patience"] / c["max"], 0.0, 1.0)
		(c["ui"]["bar"] as ProgressBar).value = r
		(c["ui"]["fill"] as StyleBoxFlat).bg_color = Color(0.2, 0.75, 0.3) if r > 0.5 else (Color(1, 0.7, 0.1) if r > 0.25 else Color(0.9, 0.2, 0.15))
		var s := cam.unproject_position(head)
		panel.position = s - Vector2(panel.size.x / 2.0, panel.size.y)


func _serve(c: Dictionary) -> void:
	var err := 0
	if plate_base != c["base"]:
		err += 1
	var want: Array = c["tops"]
	for t in TOPS:
		if plate_tops.has(t) != want.has(t):
			err += 1
	var price := 120 if c["base"] == "Dürüm" else 100
	var pay := 0
	var tip := 0
	var world := (c["node"] as Node3D).position + Vector3(0, 2.2, 0)
	if err == 0:
		pay = price
		var ratio: float = c["patience"] / c["max"]
		var tip_rate: float = 0.1 * ratio + float(c["type"]["bahsis"]) + decor_bonus()
		tip = int(price * tip_rate)
		if plate_base == "Dürüm":
			tip += int(20.0 * wrap_q)
		_sfx("kasa")
		_float_text("+%d TL" % (pay + tip), Color(0.4, 1, 0.4), world)
		_say("Eline sağlık! %d TL + %d TL bahşiş" % [pay, tip])
	elif err == 1:
		pay = int(price * 0.6)
		_sfx("yanlis")
		_float_text("Yanlış! +%d TL" % pay, Color(1, 0.8, 0.3), world)
		_say("Sipariş biraz yanlış... +%d TL" % pay)
	else:
		pay = int(price * 0.3)
		_sfx("yanlis")
		_float_text("Çok yanlış! +%d TL" % pay, Color(1, 0.4, 0.3), world)
		_say("Sipariş yanlış! +%d TL" % pay)
	cash += pay + tip
	earned += pay
	tips += tip
	served += 1
	c["state"] = "giden"
	_clear_plate()
	_refresh_ui()
	_save()


# ================= Gün sonu =================

func _rent() -> int:
	return 150 + day * 25


func _target() -> int:
	return 300 + day * 60


func _end_day() -> void:
	phase = "bitti"
	time_left = 0.0
	if held:
		held.queue_free()
		held = null
		dragging = ""
	wrapping = false
	cutting = false
	board_items.visible = true
	board_items.scale = Vector3.ONE
	knife.visible = false
	for c in customers:
		(c["node"] as Node3D).queue_free()
		(c["ui"]["panel"] as Control).queue_free()
	customers.clear()
	var s := 0
	if served >= 2:
		s += 1
	if earned + tips >= _target():
		s += 1
	if lost == 0 and served >= 3:
		s += 1
	last_stars = s
	stars_total += s
	cash -= _rent()
	_show_end()
	_save()


func _show_end() -> void:
	for ch in end_stars.get_children():
		ch.queue_free()
	end_stars.add_child(_star_row(last_stars, 90))
	end_label.text = "Gün %d bitti\n\nServis: %d   ·   Kaçan: %d\nSatış: %d TL   ·   Bahşiş: %d TL\nHedef: %d TL\nKira: -%d TL\nKasa: %d TL   ·   Toplam yıldız: %d" % [
		day, served, lost, earned, tips, _target(), _rent(), cash, stars_total]
	end_panel.visible = true
	_refresh_ui()


func _next_day() -> void:
	day += 1
	earned = 0
	tips = 0
	served = 0
	lost = 0
	time_left = DAY_LEN
	phase = "hazirlik"
	meat_count = 0
	for t in TOPS:
		top_counts[t] = 0
		_refresh_top_tray(t)
	_refresh_meat_tray()
	_clear_plate()
	end_panel.visible = false
	shop_panel.visible = false
	_refresh_ui()
	_say("Gün %d: hazırlık zamanı! Küvetleri doldur, sonra dükkânı aç." % day)
	_save()


func _reset_game() -> void:
	day = 0
	cash = 0
	lv.clear()
	stars_total = 0
	last_stars = 0
	regular_order = {}
	_apply_decor()
	_next_day()
	_say("Yeni dükkân açıldı! Önce hazırlık yap.")


# ================= Otomatik test (sadece derlemede çalışır) =================

func _scr(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func _selftest() -> void:
	for i in 5:
		await get_tree().physics_frame
	assert(phase == "hazirlik", "hazırlık ile başlamadı")
	assert(meat_count == 0 and top_counts["domates"] == 0, "küvetler boş değil")
	var board_s := _scr(Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z))
	var d := _scr(doner.global_position)
	for i in PORTION:
		cut_cd = 0.0
		_press(d)
		_move(d + Vector2(0, 60))
		_release(d + Vector2(0, 60))
	assert(meat_count == PORTION, "kesme çalışmadı: %d" % meat_count)
	var vp: Vector3 = P_VEG["domates"]
	_press(_scr(Vector3(vp.x, COUNTER_Y + 0.1, vp.z)))
	await get_tree().create_timer(1.9).timeout
	assert(top_counts["domates"] == 5, "doğrama çalışmadı")
	_press(_scr(Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z)))
	assert(dragging == "lavas", "lavaş tutulamadı: '%s'" % dragging)
	_move(board_s)
	_release(board_s)
	assert(plate_base == "Dürüm", "lavaş tahtaya konmadı")
	_press(_scr(Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z)))
	_release(board_s)
	assert(plate_meat == 1 and meat_count == 0, "et konmadı")
	var tp: Vector3 = P_TRAY["domates"]
	_press(_scr(Vector3(tp.x, COUNTER_Y + 0.05, tp.z)))
	_release(board_s)
	assert(plate_tops.has("domates"), "domates konmadı")
	_press(board_s)
	assert(wrapping, "sarma başlamadı")
	_move(board_s - Vector2(0, 200))
	_release(board_s - Vector2(0, 200))
	assert(plate_wrapped and wrap_q > 0.9, "sarma çalışmadı")
	_open_day()
	assert(phase == "acik", "dükkân açılmadı")
	var c := _spawn_customer()
	assert(not c.is_empty(), "müşteri gelmedi")
	(c["node"] as Node3D).position = c["target"]
	c["state"] = "bekleyen"
	c["base"] = "Dürüm"
	c["tops"] = ["domates"]
	for i in 3:
		await get_tree().physics_frame
	var before := cash
	_press(board_s)
	assert(dragging == "board", "dürüm tutulamadı")
	var cs := _scr((c["target"] as Vector3) + Vector3(0, 1.0, 0))
	_move(cs)
	_release(cs)
	assert(cash > before, "servis çalışmadı")
	assert(c["state"] == "giden", "müşteri gitmedi")
	var c2 := _spawn_customer()
	var c3 := _spawn_customer()
	assert(not c2.is_empty() and not c3.is_empty(), "birden fazla müşteri gelmedi")
	cash = 5000
	assert(_buy("kuvet") and lvl("kuvet") == 1, "mağaza çalışmadı")
	assert(meat_cap() == 18, "küvet büyümedi")
	_buy("bitki")
	assert((decor["bitki"] as Node3D).visible, "dekor görünmedi")
	selftest = false
	_save()
	var saved_day := day
	day = 99
	lv.clear()
	_load()
	assert(day == saved_day and lvl("kuvet") == 1, "kayıt yüklenmedi")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	selftest = true
	for i in 20:
		await get_tree().process_frame
	_end_day()
	assert(phase == "bitti" and customers.is_empty(), "gün bitmedi")
	_open_shop()
	_set_tab("dekor")
	_close_shop()
	_next_day()
	assert(phase == "hazirlik" and meat_count == 0, "yeni gün hazırlıkla başlamadı")
	print("SELFTEST OK")
	get_tree().quit()
