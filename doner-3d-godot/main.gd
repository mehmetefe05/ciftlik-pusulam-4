# Döner Dükkânı 3D - Godot 4 örnek oyun (sürüm 2).
# Oyuncu tezgâhın arkasında durur:
#  - Dönerin üstünde parmağını aşağı kaydırarak et keser, et döner tepsisine dolar.
#  - Lavaş/ekmek, et ve malzemeleri sürükleyip tahtaya bırakarak dürüm hazırlar.
#  - Hazır dürümü tahtadan alıp müşteriye (tezgâhın önüne) sürükler.
#  - Malzeme tepsisi bitince kesme tahtasındaki sebzeye dokunur, sebze doğranır.
#  - Yanlış hazırlanan dürümü çöp kutusuna sürükler.
extends Node3D

const DAY_LEN := 90.0
const COUNTER_Y := 1.08
const HOLD_Y := 1.3
const MEAT_CAP := 6
const TOP_CAP := 6
const TOPS := ["domates", "sogan", "marul"]
const TOP_NAMES := {"domates": "Domates", "sogan": "Soğan", "marul": "Marul"}
const TOP_TEX := {"domates": "tomato_slice", "sogan": "onion_ring", "marul": "lettuce_leaf"}
const SKIN_TEX := {"domates": "tomato_skin", "sogan": "onion_skin", "marul": "lettuce_skin"}

# Tezgâh üstündeki yerler (x, z)
const P_DONER := Vector3(-1.3, 0, 0.6)
const P_MEAT := Vector3(-0.6, 0, 0.45)
const P_LAVAS := Vector3(-0.65, 0, 0.95)
const P_EKMEK := Vector3(-0.2, 0, 0.95)
const P_BOARD := Vector3(0.1, 0, 0.5)
const P_TRAY := {"domates": Vector3(0.35, 0, 0.95), "sogan": Vector3(0.75, 0, 0.95), "marul": Vector3(1.15, 0, 0.95)}
const P_CUT := Vector3(1.45, 0, 0.45)
const P_VEG := {"domates": Vector3(1.3, 0, 0.45), "sogan": Vector3(1.45, 0, 0.45), "marul": Vector3(1.6, 0, 0.45)}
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
var rng := RandomNumberGenerator.new()

var meat_count := 2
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
var doner: MeshInstance3D
var doner_mat: StandardMaterial3D
var knife: Node3D
var chop_knife: Node3D
var meat_tray_items: Node3D
var top_tray_items := {}
var board_items: Node3D
var lbl_top: Label
var lbl_msg: Label
var end_panel: PanelContainer
var end_label: Label


func _ready() -> void:
	rng.randomize()
	_build_world()
	_build_ui()
	_refresh_meat_tray()
	for t in TOPS:
		_refresh_top_tray(t)
	_rebuild_board()
	_refresh_ui()
	_say("Döneri aşağı kaydırarak kes, malzemeleri tahtaya sürükle.")


# ================= Malzemeler (dokular) =================

func _mat(tex: String, tint: Color = Color.WHITE, tri: float = 0.0, alpha: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [tex, tint.to_html(), tri, alpha]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	if tex != "":
		m.albedo_texture = load("res://tex/%s.png" % tex)
	m.albedo_color = tint
	m.roughness = 0.85
	if tri > 0.0:
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(tri, tri, tri)
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats[key] = m
	return m


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	cm.radial_segments = 24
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


func _flat(tex: String, size: float, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	# yere yatırılmış şeffaf dilim (domates, soğan, marul)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = _mat(tex, Color.WHITE, 0.0, true)
	mi.position = pos
	mi.rotation_degrees = Vector3(-90, rng.randf_range(0, 360), 0)
	parent.add_child(mi)
	return mi


func _pickable(id: String, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.set_meta("id", id)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	add_child(body)


# ================= Sahne =================

func _build_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.97, 0.92)
	env.ambient_light_energy = 0.55
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 25, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.0, 0.7)
	lamp.light_color = Color(1, 0.88, 0.7)
	lamp.light_energy = 1.2
	lamp.omni_range = 5.0
	add_child(lamp)

	cam = Camera3D.new()
	cam.fov = 68
	add_child(cam)
	cam.position = Vector3(0.2, 2.1, -1.0)
	cam.look_at(Vector3(0.2, 0.95, 1.1))

	var tiles := _mat("tiles", Color.WHITE, 1.0)
	_box(Vector3(10, 0.1, 12), Vector3(0, -0.05, 3), _mat("floor", Color.WHITE, 0.5))
	_box(Vector3(0.2, 3.5, 12), Vector3(-4, 1.75, 3), tiles)
	_box(Vector3(0.2, 3.5, 12), Vector3(4, 1.75, 3), tiles)
	_box(Vector3(5.5, 3.5, 0.2), Vector3(-1.25, 1.75, 8.5), tiles)
	_box(Vector3(1.2, 3.5, 0.2), Vector3(3.4, 1.75, 8.5), tiles)
	_box(Vector3(1.6, 1.0, 0.2), Vector3(2.0, 3.0, 8.5), tiles)
	_box(Vector3(10, 3.5, 0.2), Vector3(0, 1.75, -2.2), tiles)

	var sign_node := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 0.75)
	sign_node.mesh = q
	sign_node.material_override = _mat("sign")
	sign_node.position = Vector3(-1.0, 2.9, 8.38)
	sign_node.rotation_degrees = Vector3(0, 180, 0)
	add_child(sign_node)

	var wood := _mat("wood", Color.WHITE, 1.0)
	var steel := _mat("steel", Color.WHITE, 1.0)
	for x in [-2.6, 2.8]:
		_box(Vector3(1.0, 0.06, 1.0), Vector3(x, 0.75, 5.0), wood)
		_box(Vector3(0.08, 0.75, 0.08), Vector3(x, 0.37, 5.0), steel)

	# tezgâh
	_box(Vector3(4.3, 1.0, 0.95), Vector3(0, 0.5, 0.7), _mat("counter", Color.WHITE, 1.0))
	_box(Vector3(4.4, 0.08, 1.05), Vector3(0, COUNTER_Y - 0.04, 0.7), steel)

	# döner ocağı (solda) ve şiş
	_box(Vector3(0.1, 1.6, 0.8), Vector3(-1.85, COUNTER_Y + 0.8, P_DONER.z), steel)
	var heat := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(0.6, 1.2)
	heat.mesh = hq
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(1, 0.4, 0.1)
	hm.emission_enabled = true
	hm.emission = Color(1, 0.35, 0.05)
	hm.emission_energy_multiplier = 2.0
	heat.material_override = hm
	heat.position = Vector3(-1.79, COUNTER_Y + 0.85, P_DONER.z)
	heat.rotation_degrees = Vector3(0, 90, 0)
	add_child(heat)
	_cyl(0.025, 0.025, 1.7, Vector3(P_DONER.x, COUNTER_Y + 0.85, P_DONER.z), steel)
	_cyl(0.3, 0.3, 0.04, Vector3(P_DONER.x, COUNTER_Y + 0.02, P_DONER.z), steel)

	doner = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.33
	cone.bottom_radius = 0.2
	cone.height = 1.15
	cone.radial_segments = 32
	doner.mesh = cone
	doner_mat = StandardMaterial3D.new()
	doner_mat.albedo_texture = load("res://tex/doner.png")
	doner_mat.roughness = 0.7
	doner.material_override = doner_mat
	doner.position = Vector3(P_DONER.x, COUNTER_Y + 0.65, P_DONER.z)
	add_child(doner)
	_pickable("doner", doner.position, Vector3(0.7, 1.2, 0.7))

	# bıçak (kesme sırasında görünür)
	knife = Node3D.new()
	_box(Vector3(0.03, 0.12, 0.04), Vector3(0, 0.12, 0), wood, knife)
	_box(Vector3(0.008, 0.28, 0.06), Vector3(0, -0.08, 0), steel, knife)
	knife.visible = false
	add_child(knife)

	# et tepsisi
	_box(Vector3(0.5, 0.04, 0.32), Vector3(P_MEAT.x, COUNTER_Y + 0.02, P_MEAT.z), steel)
	meat_tray_items = Node3D.new()
	meat_tray_items.position = Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z)
	add_child(meat_tray_items)
	_pickable("meat", Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z), Vector3(0.5, 0.15, 0.32))

	# lavaş yığını ve ekmekler
	var lavas := _mat("lavas")
	for i in 6:
		_cyl(0.15, 0.15, 0.01, Vector3(P_LAVAS.x, COUNTER_Y + 0.006 + i * 0.012, P_LAVAS.z), lavas)
	_pickable("lavas", Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z), Vector3(0.32, 0.15, 0.32))
	var bread := _mat("bread")
	for i in 3:
		var b := _box(Vector3(0.26, 0.08, 0.1), Vector3(P_EKMEK.x, COUNTER_Y + 0.04 + (i % 2) * 0.08, P_EKMEK.z - 0.06 + i * 0.06), bread)
		b.rotation_degrees = Vector3(0, 8 * i, 0)
	_pickable("ekmek", Vector3(P_EKMEK.x, COUNTER_Y + 0.06, P_EKMEK.z), Vector3(0.32, 0.2, 0.3))

	# malzeme tepsileri
	for t in TOPS:
		var p: Vector3 = P_TRAY[t]
		_box(Vector3(0.34, 0.05, 0.26), Vector3(p.x, COUNTER_Y + 0.025, p.z), steel)
		var items := Node3D.new()
		items.position = Vector3(p.x, COUNTER_Y + 0.055, p.z)
		add_child(items)
		top_tray_items[t] = items
		_pickable(t, Vector3(p.x, COUNTER_Y + 0.05, p.z), Vector3(0.34, 0.15, 0.26))

	# hazırlama tahtası
	_box(Vector3(0.6, 0.04, 0.36), Vector3(P_BOARD.x, COUNTER_Y + 0.02, P_BOARD.z), wood)
	board_items = Node3D.new()
	board_items.position = Vector3(P_BOARD.x, COUNTER_Y + 0.04, P_BOARD.z)
	add_child(board_items)
	_pickable("board", Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z), Vector3(0.6, 0.15, 0.36))

	# kesme tahtası ve bütün sebzeler
	_box(Vector3(0.55, 0.04, 0.3), Vector3(P_CUT.x, COUNTER_Y + 0.02, P_CUT.z), wood)
	for t in TOPS:
		var p: Vector3 = P_VEG[t]
		var veg := _sphere(0.06 if t != "marul" else 0.07, Vector3(p.x, COUNTER_Y + 0.1, p.z), _mat(SKIN_TEX[t]))
		veg.scale = Vector3(1, 0.85, 1)
		_pickable("veg_" + t, veg.position, Vector3(0.15, 0.15, 0.2))
	chop_knife = Node3D.new()
	_box(Vector3(0.03, 0.04, 0.12), Vector3(0, 0, -0.12), wood, chop_knife)
	_box(Vector3(0.006, 0.08, 0.2), Vector3(0, -0.01, 0.06), steel, chop_knife)
	chop_knife.position = Vector3(P_CUT.x, COUNTER_Y + 0.3, P_CUT.z)
	chop_knife.visible = false
	add_child(chop_knife)

	# çöp kutusu
	_cyl(0.16, 0.13, 0.32, Vector3(P_TRASH.x, COUNTER_Y + 0.16, P_TRASH.z), _mat("", Color(0.25, 0.3, 0.28)))
	_cyl(0.13, 0.13, 0.01, Vector3(P_TRASH.x, COUNTER_Y + 0.325, P_TRASH.z), _mat("", Color(0.08, 0.08, 0.08)))


# ================= Görsel yenileme =================

func _meat_piece(parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var p := _box(Vector3(0.09, 0.02, 0.05), pos, doner_mat, parent)
	p.rotation_degrees = Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 360), rng.randf_range(-15, 15))
	return p


func _refresh_meat_tray() -> void:
	for c in meat_tray_items.get_children():
		c.queue_free()
	for i in meat_count:
		var row := i / 3
		for k in 3:
			_meat_piece(meat_tray_items, Vector3(-0.17 + (i % 3) * 0.17 + rng.randf_range(-0.03, 0.03), 0.01 + k * 0.012 + row * 0.03, -0.06 + row * 0.1))


func _refresh_top_tray(t: String) -> void:
	var items: Node3D = top_tray_items[t]
	for c in items.get_children():
		c.queue_free()
	var n: int = top_counts[t]
	for i in n:
		var row := i / 3
		_flat(TOP_TEX[t], 0.09, Vector3(-0.1 + (i % 3) * 0.1, 0.002 + i * 0.002, -0.05 + row * 0.1), items)


func _rebuild_board() -> void:
	for c in board_items.get_children():
		c.queue_free()
	if plate_base == "":
		return
	if plate_base == "Dürüm":
		_cyl(0.16, 0.16, 0.01, Vector3(0, 0.005, 0), _mat("lavas"), board_items)
	else:
		_box(Vector3(0.28, 0.08, 0.11), Vector3(0, 0.04, 0), _mat("bread"), board_items)
	var top_y := 0.02 if plate_base == "Dürüm" else 0.09
	for i in plate_meat * 4:
		_meat_piece(board_items, Vector3(rng.randf_range(-0.07, 0.07), top_y + i * 0.006, rng.randf_range(-0.04, 0.04)))
	var x := -0.07
	for t in plate_tops:
		_flat(TOP_TEX[t], 0.07, Vector3(x, top_y + 0.03, 0.02), board_items)
		x += 0.07


func _make_held(kind: String) -> Node3D:
	var n := Node3D.new()
	match kind:
		"lavas":
			_cyl(0.15, 0.15, 0.01, Vector3.ZERO, _mat("lavas"), n)
		"ekmek":
			_box(Vector3(0.26, 0.08, 0.1), Vector3.ZERO, _mat("bread"), n)
		"meat":
			for k in 4:
				_meat_piece(n, Vector3(rng.randf_range(-0.04, 0.04), k * 0.01, rng.randf_range(-0.03, 0.03)))
		"board":
			if plate_base == "Dürüm":
				var roll := _cyl(0.05, 0.05, 0.3, Vector3.ZERO, _mat("lavas"), n)
				roll.rotation_degrees = Vector3(0, 0, 90)
			else:
				_box(Vector3(0.28, 0.1, 0.11), Vector3.ZERO, _mat("bread"), n)
		_:
			_flat(TOP_TEX[kind], 0.09, Vector3.ZERO, n)
	add_child(n)
	return n


# ================= Arayüz =================

func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.03))
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var top := VBoxContainer.new()
	top.position = Vector2(24, 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	lbl_top = _label(40)
	lbl_msg = _label(30)
	top.add_child(lbl_top)
	top.add_child(lbl_msg)

	end_panel = PanelContainer.new()
	end_panel.anchor_left = 0.5
	end_panel.anchor_right = 0.5
	end_panel.anchor_top = 0.5
	end_panel.anchor_bottom = 0.5
	end_panel.offset_left = -350
	end_panel.offset_right = 350
	end_panel.offset_top = -230
	end_panel.offset_bottom = 230
	end_panel.visible = false
	root.add_child(end_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_panel.add_child(box)
	end_label = _label(34)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_label)
	var b := Button.new()
	b.text = "Yeni gün"
	b.custom_minimum_size = Vector2(260, 100)
	b.add_theme_font_size_override("font_size", 36)
	b.pressed.connect(_next_day)
	box.add_child(b)


func _refresh_ui() -> void:
	lbl_top.text = "Gün %d   ·   %d sn   ·   Kasa: %d TL" % [day, ceili(time_left), cash]


func _say(t: String) -> void:
	lbl_msg.text = t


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
				_say("Et tepsisi boş, dönerden kes.")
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
		if pos.y - cut_start_y > 70.0:
			cut_start_y = pos.y
			_cut()


func _place_knife(pos: Vector2) -> void:
	# bıçak dönerin kameraya bakan yüzünde, parmağın hizasında durur
	var top_p := doner.global_position + Vector3(0, 0.55, 0)
	var bot_p := doner.global_position - Vector3(0, 0.55, 0)
	var top_s := cam.unproject_position(top_p)
	var bot_s := cam.unproject_position(bot_p)
	var t := clampf(inverse_lerp(top_s.y, bot_s.y, pos.y), 0.0, 1.0)
	var to_cam := cam.global_position - doner.global_position
	to_cam.y = 0.0
	to_cam = to_cam.normalized()
	var center := top_p.lerp(bot_p, t)
	knife.global_position = center + to_cam * 0.32
	knife.look_at(center, Vector3.UP)


func _release(pos: Vector2) -> void:
	if cutting:
		cutting = false
		knife.visible = false
	if not held:
		return
	var drop := _plane_point(pos, HOLD_Y)
	var kind := dragging
	held.queue_free()
	held = null
	dragging = ""
	var on_board := absf(drop.x - P_BOARD.x) < 0.38 and absf(drop.z - P_BOARD.z) < 0.28
	var on_trash := Vector2(drop.x - P_TRASH.x, drop.z - P_TRASH.z).length() < 0.3
	var to_customer := drop.z > 1.2
	if kind == "board":
		board_items.visible = true
		if on_trash:
			_say("Dürüm çöpe atıldı.")
			_clear_plate()
		elif to_customer:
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
		_say("Et tepsisi dolu.")
		return
	doner_ready = 0.0
	meat_count += 1
	cash -= 10
	# kesilen et tepsiye düşer
	var piece := Node3D.new()
	for k in 3:
		_meat_piece(piece, Vector3(0, k * 0.01, 0))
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
		_say("%s tepsisi zaten dolu." % TOP_NAMES[t])
		return
	chopping = true
	cash -= 15
	_say("%s doğranıyor..." % TOP_NAMES[t])
	var p: Vector3 = P_VEG[t]
	chop_knife.visible = true
	chop_knife.position = Vector3(p.x, COUNTER_Y + 0.25, p.z)
	var tw := create_tween()
	for i in 5:
		tw.tween_property(chop_knife, "position:y", COUNTER_Y + 0.1, 0.09)
		tw.tween_property(chop_knife, "position:y", COUNTER_Y + 0.25, 0.09)
		tw.tween_property(chop_knife, "position:z", p.z - 0.03 + i * 0.015, 0.02)
	tw.tween_callback(_chop_done.bind(t))
	_refresh_ui()


func _chop_done(t: String) -> void:
	chop_knife.visible = false
	top_counts[t] = TOP_CAP
	_refresh_top_tray(t)
	chopping = false
	_say("%s tepsisi doldu." % TOP_NAMES[t])


# ================= Oyun döngüsü =================

func _process(delta: float) -> void:
	doner.rotate_y(delta * 0.7)
	if not running:
		return
	time_left -= delta
	doner_ready = minf(1.0, doner_ready + delta / 2.5)
	var pale := 1.0 - doner_ready
	doner_mat.albedo_color = Color(1.0 + 0.35 * pale, 1.0 + 0.3 * pale, 1.0 + 0.2 * pale)
	_update_customer(delta)
	if time_left <= 0.0:
		_end_day()
	_refresh_ui()


# ================= Müşteri =================

func _bar_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	return m


func _spawn_customer() -> void:
	var n := Node3D.new()
	var shirt := Color.from_hsv(rng.randf(), 0.55, 0.85)
	_cyl(0.26, 0.3, 0.95, Vector3(0, 0.48, 0), _mat("fabric", shirt), n)
	_cyl(0.08, 0.08, 0.6, Vector3(-0.32, 0.65, 0), _mat("fabric", shirt), n)
	_cyl(0.08, 0.08, 0.6, Vector3(0.32, 0.65, 0), _mat("fabric", shirt), n)
	var skin := _mat("", Color(0.88, 0.67, 0.49))
	_sphere(0.2, Vector3(0, 1.18, 0), skin, n)
	var hair := _sphere(0.21, Vector3(0, 1.26, 0.03), _mat("", Color(0.18, 0.12, 0.08)), n)
	hair.scale = Vector3(1, 0.7, 1)
	_sphere(0.025, Vector3(-0.07, 1.2, -0.18), _mat("", Color(0.05, 0.05, 0.05)), n)
	_sphere(0.025, Vector3(0.07, 1.2, -0.18), _mat("", Color(0.05, 0.05, 0.05)), n)

	var tops: Array[String] = []
	for t in TOPS:
		if rng.randf() < 0.5:
			tops.append(t)
	var base := "Dürüm" if rng.randf() < 0.55 else "Ekmek"
	var names: Array[String] = []
	for t in tops:
		names.append(TOP_NAMES[t].to_lower())
	var lbl := Label3D.new()
	lbl.text = "%s\n%s" % [base, "sade" if names.is_empty() else ", ".join(PackedStringArray(names))]
	lbl.font_size = 56
	lbl.pixel_size = 0.004
	lbl.outline_size = 14
	lbl.outline_modulate = Color(0.3, 0.05, 0.03)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = Vector3(0, 1.8, 0)
	lbl.visible = false
	n.add_child(lbl)

	# sabır çubuğu
	var bar := Node3D.new()
	bar.position = Vector3(0, 1.55, 0)
	bar.visible = false
	n.add_child(bar)
	var bg := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(0.5, 0.06)
	bg.mesh = bq
	bg.material_override = _bar_mat(Color(0.15, 0.15, 0.15))
	bar.add_child(bg)
	var fg := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(0.48, 0.04)
	fg.mesh = fq
	var fg_mat := _bar_mat(Color(0.2, 0.8, 0.3))
	fg_mat.render_priority = 1
	fg.material_override = fg_mat
	bar.add_child(fg)

	n.position = DOOR_SPOT
	add_child(n)
	var p := maxf(22.0, 45.0 - day * 2.0)
	customer = {"node": n, "base": base, "tops": tops, "patience": p, "max": p, "state": "gelen", "lbl": lbl, "bar": bar, "fg": fg, "fg_mat": fg_mat}


func _update_customer(delta: float) -> void:
	if customer.is_empty():
		spawn_in -= delta
		if spawn_in <= 0.0:
			_spawn_customer()
		return
	var n: Node3D = customer["node"]
	match customer["state"]:
		"gelen":
			n.position = n.position.move_toward(COUNTER_SPOT, delta * 2.2)
			if n.position.distance_to(COUNTER_SPOT) < 0.05:
				customer["state"] = "bekleyen"
				(customer["lbl"] as Label3D).visible = true
				(customer["bar"] as Node3D).visible = true
				_say("Müşteri sipariş verdi!")
		"bekleyen":
			customer["patience"] -= delta
			var r: float = clampf(customer["patience"] / customer["max"], 0.0, 1.0)
			var fg: MeshInstance3D = customer["fg"]
			fg.scale = Vector3(maxf(r, 0.01), 1, 1)
			var fm: StandardMaterial3D = customer["fg_mat"]
			fm.albedo_color = Color(0.2, 0.8, 0.3) if r > 0.5 else (Color(1, 0.75, 0.1) if r > 0.25 else Color(0.9, 0.2, 0.15))
			if customer["patience"] <= 0.0:
				lost += 1
				_say("Müşteri beklemekten sıkılıp gitti!")
				_leave()
		"giden":
			n.position = n.position.move_toward(DOOR_SPOT, delta * 2.6)
			if n.position.distance_to(DOOR_SPOT) < 0.05:
				n.queue_free()
				customer = {}
				spawn_in = rng.randf_range(1.0, 3.0)


func _leave() -> void:
	customer["state"] = "giden"
	(customer["lbl"] as Label3D).visible = false
	(customer["bar"] as Node3D).visible = false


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
	elif err == 1:
		pay = int(price * 0.6)
		_say("Sipariş biraz yanlış... +%d TL" % pay)
	else:
		pay = int(price * 0.3)
		_say("Sipariş yanlış! +%d TL" % pay)
	cash += pay
	earned += pay
	served += 1
	_leave()
	_clear_plate()
	_refresh_ui()


func _end_day() -> void:
	running = false
	time_left = 0.0
	if held:
		held.queue_free()
		held = null
		dragging = ""
	board_items.visible = true
	knife.visible = false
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
	_clear_plate()
	if not customer.is_empty():
		(customer["node"] as Node3D).queue_free()
		customer = {}
	spawn_in = 1.5
	end_panel.visible = false
	running = true
	_refresh_ui()
	_say("Gün %d başladı!" % day)


# ================= Otomatik test (sadece derlemede çalışır) =================
# "godot --headless -- selftest" ile açılınca oyunu kendi kendine oynatır.

func _enter_tree() -> void:
	if "selftest" in OS.get_cmdline_user_args():
		_selftest.call_deferred()


func _scr(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func _selftest() -> void:
	for i in 5:
		await get_tree().physics_frame
	var board_s := _scr(Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z))
	# döner kesme (gerçek dokunma yoluyla)
	var d := _scr(doner.global_position)
	_press(d)
	_move(d + Vector2(0, 100))
	_release(d + Vector2(0, 100))
	assert(meat_count == 3, "kesme çalışmadı: %d" % meat_count)
	# lavaş -> tahta
	_press(_scr(Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z)))
	assert(dragging == "lavas", "lavaş tutulamadı: '%s'" % dragging)
	_move(board_s)
	_release(board_s)
	assert(plate_base == "Dürüm", "lavaş tahtaya konmadı")
	# et -> tahta
	_press(_scr(Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z)))
	_release(board_s)
	assert(plate_meat == 1, "et konmadı")
	# domates -> tahta
	var tp: Vector3 = P_TRAY["domates"]
	_press(_scr(Vector3(tp.x, COUNTER_Y + 0.05, tp.z)))
	_release(board_s)
	assert(plate_tops.has("domates"), "domates konmadı")
	# doğrama
	_press(_scr(Vector3(P_VEG["domates"].x, COUNTER_Y + 0.1, P_VEG["domates"].z)))
	await get_tree().create_timer(1.5).timeout
	assert(top_counts["domates"] == TOP_CAP, "doğrama çalışmadı")
	# müşteri ve servis
	_spawn_customer()
	customer["node"].position = COUNTER_SPOT
	customer["state"] = "bekleyen"
	customer["base"] = "Dürüm"
	customer["tops"] = ["domates"]
	var before := cash
	_press(board_s)
	assert(dragging == "board", "dürüm tutulamadı")
	var cust_s := _scr(Vector3(0.3, HOLD_Y, 1.6))
	_move(cust_s)
	_release(cust_s)
	assert(cash > before, "servis çalışmadı")
	# çöp
	_press(_scr(Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z)))
	_release(board_s)
	_press(board_s)
	var trash_s := _scr(Vector3(P_TRASH.x, HOLD_Y, P_TRASH.z))
	_release(trash_s)
	# board'da et olmadığı için alınamamalı, tahta lavaşla kalır
	_update_customer(0.1)
	_end_day()
	_next_day()
	print("SELFTEST OK")
	get_tree().quit()
