class_name KameraTakip
extends Camera3D
## Aracı arkadan izleyen kamera. Parmakla ekranın boş yerinde kaydırınca etrafa bakılır,
## bırakınca yavaşça arkaya döner. Çarpınca kısa bir sarsıntı yapar.

var hedef: AracSurus
var mesafe := 7.2
var yukseklik := 2.7
var bakis_aci := 0.0      # kullanıcının kaydırdığı ek açı (radyan)
var bakis_dikey := 0.0
var _yon := 0.0
var _sarsinti := 0.0
var _konum := Vector3.ZERO
var _ilk := true


func _ready() -> void:
	fov = 62.0
	near = 0.2
	far = 900.0


func sars(guc: float) -> void:
	_sarsinti = clampf(guc, 0.0, 1.0)


func kaydir(fark: Vector2) -> void:
	bakis_aci -= fark.x * 0.006
	bakis_dikey = clampf(bakis_dikey + fark.y * 0.004, -0.25, 0.6)


func _process(dt: float) -> void:
	if hedef == null:
		return
	var arac_yon := hedef.gorsel_yon()
	# geri giderken kamera dönmesin
	_yon = lerp_angle(_yon, arac_yon, minf(1.0, dt * (3.0 if hedef.hiz >= -0.5 else 0.6)))
	if _ilk:
		_yon = arac_yon
	bakis_aci = move_toward(bakis_aci, 0.0, dt * 0.5 * (1.0 if absf(hedef.hiz) > 1.0 else 0.2))
	bakis_dikey = move_toward(bakis_dikey, 0.0, dt * 0.2)
	var a := _yon + bakis_aci
	var hiz_ek := clampf(absf(hedef.hiz) / 20.0, 0.0, 1.0)
	var m := mesafe + hiz_ek * 1.5
	var merkez := hedef.gorsel_konum() + Vector3(0, 1.2, 0)
	var istenen := merkez + Vector3(sin(a) * m, yukseklik + bakis_dikey * 4.0, cos(a) * m)
	# yere göre en az yükseklik
	var zemin := hedef.kasaba.zemin_y(istenen.x, istenen.z) + 0.8
	istenen.y = maxf(istenen.y, zemin)
	if _ilk:
		_konum = istenen
		_ilk = false
	_konum = _konum.lerp(istenen, minf(1.0, dt * 6.0))
	var s := Vector3.ZERO
	if _sarsinti > 0.0:
		s = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _sarsinti * 0.25
		_sarsinti = maxf(0.0, _sarsinti - dt * 2.5)
	global_position = _konum + s
	var bakis := merkez - _konum
	bakis.y = 0.0
	look_at(merkez + bakis.normalized() * 2.0 + s * 0.5, Vector3.UP)
	fov = lerpf(fov, 62.0 + hiz_ek * 8.0, minf(1.0, dt * 2.0))
