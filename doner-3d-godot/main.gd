# Döner Dükkânı 3D - Godot 4 örnek oyun.
# Tüm sahne bu kodla kuruluyor: tezgâh, dönen şiş, kapıdan gelen müşteriler.
# Oyuncu tezgâhın arkasında durur; şişe dokunup et keser, dürümü hazırlayıp verir.
extends Node3D

const DAY_LEN := 60.0
const TOPS := ["Domates", "Soğan", "Marul"]
const TOP_COLORS := {"Domates": Color(0.85, 0.15, 0.1), "Soğan": Color(0.95, 0.92, 0.85), "Marul": Color(0.3, 0.7, 0.25)}
const COUNTER_SPOT := Vector3(0.6, 0, 1.9)
const DOOR_SPOT := Vector3(2.8, 0, 7.5)

var day := 1
var cash := 0
var earned := 0
var served := 0
var lost := 0
var time_left := DAY_LEN
var running := true
var doneness := 30.0
var tray: Array[String] = []
var plate_base := ""
var plate_meat := ""
var plate_tops: Array[String] = []
var spawn_in := 2.0
var rng := RandomNumberGenerator.new()

# müşteri: {"node": Node3D, "order": Dictionary, "patience": float, "max": float, "state": "gelen"/"bekleyen"/"giden"}
var customer: Dictionary = {}

var doner: MeshInstance3D
var doner_mat: StandardMaterial3D
var plate_node: Node3D
var lbl_top: Label
var lbl_order: Label
var lbl_plate: Label
var lbl_msg: Label
var end_panel: PanelContainer
var end_label: Label


func _ready() -> void:
	rng.randomize()
	get_viewport().physics_object_picking = true
	_build_world()
	_build_ui()
	_update_doner_color()
	_refresh_ui()


# ---------- Sahne ----------

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


func _box(size: Vector3, pos: Vector3, c: Color, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(c)
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _sphere(r: float, pos: Vector3, c: Color, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, pos: Vector3, c: Color, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	mi.mesh = cm
	mi.material_override = _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _build_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.97, 0.92)
	env.ambient_light_energy = 0.6
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.2, 1)
	lamp.light_color = Color(1, 0.85, 0.6)
	lamp.omni_range = 6.0
	add_child(lamp)

	var cam := Camera3D.new()
	cam.fov = 70
	add_child(cam)
	cam.position = Vector3(0, 1.85, -1.7)
	cam.look_at(Vector3(0.3, 1.0, 2.5))

	# zemin, duvarlar, kapı
	_box(Vector3(10, 0.1, 12), Vector3(0, -0.05, 3), Color(0.62, 0.55, 0.48))
	_box(Vector3(0.2, 3.5, 12), Vector3(-4, 1.75, 3), Color(0.96, 0.96, 0.94))
	_box(Vector3(0.2, 3.5, 12), Vector3(4, 1.75, 3), Color(0.96, 0.96, 0.94))
	_box(Vector3(5.5, 3.5, 0.2), Vector3(-1.25, 1.75, 8.5), Color(0.96, 0.96, 0.94))
	_box(Vector3(1.2, 3.5, 0.2), Vector3(3.4, 1.75, 8.5), Color(0.96, 0.96, 0.94))
	_box(Vector3(1.6, 1.0, 0.2), Vector3(2.0, 3.0, 8.5), Color(0.96, 0.96, 0.94))
	# tabela
	_box(Vector3(3.0, 0.6, 0.1), Vector3(-1.0, 2.9, 8.35), Color(0.7, 0.15, 0.12))
	# masalar
	for x in [-2.6, 2.8]:
		_box(Vector3(1.0, 0.08, 1.0), Vector3(x, 0.75, 5.0), Color(0.55, 0.35, 0.2))
		_box(Vector3(0.1, 0.75, 0.1), Vector3(x, 0.37, 5.0), Color(0.3, 0.3, 0.3))

	# tezgâh (kırmızı gövde, gri üst)
	_box(Vector3(4.2, 1.0, 0.9), Vector3(0, 0.5, 0.7), Color(0.7, 0.15, 0.12))
	_box(Vector3(4.3, 0.08, 1.0), Vector3(0, 1.04, 0.7), Color(0.82, 0.82, 0.84))

	# döner ocağı ve şiş (solda)
	_box(Vector3(0.15, 2.0, 0.9), Vector3(-1.7, 1.2, 0.0), Color(0.25, 0.25, 0.27))
	var heat := _box(Vector3(0.05, 1.4, 0.7), Vector3(-1.61, 1.4, 0.0), Color(1.0, 0.45, 0.1))
	var hm := heat.material_override as StandardMaterial3D
	hm.emission_enabled = true
	hm.emission = Color(1.0, 0.4, 0.1)
	hm.emission_energy_multiplier = 1.5
	_cyl(0.03, 0.03, 2.1, Vector3(-1.1, 1.6, 0.0), Color(0.7, 0.7, 0.72), self)

	doner = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.36
	cone.bottom_radius = 0.2
	cone.height = 1.25
	cone.radial_segments = 24
	doner.mesh = cone
	doner_mat = _mat(Color(0.85, 0.6, 0.35))
	doner.material_override = doner_mat
	doner.position = Vector3(-1.1, 1.7, 0.0)
	add_child(doner)

	# dokunma alanı
	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.45
	shape.height = 1.4
	col.shape = shape
	area.add_child(col)
	area.position = doner.position
	area.input_event.connect(_on_doner_input)
	add_child(area)

	# tabak (dürüm burada görünür)
	plate_node = Node3D.new()
	plate_node.position = Vector3(0.2, 1.1, 0.55)
	add_child(plate_node)
	_cyl(0.32, 0.3, 0.03, Vector3.ZERO, Color(0.98, 0.98, 0.98), plate_node)


# ---------- Arayüz ----------

func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.03))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(170, 90)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(cb)
	return b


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
	lbl_order = _label(34)
	lbl_msg = _label(28)
	top.add_child(lbl_top)
	top.add_child(lbl_order)
	top.add_child(lbl_msg)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -240
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	lbl_plate = _label(30)
	lbl_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(lbl_plate)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(row)
	row.add_child(_button("Kes", _cut))
	row.add_child(_button("Dürüm", func(): _set_base("Dürüm")))
	row.add_child(_button("Ekmek", func(): _set_base("Ekmek")))
	row.add_child(_button("Et koy", _add_meat))
	for t in TOPS:
		row.add_child(_button(t, func(): _toggle(t)))
	row.add_child(_button("Çöpe", _clear_plate))
	row.add_child(_button("VER", _serve))

	end_panel = PanelContainer.new()
	end_panel.anchor_left = 0.5
	end_panel.anchor_right = 0.5
	end_panel.anchor_top = 0.5
	end_panel.anchor_bottom = 0.5
	end_panel.offset_left = -350
	end_panel.offset_right = 350
	end_panel.offset_top = -210
	end_panel.offset_bottom = 210
	end_panel.visible = false
	root.add_child(end_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_panel.add_child(box)
	end_label = _label(34)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_label)
	box.add_child(_button("Yeni gün", _next_day))


func _refresh_ui() -> void:
	lbl_top.text = "Gün %d   ·   %d sn   ·   Kasa: %d TL" % [day, ceili(time_left), cash]
	if customer.is_empty() or customer["state"] != "bekleyen":
		lbl_order.text = "Sipariş: (müşteri bekleniyor)"
	else:
		var o: Dictionary = customer["order"]
		var tops_text: String = "sade" if o["tops"].is_empty() else ", ".join(PackedStringArray(o["tops"]))
		lbl_order.text = "Sipariş: %s  (%s)   Sabır: %d" % [o["base"], tops_text, ceili(customer["patience"])]
	var parts: Array[String] = []
	if plate_base != "":
		parts.append(plate_base)
	if plate_meat != "":
		parts.append("et (%s)" % plate_meat)
	parts.append_array(plate_tops)
	var tray_text: String = "boş" if tray.is_empty() else " · ".join(PackedStringArray(tray))
	var plate_text: String = "boş" if parts.is_empty() else " + ".join(PackedStringArray(parts))
	lbl_plate.text = "Tepsi: %s     Tabak: %s" % [tray_text, plate_text]


func _say(t: String) -> void:
	lbl_msg.text = t


# ---------- Oyun ----------

func _process(delta: float) -> void:
	doner.rotate_y(delta * 0.8)
	if not running:
		return
	time_left -= delta
	doneness = minf(100.0, doneness + 7.0 * delta)
	_update_doner_color()
	_update_customer(delta)
	if time_left <= 0.0:
		_end_day()
	_refresh_ui()


func _update_doner_color() -> void:
	var c: Color
	if doneness < 45.0:
		c = Color(0.94, 0.82, 0.68).lerp(Color(0.85, 0.63, 0.4), doneness / 45.0)
	elif doneness <= 85.0:
		c = Color(0.85, 0.63, 0.4).lerp(Color(0.7, 0.4, 0.12), (doneness - 45.0) / 40.0)
	else:
		c = Color(0.7, 0.4, 0.12).lerp(Color(0.23, 0.14, 0.07), (doneness - 85.0) / 15.0)
	doner_mat.albedo_color = c


func _on_doner_input(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cut()


func _cut() -> void:
	if not running:
		return
	if tray.size() >= 3:
		_say("Tepsi dolu, önce dürüm hazırla.")
		return
	var q: String = "çiğ" if doneness < 45.0 else ("iyi" if doneness <= 85.0 else "yanık")
	tray.append(q)
	cash -= 15
	doneness = 12.0
	_say("Güzel kesim!" if q == "iyi" else "Et %s kesildi..." % q)
	_refresh_ui()


func _set_base(b: String) -> void:
	if plate_base == "":
		cash -= 10
	plate_base = b
	_rebuild_plate()


func _add_meat() -> void:
	if tray.is_empty():
		_say("Önce şişten et kes.")
		return
	var i := tray.find("iyi")
	plate_meat = tray.pop_at(i if i >= 0 else 0)
	_rebuild_plate()


func _toggle(t: String) -> void:
	if plate_tops.has(t):
		plate_tops.erase(t)
	else:
		plate_tops.append(t)
	_rebuild_plate()


func _clear_plate() -> void:
	plate_base = ""
	plate_meat = ""
	plate_tops.clear()
	_rebuild_plate()


func _rebuild_plate() -> void:
	# tabağın üstündekileri silip yeniden diz
	for i in range(plate_node.get_child_count() - 1, 0, -1):
		plate_node.get_child(i).queue_free()
	if plate_base != "":
		var bread := Color(0.93, 0.8, 0.55) if plate_base == "Dürüm" else Color(0.85, 0.6, 0.3)
		var b := _box(Vector3(0.5, 0.05, 0.25) if plate_base == "Dürüm" else Vector3(0.45, 0.12, 0.2), Vector3(0, 0.05, 0), bread, plate_node)
		b.rotation_degrees = Vector3(0, 20, 0)
	if plate_meat != "":
		_box(Vector3(0.35, 0.06, 0.12), Vector3(0, 0.11, 0), Color(0.55, 0.3, 0.12), plate_node)
	var x := -0.12
	for t in plate_tops:
		_sphere(0.05, Vector3(x, 0.17, 0.02), TOP_COLORS[t], plate_node)
		x += 0.12
	_refresh_ui()


# ---------- Müşteri ----------

func _spawn_customer() -> void:
	var n := Node3D.new()
	var shirt := Color.from_hsv(rng.randf(), 0.6, 0.75)
	_cyl(0.28, 0.32, 1.0, Vector3(0, 0.5, 0), shirt, n)
	_sphere(0.22, Vector3(0, 1.25, 0), Color(0.88, 0.67, 0.49), n)
	_sphere(0.23, Vector3(0, 1.36, -0.03), Color(0.2, 0.13, 0.08), n)
	n.position = DOOR_SPOT
	add_child(n)
	var tops: Array[String] = []
	for t in TOPS:
		if rng.randf() < 0.5:
			tops.append(t)
	var order := {"base": "Dürüm" if rng.randf() < 0.5 else "Ekmek", "tops": tops}
	var p := maxf(14.0, 28.0 - day * 1.5)
	customer = {"node": n, "order": order, "patience": p, "max": p, "state": "gelen"}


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
				_say("Müşteri sipariş verdi!")
		"bekleyen":
			customer["patience"] -= delta
			if customer["patience"] <= 0.0:
				lost += 1
				_say("Müşteri beklemekten sıkılıp gitti!")
				customer["state"] = "giden"
		"giden":
			n.position = n.position.move_toward(DOOR_SPOT, delta * 2.6)
			if n.position.distance_to(DOOR_SPOT) < 0.05:
				n.queue_free()
				customer = {}
				spawn_in = rng.randf_range(1.0, 3.0)


func _serve() -> void:
	if not running or customer.is_empty() or customer["state"] != "bekleyen":
		_say("Bekleyen müşteri yok.")
		return
	if plate_base == "" or plate_meat == "":
		_say("Önce ekmek ve et koy.")
		return
	var o: Dictionary = customer["order"]
	var err := 0
	if plate_base != o["base"]:
		err += 1
	for t in TOPS:
		if plate_tops.has(t) != o["tops"].has(t):
			err += 1
	if plate_meat != "iyi":
		err += 1
	var price := 120 if o["base"] == "Dürüm" else 100
	var pay := 0
	if err == 0:
		pay = price + int(20.0 * customer["patience"] / customer["max"])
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
	customer["state"] = "giden"
	_clear_plate()


func _end_day() -> void:
	running = false
	time_left = 0.0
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
	doneness = 30.0
	tray.clear()
	_clear_plate()
	if not customer.is_empty():
		(customer["node"] as Node3D).queue_free()
		customer = {}
	spawn_in = 1.5
	end_panel.visible = false
	running = true
	_say("Gün %d başladı!" % day)
