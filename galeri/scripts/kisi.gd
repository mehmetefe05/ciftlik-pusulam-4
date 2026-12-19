class_name Kisi
extends Node3D
## Satıcı ve alıcılar: Mahalle Bakkalı oyunundaki karakterler (iskeletli glb).
## Animasyon hazır klip değil, iskeletten canlı hesaplanır: nefes, etrafa bakma, göz kırpar gibi baş
## hareketi, otururken konuşma el kol hareketleri, başla onaylama ve reddetme, yürüme.

const MODELLER := ["fatma", "riza", "mert", "ayse", "hasan", "zeynep", "can", "kemal", "nine", "selin", "derya", "ismail",
	"burak", "cemal", "dede"]
const ETEKLI := ["fatma", "zeynep", "nine"]

var model := ""
var hal := "dur"          # dur, otur, yuru
var konusuyor := 0.0      # >0 iken el kol hareketi
var bakis := Vector3.ZERO # bakacağı nokta (dünya), ZERO ise düz
var _isk: Skeleton3D
var _kem := {}
var _don_c := {}
var _t := 0.0
var _faz := 0.0
var _otur := 0.0
var _yuru := 0.0
var _jest := ""
var _jest_t := 0.0
var _yol: Array[Vector3] = []
var mat: StandardMaterial3D

static var _sahneler := {}


static func yap(ad: String, rng: RandomNumberGenerator) -> Kisi:
	var k := Kisi.new()
	k.kur(ad, rng)
	return k


func kur(ad: String, rng: RandomNumberGenerator) -> void:
	model = ad
	name = "Kisi_" + ad
	if not _sahneler.has(ad):
		_sahneler[ad] = load("res://models/kisi/%s.glb" % ad)
	var s: Node3D = (_sahneler[ad] as PackedScene).instantiate()
	add_child(s)
	_isk = s.find_children("*", "Skeleton3D", true, false)[0]
	for i in _isk.get_bone_count():
		_kem[_isk.get_bone_name(i)] = i
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	m.extra_cull_margin = 1.6
	mat = StandardMaterial3D.new()
	mat.albedo_texture = _palet(ad, rng)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.62
	mat.metallic_specular = 0.35
	m.material_override = mat
	scale = Vector3.ONE * 1.06
	_t = rng.randf() * 10.0


## Her müşteri başka renk giyinsin: üst, alt, saç ve aksesuar rengi değişir.
func _palet(md: String, r: RandomNumberGenerator) -> ImageTexture:
	var im := Image.create(16, 1, false, Image.FORMAT_RGB8)
	var p: Array = KisiRenk.P[md]
	for i in 16:
		im.set_pixel(i, 0, Color(p[i]) if i < p.size() else Color.WHITE)
	if r.randf() < 0.7:
		var c := Color(p[2])
		c.h = fposmod(c.h + r.randf_range(0.12, 0.8), 1.0)
		im.set_pixel(2, 0, c)
		im.set_pixel(10, 0, c.darkened(0.3))
	if md != "nine" and r.randf() < 0.5:
		var sc := Color(["2b1c14", "4a2a18", "7a4a24", "1a1614", "a8622a", "5c5650"][r.randi() % 6])
		im.set_pixel(1, 0, sc)
		im.set_pixel(11, 0, sc.darkened(0.2))
	if r.randf() < 0.5:
		var al := Color(p[3])
		al.h = fposmod(al.h + r.randf(), 1.0)
		im.set_pixel(3, 0, al)
	return ImageTexture.create_from_image(im)


## Oturma: kalça sandalye minderine gelecek şekilde yerleştirilir (oturak üst yüksekliği verilir).
func otur(konum: Vector3, oturak_y: float, yon: float) -> void:
	hal = "otur"
	_otur = 1.0
	global_position = Vector3(konum.x, oturak_y + 0.06 - 0.80 * scale.y, konum.z)
	rotation.y = yon


func ayakta(konum: Vector3, yon: float) -> void:
	hal = "dur"
	_otur = 0.0
	global_position = konum
	rotation.y = yon


func yuru(yol: Array[Vector3]) -> void:
	_yol = yol.duplicate()
	hal = "yuru"


func yuruyor() -> bool:
	return hal == "yuru" and not _yol.is_empty()


func jest(ad: String) -> void:
	_jest = ad
	_jest_t = 0.0


func _process(dt: float) -> void:
	_t += dt
	_jest_t += dt
	konusuyor = maxf(0.0, konusuyor - dt)
	var hiz := 0.0
	if hal == "yuru" and not _yol.is_empty():
		var h := _yol[0]
		var d := Vector3(h.x - global_position.x, 0, h.z - global_position.z)
		if d.length() < 0.08:
			_yol.pop_front()
			if _yol.is_empty():
				hal = "dur"
		else:
			hiz = 1.25
			global_position += d.normalized() * minf(hiz * dt, d.length())
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clampf(dt * 8.0, 0, 1))
	_yuru = move_toward(_yuru, 1.0 if hiz > 0.0 else 0.0, dt * 5.0)
	_faz += dt * hiz * 4.4
	_poz()


func _don(k: String, e: Vector3) -> void:
	var c: Array = _don_c.get(k, [])
	if c.is_empty():
		var i: int = _kem[k]
		var g := _isk.get_bone_global_rest(i).basis.orthonormalized()
		var yer := _isk.get_bone_rest(i).basis.orthonormalized()
		c = [i, yer * g.inverse(), g]
		_don_c[k] = c
	_isk.set_bone_pose_rotation(c[0], ((c[1] as Basis) * Basis.from_euler(e) * (c[2] as Basis)).get_rotation_quaternion())


func _poz() -> void:
	var s := sin(_faz) * _yuru
	var nefes := sin(_t * 1.8) * 0.018
	var etek := 0.55 if model in ETEKLI else 1.0
	var o := _otur
	# bacaklar: yürürken salınır, otururken kalça ve diz 90 derece
	_don("bacak_L", Vector3(-s * 0.42 * etek - 1.5 * o, 0, 0.06 * o))
	_don("bacak_R", Vector3(s * 0.42 * etek - 1.5 * o, 0, -0.06 * o))
	_don("baldir_L", Vector3(maxf(0, -cos(_faz)) * 0.75 * _yuru * etek + 1.45 * o, 0, 0))
	_don("baldir_R", Vector3(maxf(0, cos(_faz)) * 0.75 * _yuru * etek + 1.45 * o, 0, 0))
	_isk.set_bone_pose_position(_kem["kalca"], _isk.get_bone_rest(_kem["kalca"]).origin + Vector3(0, absf(cos(_faz)) * 0.022 * _yuru, 0))
	# baş: etrafa bakma, konuşurken başı sallama, jestler
	var bas := Vector3(-nefes, sin(_t * 0.6) * 0.18 * (1.0 - _yuru), sin(_t * 1.1) * 0.03)
	if bakis != Vector3.ZERO:
		var yerel := to_local(bakis)
		bas.y = clampf(atan2(yerel.x, yerel.z), -0.8, 0.8) + sin(_t * 0.6) * 0.05
		bas.x = clampf(-atan2(yerel.y - 1.35, Vector2(yerel.x, yerel.z).length()), -0.4, 0.4)
	var kon := clampf(konusuyor, 0.0, 1.0)
	bas.x += sin(_t * 7.0) * 0.04 * kon
	var j := 0.0
	if _jest_t < 1.2:
		j = sin(_jest_t / 1.2 * PI)
	if _jest == "evet":
		bas.x += sin(_jest_t * 14.0) * 0.22 * j
	elif _jest == "hayir":
		bas.y += sin(_jest_t * 12.0) * 0.38 * j
	_don("kafa", bas)
	var govde_on := 0.12 * o + (0.08 if _jest == "hayir" else 0.0) * j
	_don("govde", Vector3(nefes + govde_on, s * 0.10, 0))
	# kollar: otururken eller masada/dizde, konuşurken el hareketi
	var kol := s * 0.5
	var el1 := sin(_t * 3.1) * 0.35 * kon
	var el2 := sin(_t * 2.3 + 1.0) * 0.3 * kon
	var sev := 0.0
	if _jest == "evet":
		sev = j  # sevinçle elini kaldırır
	_don("kol_L", Vector3(kol - 0.55 * o - el1 * 0.5, 0, -0.04 - 0.05 * o))
	_don("onkol_L", Vector3(-0.18 - 0.75 * o - el1, 0, -0.2 * o))
	_don("kol_R", Vector3(-kol - 0.55 * o - el2 * 0.5 - 1.2 * sev, 0, 0.04 + 0.05 * o + 0.2 * sev))
	_don("onkol_R", Vector3(-0.18 - 0.75 * o - el2 - 0.6 * sev, 0, 0.2 * o))
