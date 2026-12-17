# Döner Dükkânı 3D - Godot 4 örnek oyun (sürüm 4: Blender modelleri, sesler, buhar).
# Oyuncu tezgâhın arkasında durur:
#  - Dönerin üstünde parmağını aşağı kaydırarak et keser; et, et küvetine dolar.
#  - Lavaş/ekmek, et ve malzemeleri sürükleyip tahtaya bırakarak dürüm hazırlar.
#  - Hazır dürümü tahtadan alıp müşteriye sürükler.
#  - Malzeme küveti azalınca kesme tahtasındaki sebzeye dokunur, sebze doğranır ve küvet dolar.
#  - Yanlış hazırlanan dürümü çöp kutusuna sürükler.
#  - Oyun kendini kaydeder; kapatıp açınca kaldığın yerden devam eder.
extends Node3D

const SAVE_PATH := "user://kayit.json"
const DAY_LEN := 90.0
const COUNTER_Y := 1.08
const HOLD_Y := 1.2
const MEAT_CAP := 8
const TOP_CAP := 10
const PAN_DEPTH := 0.08
const TOPS := ["domates", "sogan", "marul"]
const TOP_NAMES := {"domates": "Domates", "sogan": "Soğan", "marul": "Marul"}
const TOP_TEX := {"domates": "tomato_slice", "sogan": "onion_ring", "marul": "lettuce_leaf"}
const PILE_TEX := {"domates": "tomato_pile", "sogan": "onion_pile", "marul": "lettuce_pile"}
const SKIN_TEX := {"domates": "tomato_skin", "sogan": "onion_skin", "marul": "lettuce_skin"}

# Tezgâh üstündeki yerler (x, z)
const P_DONER := Vector3(-1.3, 0, 0.6)
const P_MEAT := Vector3(-0.6, 0, 0.45)
const MEAT_PAN := Vector2(0.44, 0.3)
const P_LAVAS := Vector3(-0.68, 0, 0.95)
const P_EKMEK := Vector3(-0.22, 0, 0.95)
const P_BOARD := Vector3(0.1, 0, 0.5)
const P_TRAY := {"domates": Vector3(0.35, 0, 0.95), "sogan": Vector3(0.75, 0, 0.95), "marul": Vector3(1.15, 0, 0.95)}
const TOP_PAN := Vector2(0.34, 0.26)
const P_CUT := Vector3(1.45, 0, 0.45)
const P_VEG := {"domates": Vector3(1.29, 0, 0.45), "sogan": Vector3(1.45, 0, 0.45), "marul": Vector3(1.62, 0, 0.45)}
const P_TRASH := Vector3(1.9, 0, 0.95)
const COUNTER_SPOT := Vector3(0.3, 0, 1.75)
const DOOR_SPOT := Vector3(2.8, 0, 7.5)

var day := 1
var cash := 0
var earned := 0
var served := 0
var lost := 0
var time_left := DAY_LEN
var running := true
var day_over := false
var rng := RandomNumberGenerator.new()
var save_timer := 0.0
var selftest := false

var meat_count := 3
var top_counts := {"domates": TOP_CAP, "sogan": TOP_CAP, "marul": TOP_CAP}
var doner_ready := 1.0
var chopping := false

# tahtadaki dürüm
var plate_base := ""
var plate_meat := 0
var plate_tops: Array[String] = []

# sürükleme ve kesme
var dragging := ""
var held: Node3D = null
var cutting := false
var cut_start_y := 0.0

var customer: Dictionary = {}
var spawn_in := 2.0

var cam: Camera3D
var mats := {}
var texs := {}
var doner: Node3D
var models := {}
var fill_cache := {}
var fill_layers := {}
var sfx := {}
var ui_root: Control
var doner_mat: StandardMaterial3D
var knife: Node3D
var chop_knife: Node3D
var meat_fill: MeshInstance3D
var top_fill := {}
var board_items: Node3D
var lbl_top: Label
var lbl_msg: Label
var bubble: PanelContainer
var bubble_text: Label
var bubble_bar: ProgressBar
var bubble_fill: StyleBoxFlat
var end_panel: PanelContainer
var end_label: Label


func _ready() -> void:
	rng.randomize()
	selftest = "selftest" in OS.get_cmdline_user_args()
	_build_world()
	_build_ui()
	_build_audio()
	_build_steam()
	if not selftest:
		_load()
	_refresh_meat_tray()
	for t in TOPS:
		_refresh_top_tray(t)
	_rebuild_board()
	_refresh_ui()
	if day_over:
		_show_end()
	else:
		_say("Döneri aşağı kaydırarak kes, malzemeleri tahtaya sürükle.")
	if selftest:
		_selftest.call_deferred()


# ================= Kayıt =================

func _save() -> void:
	if selftest:
		return
	var d := {
		"day": day, "cash": cash, "time_left": time_left, "earned": earned, "served": served,
		"lost": lost, "meat": meat_count, "tops": top_counts, "base": plate_base,
		"pmeat": plate_meat, "ptops": plate_tops, "bitti": day_over,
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
	served = int(d.get("served", 0))
	lost = int(d.get("lost", 0))
	meat_count = clampi(int(d.get("meat", 3)), 0, MEAT_CAP)
	var tops_d = d.get("tops", {})
	if typeof(tops_d) == TYPE_DICTIONARY:
		for t in TOPS:
			top_counts[t] = clampi(int(tops_d.get(t, TOP_CAP)), 0, TOP_CAP)
	plate_base = str(d.get("base", ""))
	plate_meat = int(d.get("pmeat", 0))
	plate_tops.clear()
	for t in d.get("ptops", []):
		plate_tops.append(str(t))
	day_over = bool(d.get("bitti", false))
	if day_over or time_left <= 0.0:
		day_over = true
		running = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()


# ================= Dokular ve malzemeler =================

func _tex(path: String) -> Texture2D:
	# dokuyu mipmap'lerle yükler: uzaktan bakınca titremez, keskin görünür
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
		m.normal_scale = 1.0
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
	# Poly Haven CC0 dokusu (renk + normal haritası)
	return _mat("res://tex/ph/%s_diff.jpg" % name, tint, tri, false, "res://tex/ph/%s_nor.jpg" % name, rough)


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
	# kesilmiş et ve malzemeler, tek bir doku olarak üst üste bindirilir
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


func _sfx(name: String) -> void:
	if not sfx.has(name):
		return
	var p: AudioStreamPlayer = sfx[name]
	p.pitch_scale = rng.randf_range(0.93, 1.07)
	p.play()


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
	ps.emission_box_extents = Vector3(0.25, 0.4, 0.25)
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
	ps.position = Vector3(P_DONER.x, COUNTER_Y + 0.75, P_DONER.z)
	add_child(ps)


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


func _pickable(id: String, pos: Vector3, size: Vector3, parent: Node3D = null) -> void:
	var body := StaticBody3D.new()
	body.set_meta("id", id)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	(parent if parent else self).add_child(body)


func _pan(pos: Vector3, size: Vector2, steel: Material) -> void:
	# paslanmaz çelik küvet: taban + dört kenar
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

	var wall := _ph("wall_tiles", Color(1.08, 1.08, 1.1), 0.7, 0.4)
	var plaster := _ph("marble", Color(1.0, 0.98, 0.95), 0.5)
	_box(Vector3(10, 0.1, 12), Vector3(0, -0.05, 3), _ph("floor", Color.WHITE, 0.6, 0.5))
	_box(Vector3(0.2, 3.6, 12), Vector3(-4, 1.8, 3), wall)
	_box(Vector3(0.2, 3.6, 12), Vector3(4, 1.8, 3), wall)
	_box(Vector3(5.5, 3.6, 0.2), Vector3(-1.25, 1.8, 8.5), wall)
	_box(Vector3(1.2, 3.6, 0.2), Vector3(3.4, 1.8, 8.5), wall)
	_box(Vector3(1.6, 1.1, 0.2), Vector3(2.0, 3.05, 8.5), wall)
	_box(Vector3(10, 3.6, 0.2), Vector3(0, 1.8, -2.2), wall)
	_box(Vector3(10, 0.1, 12), Vector3(0, 3.6, 3), plaster)

	# tabela ve menü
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

	# tavan lambaları
	for x in [-1.3, 0.3, 1.6]:
		var shade := _cyl(0.06, 0.22, 0.18, Vector3(x, 3.1, 0.8), _mat("", Color(0.15, 0.15, 0.15), 0.0, false, "", 0.4))
		var bulb_m := StandardMaterial3D.new()
		bulb_m.emission_enabled = true
		bulb_m.emission = Color(1, 0.85, 0.6)
		bulb_m.emission_energy_multiplier = 3.0
		_sphere(0.06, Vector3(x, 3.0, 0.8), bulb_m)
		_cyl(0.005, 0.005, 0.5, Vector3(x, 3.35, 0.8), _mat("", Color(0.1, 0.1, 0.1)))
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 2.9, 0.8)
		lamp.light_color = Color(1, 0.86, 0.65)
		lamp.light_energy = 0.9
		lamp.omni_range = 3.2
		lamp.shadow_enabled = false
		add_child(lamp)

	var wood := _ph("wood", Color.WHITE, 1.2, 0.6)
	var steel := _mat("steel", Color.WHITE, 2.0, false, "", 0.35)
	steel.metallic = 0.6
	for x in [-2.6, 2.8]:
		_cyl(0.5, 0.5, 0.05, Vector3(x, 0.75, 5.0), wood, null, 32)
		_cyl(0.04, 0.04, 0.75, Vector3(x, 0.37, 5.0), steel)
		_cyl(0.25, 0.25, 0.02, Vector3(x, 0.01, 5.0), steel)

	# tezgâh: kırmızı fayanslı gövde, çelik üst
	_box(Vector3(4.3, 1.0, 0.95), Vector3(0, 0.5, 0.7), _ph("counter_tiles", Color(1.0, 0.35, 0.3), 1.2, 0.5))
	_box(Vector3(4.4, 0.06, 1.05), Vector3(0, COUNTER_Y - 0.03, 0.7), steel)

	# döner ocağı (solda) ve şiş
	_box(Vector3(0.1, 1.6, 0.8), Vector3(-1.88, COUNTER_Y + 0.8, P_DONER.z), steel)
	var heat := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(0.6, 1.2)
	heat.mesh = hq
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(1, 0.4, 0.1)
	hm.emission_enabled = true
	hm.emission = Color(1, 0.35, 0.05)
	hm.emission_energy_multiplier = 2.5
	heat.material_override = hm
	heat.position = Vector3(-1.82, COUNTER_Y + 0.85, P_DONER.z)
	heat.rotation_degrees = Vector3(0, 90, 0)
	add_child(heat)
	var glow := OmniLight3D.new()
	glow.position = Vector3(-1.6, COUNTER_Y + 0.8, P_DONER.z)
	glow.light_color = Color(1, 0.5, 0.2)
	glow.light_energy = 1.2
	glow.omni_range = 1.0
	add_child(glow)
	_cyl(0.02, 0.02, 1.75, Vector3(P_DONER.x, COUNTER_Y + 0.87, P_DONER.z), steel)
	_cyl(0.32, 0.32, 0.03, Vector3(P_DONER.x, COUNTER_Y + 0.015, P_DONER.z), steel, null, 40)
	_cyl(0.12, 0.12, 0.015, Vector3(P_DONER.x, COUNTER_Y + 1.25, P_DONER.z), steel)

	doner = _model("doner")
	doner.position = Vector3(P_DONER.x, COUNTER_Y + 0.64, P_DONER.z)
	add_child(doner)
	doner_mat = _first_material(doner)
	_pickable("doner", doner.position, Vector3(0.75, 1.2, 0.75))

	# döner bıçağı: uzun, yatay ağız, yan açılı
	var blade := _mat("steel", Color(1.1, 1.1, 1.15), 0.0, false, "", 0.2)
	blade.metallic = 0.9
	knife = Node3D.new()
	_box(Vector3(0.42, 0.06, 0.004), Vector3(0.06, 0, 0), blade, knife)
	_box(Vector3(0.14, 0.035, 0.03), Vector3(-0.21, 0, 0), _mat("", Color(0.12, 0.08, 0.05), 0.0, false, "", 0.5), knife)
	knife.visible = false
	add_child(knife)

	# et küveti
	_pan(P_MEAT, MEAT_PAN, steel)
	meat_fill = _fill(P_MEAT, MEAT_PAN, "meat_pile")
	_pickable("meat", Vector3(P_MEAT.x, COUNTER_Y + 0.06, P_MEAT.z), Vector3(MEAT_PAN.x, 0.16, MEAT_PAN.y))

	# lavaş yığını ve ekmekler
	for i in 8:
		var lv := _model("lavas")
		lv.position = Vector3(P_LAVAS.x, COUNTER_Y + 0.006 + i * 0.008, P_LAVAS.z)
		lv.rotation.y = rng.randf_range(0, TAU)
		lv.scale = Vector3(0.9, 1, 0.9)
		add_child(lv)
	_pickable("lavas", Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z), Vector3(0.34, 0.16, 0.34))
	for i in 4:
		var br := _model("ekmek_tam")
		br.position = Vector3(P_EKMEK.x, COUNTER_Y + 0.015 + (i / 2) * 0.07, P_EKMEK.z - 0.055 + (i % 2) * 0.11)
		br.rotation.y = rng.randf_range(-0.12, 0.12)
		add_child(br)
	_pickable("ekmek", Vector3(P_EKMEK.x, COUNTER_Y + 0.07, P_EKMEK.z), Vector3(0.36, 0.2, 0.32))

	# malzeme küvetleri
	for t in TOPS:
		var p: Vector3 = P_TRAY[t]
		_pan(p, TOP_PAN, steel)
		top_fill[t] = _fill(p, TOP_PAN, PILE_TEX[t])
		_pickable(t, Vector3(p.x, COUNTER_Y + 0.06, p.z), Vector3(TOP_PAN.x, 0.16, TOP_PAN.y))

	# hazırlama tahtası
	_box(Vector3(0.6, 0.035, 0.38), Vector3(P_BOARD.x, COUNTER_Y + 0.018, P_BOARD.z), wood)
	board_items = Node3D.new()
	board_items.position = Vector3(P_BOARD.x, COUNTER_Y + 0.036, P_BOARD.z)
	add_child(board_items)
	_pickable("board", Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z), Vector3(0.62, 0.16, 0.4))

	# kesme tahtası ve bütün sebzeler
	_box(Vector3(0.58, 0.035, 0.32), Vector3(P_CUT.x, COUNTER_Y + 0.018, P_CUT.z), wood)
	for t in TOPS:
		var p: Vector3 = P_VEG[t]
		var r := 0.065 if t != "marul" else 0.08
		var veg := _sphere(r, Vector3(p.x, COUNTER_Y + 0.035 + r * 0.85, p.z), _mat(SKIN_TEX[t], Color.WHITE, 0.0, false, "", 0.4))
		veg.scale = Vector3(1, 0.85, 1)
		if t == "domates":
			_cyl(0.005, 0.005, 0.03, veg.position + Vector3(0, r * 0.85, 0), _mat("", Color(0.2, 0.45, 0.15)))
		_pickable("veg_" + t, veg.position, Vector3(0.17, 0.18, 0.24))
	chop_knife = Node3D.new()
	_box(Vector3(0.03, 0.035, 0.12), Vector3(0, 0, -0.13), _mat("", Color(0.12, 0.08, 0.05)), chop_knife)
	_box(Vector3(0.004, 0.07, 0.2), Vector3(0, -0.01, 0.05), blade, chop_knife)
	chop_knife.visible = false
	add_child(chop_knife)

	# çöp kutusu
	var bin_m := _mat("steel", Color(0.45, 0.55, 0.5), 2.0, false, "", 0.5)
	_cyl(0.16, 0.13, 0.34, Vector3(P_TRASH.x, COUNTER_Y + 0.17, P_TRASH.z), bin_m, null, 32)
	_cyl(0.165, 0.165, 0.02, Vector3(P_TRASH.x, COUNTER_Y + 0.34, P_TRASH.z), _mat("", Color(0.1, 0.1, 0.1)), null, 32)
	_pickable("trash", Vector3(P_TRASH.x, COUNTER_Y + 0.2, P_TRASH.z), Vector3(0.4, 0.45, 0.4))


# ================= Görsel yenileme =================

func _meat_piece(parent: Node3D, pos: Vector3) -> Node3D:
	var p := _model("kiyma%d" % rng.randi_range(0, 2))
	p.position = pos
	p.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3))
	parent.add_child(p)
	return p


func _set_fill(fill: MeshInstance3D, level: float) -> void:
	# küvetteki malzeme seviyesi: doldukça yükselir
	if level <= 0.0:
		fill.visible = false
		return
	fill.visible = true
	var h := 0.006 + (PAN_DEPTH - 0.012) * level
	fill.scale = Vector3(1, h, 1)
	fill.position.y = COUNTER_Y + 0.01 + h / 2.0


func _refresh_meat_tray() -> void:
	_set_fill(meat_fill, float(meat_count) / MEAT_CAP)


func _refresh_top_tray(t: String) -> void:
	_set_fill(top_fill[t], float(top_counts[t]) / TOP_CAP)


func _rebuild_board() -> void:
	for c in board_items.get_children():
		c.queue_free()
	if plate_base == "":
		return
	var filled := plate_meat > 0 or not plate_tops.is_empty()
	var ft := _fill_tex(plate_meat > 0, plate_tops)
	if plate_base == "Dürüm":
		var lv := _model("lavas")
		lv.position = Vector3(0, 0.006, 0)
		board_items.add_child(lv)
		if filled:
			_fill_quad(Vector2(0.27, 0.13), ft, Vector3(0, 0.016, 0), board_items)
	else:
		# ekmek ortadan açılmış: alt yarı içi yukarıda, üst yarı yanına kapak gibi açılmış
		var alt := _model("ekmek_alt")
		alt.position = Vector3(0, 0.015, 0.06)
		board_items.add_child(alt)
		var ust := _model("ekmek_ust")
		ust.rotation_degrees = Vector3(180, 0, 0)
		ust.position = Vector3(0, 0.073, -0.08)
		board_items.add_child(ust)
		if filled:
			_fill_quad(Vector2(0.22, 0.085), ft, Vector3(0, 0.044, 0.06), board_items)


func _make_sandwich(parent: Node3D) -> void:
	var ft := _fill_tex(plate_meat > 0, plate_tops)
	if plate_base == "Dürüm":
		var d := _model("durum")
		_replace_material(d, "dolgu", 1, _fill_mat(ft))
		parent.add_child(d)
	else:
		var alt := _model("ekmek_alt")
		var ust := _model("ekmek_ust")
		ust.position.y = 0.012
		parent.add_child(alt)
		parent.add_child(ust)
		_fill_quad(Vector2(0.24, 0.125), ft, Vector3(0, 0.03, 0), parent)
		var top_q := _fill_quad(Vector2(0.24, 0.12), ft, Vector3(0, 0.034, 0), parent)
		top_q.rotation_degrees = Vector3(-90, 180, 0)


func _make_held(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"lavas":
			var lv := _model("lavas")
			lv.scale = Vector3(0.9, 1, 0.9)
			n.add_child(lv)
		"ekmek":
			n.add_child(_model("ekmek_tam"))
		"meat":
			for k in 5:
				_meat_piece(n, Vector3(rng.randf_range(-0.04, 0.04), k * 0.008, rng.randf_range(-0.03, 0.03)))
		"board":
			_make_sandwich(n)
		_:
			for k in 3:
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
	lbl_top = _label(40)
	lbl_msg = _label(30)
	top.add_child(lbl_top)
	top.add_child(lbl_msg)

	# müşterinin sipariş balonu (ekranda, müşterinin başının üstünde)
	bubble = PanelContainer.new()
	bubble.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1, 0.95), 18))
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.visible = false
	root.add_child(bubble)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(bv)
	bubble_text = _label(30, true)
	bubble_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(bubble_text)
	bubble_bar = ProgressBar.new()
	bubble_bar.show_percentage = false
	bubble_bar.custom_minimum_size = Vector2(220, 16)
	bubble_bar.max_value = 1.0
	bubble_bar.step = 0.001
	bubble_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := _flat_style(Color(0.85, 0.85, 0.85), 8)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	bubble_fill = _flat_style(Color(0.2, 0.75, 0.3), 8)
	bubble_fill.content_margin_top = 0
	bubble_fill.content_margin_bottom = 0
	bubble_bar.add_theme_stylebox_override("background", bg)
	bubble_bar.add_theme_stylebox_override("fill", bubble_fill)
	bv.add_child(bubble_bar)

	end_panel = PanelContainer.new()
	end_panel.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1, 0.97), 24))
	end_panel.anchor_left = 0.5
	end_panel.anchor_right = 0.5
	end_panel.anchor_top = 0.5
	end_panel.anchor_bottom = 0.5
	end_panel.offset_left = -360
	end_panel.offset_right = 360
	end_panel.offset_top = -280
	end_panel.offset_bottom = 280
	end_panel.visible = false
	root.add_child(end_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	end_panel.add_child(box)
	end_label = _label(34, true)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_label)
	var b := Button.new()
	b.text = "Yeni gün"
	b.custom_minimum_size = Vector2(300, 100)
	b.add_theme_font_size_override("font_size", 38)
	b.pressed.connect(_next_day)
	box.add_child(b)
	var r := Button.new()
	r.text = "Baştan başla"
	r.flat = true
	r.add_theme_font_size_override("font_size", 26)
	r.pressed.connect(_reset_game)
	box.add_child(r)


func _refresh_ui() -> void:
	lbl_top.text = "Gün %d   ·   %d sn   ·   Kasa: %d TL" % [day, ceili(time_left), cash]


func _say(t: String) -> void:
	lbl_msg.text = t


func _update_bubble() -> void:
	if customer.is_empty() or customer["state"] != "bekleyen":
		bubble.visible = false
		return
	var n: Node3D = customer["node"]
	var head := n.global_position + Vector3(0, 2.05, 0)
	if cam.is_position_behind(head):
		bubble.visible = false
		return
	bubble.visible = true
	var r: float = clampf(customer["patience"] / customer["max"], 0.0, 1.0)
	bubble_bar.value = r
	bubble_fill.bg_color = Color(0.2, 0.75, 0.3) if r > 0.5 else (Color(1, 0.7, 0.1) if r > 0.25 else Color(0.9, 0.2, 0.15))
	var s := cam.unproject_position(head)
	bubble.position = s - Vector2(bubble.size.x / 2.0, bubble.size.y)


# ================= Giriş: kesme ve sürükle-bırak =================

func _hit_id(screen: Vector2) -> String:
	var from := cam.project_ray_origin(screen)
	var to := from + cam.project_ray_normal(screen) * 50.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return ""
	var c: Object = r["collider"]
	return str(c.get_meta("id", ""))


func _plane_point(screen: Vector2, y: float) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	if absf(n.y) < 0.0001:
		return o
	return o + n * ((y - o.y) / n.y)


func _unhandled_input(event: InputEvent) -> void:
	if not running:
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
			if meat_count <= 0:
				_say("Et küveti boş, dönerden kes.")
				return
			meat_count -= 1
			_refresh_meat_tray()
			_start_drag(id, pos)
		"board":
			if plate_base == "":
				return
			if plate_meat == 0:
				_say("Önce et koy.")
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
	elif cutting:
		_place_knife(pos)
		if pos.y - cut_start_y > 60.0:
			cut_start_y = pos.y
			_cut()


func _place_knife(pos: Vector2) -> void:
	# bıçak dönerin kameraya bakan yüzünde, yatay ağızla ve hafif yan açıyla durur
	var top_p := doner.global_position + Vector3(0, 0.52, 0)
	var bot_p := doner.global_position - Vector3(0, 0.52, 0)
	var top_s := cam.unproject_position(top_p)
	var bot_s := cam.unproject_position(bot_p)
	var t := clampf(inverse_lerp(top_s.y, bot_s.y, pos.y), 0.0, 1.0)
	var to_cam := cam.global_position - doner.global_position
	to_cam.y = 0.0
	to_cam = to_cam.normalized()
	var center := top_p.lerp(bot_p, t)
	var radius := lerpf(0.32, 0.19, t)
	var side := to_cam.cross(Vector3.UP).normalized()
	var kb := Basis(side, Vector3.UP, to_cam).rotated(to_cam, -0.3)
	knife.global_transform = Transform3D(kb, center + to_cam * (radius + 0.015))


func _release(pos: Vector2) -> void:
	if cutting:
		cutting = false
		knife.visible = false
	if not held:
		return
	var kind := dragging
	held.queue_free()
	held = null
	dragging = ""
	var target := _hit_id(pos)
	var ground := _plane_point(pos, COUNTER_Y)
	var on_board := target == "board" or (absf(ground.x - P_BOARD.x) < 0.38 and absf(ground.z - P_BOARD.z) < 0.28)
	var on_trash := target == "trash"
	var to_customer := target == "customer" or ground.z > 1.2
	if kind == "board":
		board_items.visible = true
		if on_trash:
			_say("Dürüm çöpe atıldı.")
			_clear_plate()
		elif to_customer:
			if not customer.is_empty() and customer["state"] == "bekleyen":
				var fly := _make_held("board")
				fly.position = _plane_point(pos, HOLD_Y)
				var tw := create_tween()
				tw.tween_property(fly, "position", COUNTER_SPOT + Vector3(0.25, 1.0, -0.15), 0.25)
				tw.tween_callback(fly.queue_free)
			_serve()
		return
	if on_board and _add_to_board(kind):
		return
	if on_trash:
		_say("Çöpe atıldı.")
		return
	_put_back(kind)


func _put_back(kind: String) -> void:
	if kind == "meat":
		meat_count += 1
		_refresh_meat_tray()
	elif TOPS.has(kind):
		top_counts[kind] += 1
		_refresh_top_tray(kind)


func _add_to_board(kind: String) -> bool:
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
	_rebuild_board()


# ================= Döner kesme ve doğrama =================

func _cut() -> void:
	if doner_ready < 1.0:
		_say("Dış yüzey daha pişmedi, biraz bekle.")
		return
	if meat_count >= MEAT_CAP:
		_say("Et küveti dolu.")
		return
	doner_ready = 0.0
	meat_count += 1
	_sfx("kes")
	cash -= 10
	var piece := Node3D.new()
	for k in 4:
		_meat_piece(piece, Vector3(rng.randf_range(-0.03, 0.03), k * 0.008, 0))
	add_child(piece)
	piece.global_position = knife.global_position
	var tw := create_tween()
	tw.tween_property(piece, "global_position", Vector3(P_MEAT.x, COUNTER_Y + 0.08, P_MEAT.z), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(piece.queue_free)
	tw.tween_callback(_refresh_meat_tray)
	_say("Et kesildi!")
	_refresh_ui()


func _chop(t: String) -> void:
	if chopping:
		return
	if top_counts[t] >= TOP_CAP:
		_say("%s küveti zaten dolu." % TOP_NAMES[t])
		return
	chopping = true
	cash -= 15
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
	top_counts[t] = TOP_CAP
	_refresh_top_tray(t)
	chopping = false
	_say("%s küveti doldu." % TOP_NAMES[t])


# ================= Oyun döngüsü =================

func _process(delta: float) -> void:
	doner.rotate_y(delta * 0.6)
	_update_bubble()
	if not running:
		return
	time_left -= delta
	doner_ready = minf(1.0, doner_ready + delta / 2.5)
	var pale := 1.0 - doner_ready
	doner_mat.albedo_color = Color(1.0 + 0.3 * pale, 1.0 + 0.28 * pale, 1.0 + 0.2 * pale)
	_update_customer(delta)
	save_timer += delta
	if save_timer > 5.0:
		save_timer = 0.0
		_save()
	if time_left <= 0.0:
		_end_day()
	_refresh_ui()


# ================= Müşteri =================

func _spawn_customer() -> void:
	var n := Node3D.new()
	var shirt := _mat("fabric", Color.from_hsv(rng.randf(), 0.55, 0.8), 0.0, false, "", 0.9)
	var pants := _mat("fabric", Color.from_hsv(0.6, rng.randf_range(0.2, 0.5), rng.randf_range(0.2, 0.45)), 0.0, false, "", 0.9)
	var skin_tones := [Color(0.95, 0.78, 0.62), Color(0.86, 0.65, 0.48), Color(0.72, 0.52, 0.36), Color(0.55, 0.38, 0.26)]
	var skin := _mat("", skin_tones[rng.randi() % skin_tones.size()], 0.0, false, "", 0.7)
	var hair := _mat("", Color(0.12, 0.08, 0.05) if rng.randf() < 0.7 else Color(0.6, 0.6, 0.6), 0.0, false, "", 0.9)
	_capsule(0.09, 0.85, Vector3(-0.11, 0.43, 0), pants, n)
	_capsule(0.09, 0.85, Vector3(0.11, 0.43, 0), pants, n)
	_box(Vector3(0.14, 0.07, 0.24), Vector3(-0.11, 0.035, -0.04), _mat("", Color(0.1, 0.1, 0.1)), n)
	_box(Vector3(0.14, 0.07, 0.24), Vector3(0.11, 0.035, -0.04), _mat("", Color(0.1, 0.1, 0.1)), n)
	var torso := _capsule(0.22, 0.75, Vector3(0, 1.1, 0), shirt, n)
	torso.scale = Vector3(1, 1, 0.75)
	_capsule(0.065, 0.62, Vector3(-0.29, 1.07, 0), shirt, n)
	_capsule(0.065, 0.62, Vector3(0.29, 1.07, 0), shirt, n)
	_sphere(0.06, Vector3(-0.29, 0.74, 0), skin, n)
	_sphere(0.06, Vector3(0.29, 0.74, 0), skin, n)
	_cyl(0.06, 0.07, 0.08, Vector3(0, 1.5, 0), skin, n)
	_sphere(0.15, Vector3(0, 1.64, 0), skin, n)
	_sphere(0.03, Vector3(0, 1.63, -0.15), skin, n)
	var white := _mat("", Color(0.98, 0.98, 0.98))
	var black := _mat("", Color(0.05, 0.05, 0.05))
	for sx in [-0.055, 0.055]:
		_sphere(0.022, Vector3(sx, 1.68, -0.13), white, n)
		_sphere(0.012, Vector3(sx, 1.68, -0.148), black, n)
	var h := _sphere(0.158, Vector3(0, 1.7, 0.02), hair, n)
	h.scale = Vector3(1, 0.75, 1)
	if rng.randf() < 0.4:
		var m := _box(Vector3(0.1, 0.018, 0.02), Vector3(0, 1.58, -0.145), hair, n)
		m.rotation_degrees = Vector3(0, 0, 0)
	if rng.randf() < 0.3:
		var capm := _mat("", Color.from_hsv(rng.randf(), 0.7, 0.7))
		_cyl(0.165, 0.165, 0.08, Vector3(0, 1.77, 0), capm, n)
		_box(Vector3(0.2, 0.015, 0.12), Vector3(0, 1.74, -0.2), capm, n)
	_pickable("customer", Vector3(0, 0.95, 0), Vector3(0.7, 1.9, 0.5), n)

	var tops: Array[String] = []
	for t in TOPS:
		if rng.randf() < 0.5:
			tops.append(t)
	var base := "Dürüm" if rng.randf() < 0.55 else "Ekmek"
	n.position = DOOR_SPOT
	add_child(n)
	_sfx("zil")
	var p := maxf(24.0, 45.0 - day * 1.5)
	customer = {"node": n, "base": base, "tops": tops, "patience": p, "max": p, "state": "gelen"}


func _order_text() -> String:
	var names: Array[String] = []
	for t in customer["tops"]:
		names.append(TOP_NAMES[t].to_lower())
	var tops_text: String = "sade" if names.is_empty() else ", ".join(PackedStringArray(names))
	return "%s\n%s" % [customer["base"], tops_text]


func _update_customer(delta: float) -> void:
	if customer.is_empty():
		spawn_in -= delta
		if spawn_in <= 0.0:
			_spawn_customer()
		return
	var n: Node3D = customer["node"]
	match customer["state"]:
		"gelen":
			n.position = n.position.move_toward(COUNTER_SPOT, delta * 2.0)
			n.position.y = absf(sin(time_left * 9.0)) * 0.03
			if n.position.distance_to(COUNTER_SPOT) < 0.05:
				n.position = COUNTER_SPOT
				customer["state"] = "bekleyen"
				bubble_text.text = _order_text()
				_say("Müşteri sipariş verdi!")
		"bekleyen":
			customer["patience"] -= delta
			if customer["patience"] <= 0.0:
				lost += 1
				_say("Müşteri beklemekten sıkılıp gitti!")
				customer["state"] = "giden"
		"giden":
			n.position = n.position.move_toward(DOOR_SPOT, delta * 2.4)
			n.position.y = absf(sin(time_left * 9.0)) * 0.03
			if n.position.distance_to(DOOR_SPOT) < 0.1:
				n.queue_free()
				customer = {}
				spawn_in = rng.randf_range(1.0, 3.0)


func _serve() -> void:
	if customer.is_empty() or customer["state"] != "bekleyen":
		_say("Bekleyen müşteri yok.")
		return
	var err := 0
	if plate_base != customer["base"]:
		err += 1
	var want: Array = customer["tops"]
	for t in TOPS:
		if plate_tops.has(t) != want.has(t):
			err += 1
	var price := 120 if customer["base"] == "Dürüm" else 100
	var pay := 0
	if err == 0:
		pay = price + int(25.0 * customer["patience"] / customer["max"])
		_say("Eline sağlık! +%d TL" % pay)
		_sfx("kasa")
		_float_text("+%d TL" % pay, Color(0.4, 1, 0.4), COUNTER_SPOT + Vector3(0, 2.1, 0))
	elif err == 1:
		pay = int(price * 0.6)
		_say("Sipariş biraz yanlış... +%d TL" % pay)
		_sfx("yanlis")
		_float_text("Yanlış! +%d TL" % pay, Color(1, 0.8, 0.3), COUNTER_SPOT + Vector3(0, 2.1, 0))
	else:
		pay = int(price * 0.3)
		_say("Sipariş yanlış! +%d TL" % pay)
		_sfx("yanlis")
		_float_text("Çok yanlış! +%d TL" % pay, Color(1, 0.4, 0.3), COUNTER_SPOT + Vector3(0, 2.1, 0))
	cash += pay
	earned += pay
	served += 1
	customer["state"] = "giden"
	_clear_plate()
	_refresh_ui()
	_save()


func _end_day() -> void:
	running = false
	day_over = true
	time_left = 0.0
	if held:
		held.queue_free()
		held = null
		dragging = ""
	board_items.visible = true
	knife.visible = false
	_show_end()
	_save()


func _show_end() -> void:
	var rent := 200 + day * 30
	end_label.text = "Gün %d bitti\n\nServis: %d   Kaçan: %d\nSatış: %d TL\nKira: %d TL\nKasa: %d TL" % [day, served, lost, earned, rent, cash - rent]
	end_panel.visible = true


func _next_day() -> void:
	cash -= 200 + day * 30
	day += 1
	earned = 0
	served = 0
	lost = 0
	time_left = DAY_LEN
	day_over = false
	_clear_plate()
	if not customer.is_empty():
		(customer["node"] as Node3D).queue_free()
		customer = {}
	spawn_in = 1.5
	end_panel.visible = false
	running = true
	_refresh_ui()
	_say("Gün %d başladı!" % day)
	_save()


func _reset_game() -> void:
	day = 1
	cash = 0
	earned = 0
	served = 0
	lost = 0
	time_left = DAY_LEN
	day_over = false
	meat_count = 3
	for t in TOPS:
		top_counts[t] = TOP_CAP
		_refresh_top_tray(t)
	_refresh_meat_tray()
	_clear_plate()
	if not customer.is_empty():
		(customer["node"] as Node3D).queue_free()
		customer = {}
	spawn_in = 1.5
	end_panel.visible = false
	running = true
	_refresh_ui()
	_say("Yeni dükkân açıldı!")
	_save()


# ================= Otomatik test (sadece derlemede çalışır) =================
# "godot --headless -- selftest" ile açılınca oyunu kendi kendine oynatır.

func _scr(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func _selftest() -> void:
	for i in 5:
		await get_tree().physics_frame
	var board_s := _scr(Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z))
	var d := _scr(doner.global_position)
	_press(d)
	_move(d + Vector2(0, 100))
	_release(d + Vector2(0, 100))
	assert(meat_count == 4, "kesme çalışmadı: %d" % meat_count)
	_press(_scr(Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z)))
	assert(dragging == "lavas", "lavaş tutulamadı: '%s'" % dragging)
	_move(board_s)
	_release(board_s)
	assert(plate_base == "Dürüm", "lavaş tahtaya konmadı")
	_press(_scr(Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z)))
	_release(board_s)
	assert(plate_meat == 1, "et konmadı")
	var tp: Vector3 = P_TRAY["domates"]
	_press(_scr(Vector3(tp.x, COUNTER_Y + 0.05, tp.z)))
	assert(top_counts["domates"] == TOP_CAP - 1, "domates alınamadı")
	_release(board_s)
	assert(plate_tops.has("domates"), "domates konmadı")
	var vp: Vector3 = P_VEG["domates"]
	_press(_scr(Vector3(vp.x, COUNTER_Y + 0.1, vp.z)))
	await get_tree().create_timer(1.8).timeout
	assert(top_counts["domates"] == TOP_CAP, "doğrama çalışmadı")
	_spawn_customer()
	customer["node"].position = COUNTER_SPOT
	customer["state"] = "bekleyen"
	customer["base"] = "Dürüm"
	customer["tops"] = ["domates"]
	bubble_text.text = _order_text()
	for i in 3:
		await get_tree().physics_frame
	var before := cash
	_press(board_s)
	assert(dragging == "board", "dürüm tutulamadı")
	var cust_s := _scr(COUNTER_SPOT + Vector3(0, 1.0, 0))
	_move(cust_s)
	_release(cust_s)
	assert(cash > before, "servis çalışmadı")
	# çöp: tahtaya lavaş + et koy, sonra çöpe at
	_press(_scr(Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z)))
	_release(board_s)
	_press(_scr(Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z)))
	_release(board_s)
	_press(board_s)
	_release(_scr(Vector3(P_TRASH.x, COUNTER_Y + 0.25, P_TRASH.z)))
	assert(plate_base == "", "çöp çalışmadı")
	# kayıt
	selftest = false
	_save()
	var saved_day := day
	day = 99
	_load()
	assert(day == saved_day, "kayıt yüklenmedi")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	selftest = true
	for i in 30:
		await get_tree().process_frame
	_end_day()
	_next_day()
	print("SELFTEST OK")
	get_tree().quit()
