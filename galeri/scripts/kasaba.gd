class_name Kasaba
extends Node3D
## Kasaba haritası: tools/kasaba.py'nin ürettiği glb ve json'u yükler.
## Parçalara (chunk) uzaklık sınırı koyar, çarpışma kutularını kurar, park etmiş araçları dizer.

var veri: Dictionary
var tepe: Dictionary
var park_araclari: Array[Node3D] = []
var _govde: StaticBody3D


func _ready() -> void:
	var f := FileAccess.open("res://data/kasaba.json", FileAccess.READ)
	veri = JSON.parse_string(f.get_as_text())
	tepe = veri["tepe"]
	var sahne: Node3D = (load("res://models/kasaba.glb") as PackedScene).instantiate()
	add_child(sahne)
	_malzemeleri_tak(sahne)
	_galeri_yukle()
	_carpismalari_kur()
	_park_araclari()
	kalite_uygula()


## Tepe (villa) dışında zemin düzdür. Python tarafıyla aynı formül.
func zemin_y(x: float, z: float) -> float:
	var d := Vector2(x - tepe["x"], z - tepe["z"]).length()
	if d >= tepe["r"]:
		return 0.0
	return tepe["h"] * 0.5 * (1.0 + cos(PI * d / tepe["r"]))


func _malzemeleri_tak(n: Node) -> void:
	for c in n.get_children():
		_malzemeleri_tak(c)
	if not n is MeshInstance3D:
		return
	var mi := n as MeshInstance3D
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		var ad := m.resource_name if m else "Palet"
		var yeni: Material = Malzeme.palet
		if ad.begins_with("Asfalt"):
			yeni = Malzeme.asfalt
		elif ad.begins_with("Kaldirim"):
			yeni = Malzeme.kaldirim
		elif ad.begins_with("Cim"):
			yeni = Malzeme.cim
		elif ad.begins_with("Toprak"):
			yeni = Malzeme.toprak
		mi.set_surface_override_material(i, yeni)
	var isim := String(mi.name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if isim.begins_with("z_"):
		mi.visibility_range_end = 430.0
	elif isim.begins_with("p_"):
		mi.visibility_range_end = 340.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	elif isim == "dag":
		pass
	else:
		# özel yerler (galeri, benzinlik, pazar...)
		mi.visibility_range_end = 300.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visibility_range_end_margin = 10.0


## Galeri 1 ayrı, dokulu bir model (tools/galeri.py). z_ zemin, d_ dış yapı, i_ ofisin içi.
func _galeri_yukle() -> void:
	var g: Dictionary = yer("galeri1")
	var sahne: Node3D = (load("res://models/galeri1.glb") as PackedScene).instantiate()
	sahne.name = "Galeri1"
	sahne.position = Vector3(g["merkez"][0], 0.0, g["merkez"][1])
	add_child(sahne)
	for mi: MeshInstance3D in sahne.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, Malzeme.galeri_malzeme(m.resource_name if m else "Palet"))
		var isim := String(mi.name)
		mi.visibility_range_end_margin = 10.0
		if isim.begins_with("z_"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 430.0
		elif isim.begins_with("i_"):
			# ofisin içi: yalnızca yakından (ofis görünümü ve sahadan bakınca)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 45.0
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mi.visibility_range_end = 300.0


func kalite_uygula() -> void:
	var carpan: float = [0.7, 0.85, 1.0][clampi(Ayar.kalite, 0, 2)]
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		# araç modellerinin LOD aralıkları kendi içinde ayarlı; ölçeklenirse araç ara mesafede kaybolur
		if m.visibility_range_begin > 0.0 or _arac_parcasi(m):
			continue
		if not m.has_meta("menzil"):
			m.set_meta("menzil", m.visibility_range_end)
		var asil: float = m.get_meta("menzil")
		if asil > 0.0:
			m.visibility_range_end = asil * carpan


func _arac_parcasi(n: Node) -> bool:
	var p := n.get_parent()
	while p != null and p != self:
		if p is AracModel:
			return true
		p = p.get_parent()
	return false


func _carpismalari_kur() -> void:
	_govde = StaticBody3D.new()
	_govde.name = "Carpisma"
	_govde.collision_layer = 1
	_govde.collision_mask = 0
	add_child(_govde)
	for k: Dictionary in veri["kutular"]:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(k["s"][0], k["s"][1], k["s"][2])
		cs.shape = b
		cs.position = Vector3(k["p"][0], k["p"][1], k["p"][2])
		cs.rotation.y = k["r"]
		_govde.add_child(cs)
	for s: Dictionary in veri["silindirler"]:
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = s["r"]
		c.height = s["h"]
		cs.shape = c
		cs.position = Vector3(s["p"][0], s["p"][1], s["p"][2])
		_govde.add_child(cs)


func _park_araclari() -> void:
	for p: Dictionary in veri["park"]:
		var a := AracModel.yap(p["m"], Color(p["c"]), p.get("k", 0.0))
		add_child(a)
		var x: float = p["p"][0]
		var z: float = p["p"][1]
		a.position = Vector3(x, zemin_y(x, z), z)
		a.rotation.y = p["r"]
		park_araclari.append(a)
		_arac_carpismasi(a)


## Duran bir aracın etrafına çarpışma kutusu ve altına yumuşak gölge koyar.
func _arac_carpismasi(a: AracModel) -> void:
	var s := a.sinir()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(s.size.x, 1.4, s.size.z)
	cs.shape = b
	cs.transform = a.transform * Transform3D(Basis(), s.get_center() * Vector3(1, 0, 1) + Vector3(0, 0.75, 0))
	_govde.add_child(cs)
	a.add_child(Kasaba.golge_yap(s))


static func golge_yap(s: AABB) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(s.size.x * 1.25, s.size.z * 1.12)
	q.orientation = PlaneMesh.FACE_Y
	g.mesh = q
	g.material_override = Malzeme.golge
	g.position = Vector3(s.get_center().x, 0.06, s.get_center().z)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_end = 60.0
	g.name = "Golge"
	return g


func yer(ad: String) -> Dictionary:
	return veri["yerler"].get(ad, {})
