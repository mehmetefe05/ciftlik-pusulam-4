class_name AracModel
extends Node3D
## Bir aracın görünüşü: glb modelini yükler, boya ve palet malzemelerini takar,
## mesafeye göre üç detay seviyesi (LOD) arasında geçiş yapar, tekerleri döndürür.

const LOD0 := 22.0
const LOD1 := 65.0
const LOD2 := 260.0

var model_adi := ""
var tekerler: Array[Node3D] = []
var on_tekerler: Array[Node3D] = []
var teker_yaricap := 0.32
var _govdeler: Array[MeshInstance3D] = []
var _boya: Material


static var _sahneler := {}


static func yap(ad: String, renk: Color, kir := 0.0, pas := 0.0) -> AracModel:
	var a := AracModel.new()
	a.kur(ad, renk, kir, pas)
	return a


func kur(ad: String, renk: Color, kir := 0.0, pas := 0.0) -> void:
	model_adi = ad
	name = "Arac_" + ad
	if not _sahneler.has(ad):
		_sahneler[ad] = load("res://models/arac_%s.glb" % ad)
	var kok: Node3D = (_sahneler[ad] as PackedScene).instantiate()
	add_child(kok)
	_boya = Malzeme.boya(renk, kir, pas)
	_hazirla(kok)


func _hazirla(n: Node) -> void:
	for c in n.get_children():
		_hazirla(c)
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var me := mi.mesh
		for i in me.get_surface_count():
			var m := me.surface_get_material(i)
			var mad := m.resource_name if m else ""
			var yeni: Material = Malzeme.arac_parca
			if mad.begins_with("Boya"):
				yeni = _boya
			elif mad.begins_with("Cam"):
				yeni = Malzeme.cam
			mi.set_surface_override_material(i, yeni)
		var ad := String(mi.name)
		# düşük kalitede ayrıntılı modelden daha erken sade modele geçilir
		var lc: float = [0.6, 0.8, 1.0][clampi(Ayar.kalite, 0, 2)]
		var lod0 := LOD0 * lc
		var lod1 := LOD1 * lc
		if ad.begins_with("govde"):
			_govdeler.append(mi)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if ad == "govde0":
				mi.visibility_range_end = lod0
				mi.visibility_range_end_margin = 2.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			elif ad == "govde1":
				mi.visibility_range_begin = lod0
				mi.visibility_range_end = lod1
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			else:
				mi.visibility_range_begin = lod1
				mi.visibility_range_end = LOD2
		elif ad.begins_with("teker"):
			# dönen ayrıntılı tekerler yalnız yakında; ortada ve uzakta gövdeye gömülü sade tekerler çizilir
			# (eski pikap modelinin orta gövdesinde teker yok, onda tekerler orta mesafeye kadar kalır)
			mi.visibility_range_end = lod1 if model_adi == "pikap" else lod0
			mi.visibility_range_end_margin = 2.0
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tekerler.append(mi)
			if ad.begins_with("teker_on"):
				on_tekerler.append(mi)
			teker_yaricap = mi.get_aabb().size.y * 0.5


## Her karede çağrılır: tekerlek dönüşü ve ön tekerlerin direksiyon açısı.
func tekerleri_dondur(mesafe: float, direksiyon: float) -> void:
	var aci := mesafe / maxf(teker_yaricap, 0.1)
	for t in tekerler:
		var on := on_tekerler.has(t)
		t.rotation = Vector3(0, direksiyon if on else 0.0, 0)
		t.rotate_object_local(Vector3.RIGHT, aci)


func renk_degistir(renk: Color, kir := 0.0, pas := 0.0) -> void:
	_boya = Malzeme.boya(renk, kir, pas)
	for g in _govdeler:
		for i in g.mesh.get_surface_count():
			if g.get_surface_override_material(i) is ShaderMaterial:
				g.set_surface_override_material(i, _boya)


## Modelin yerel sınır kutusu (çarpışma ve gölge için).
func sinir() -> AABB:
	for g in _govdeler:
		if String(g.name) == "govde1":
			return g.get_aabb()
	return AABB(Vector3(-0.9, 0, -2.2), Vector3(1.8, 1.5, 4.4))
