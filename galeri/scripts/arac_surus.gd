class_name AracSurus
extends CharacterBody3D
## Oyuncunun sürdüğü araç: kolay (arcade) sürüş. Yerden yükseklik kasabanın zemin
## formülünden gelir; binalara ve eşyalara çarpınca ses, sarsıntı ve hız kaybı olur.

signal carpti(siddet: float)

## girdiler (Kontroller doldurur): -1 sol .. 1 sağ, 0..1
var direksiyon_girdi := 0.0
var gaz := 0.0
var fren := 0.0
var el_freni := false

## araç özellikleri (pikap: yavaş ve ağır)
var max_hiz := 21.0       # m/s (~75 km/s)
var geri_max := 6.0
var ivme := 4.2
var fren_gucu := 11.0
var surtunme := 1.6
var max_direksiyon := deg_to_rad(34.0)
var dingil := 2.9

var hiz := 0.0            # ileri hız (m/s), eksi geri
var yon := 0.0            # y ekseni açısı
var direksiyon := 0.0     # gerçek tekerlek açısı (yumuşatılmış)
var mesafe := 0.0         # tekerlek dönüşü için
var model: AracModel
var kasaba: Kasaba
var kilitli := false      # galeriye girince sürüş durur
var _yatis := Vector2.ZERO
var _yuk_hiz := 0.0
var _carpma_bekleme := 0.0


func kur(k: Kasaba, model_adi: String, renk: Color, kir := 0.0, pas := 0.0) -> void:
	kasaba = k
	model = AracModel.yap(model_adi, renk, kir, pas)
	add_child(model)
	var s := model.sinir()
	dingil = maxf(2.3, s.size.z * 0.6)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(s.size.x * 0.96, 1.0, s.size.z * 0.97)
	cs.shape = b
	cs.position = Vector3(s.get_center().x, 0.9, s.get_center().z)
	add_child(cs)
	add_child(Kasaba.golge_yap(s))
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	safe_margin = 0.04
	wall_min_slide_angle = deg_to_rad(5)


func konumla(p: Vector3, yaw: float) -> void:
	yon = yaw
	hiz = 0.0
	global_position = Vector3(p.x, kasaba.zemin_y(p.x, p.z), p.z)
	rotation = Vector3(0, yon, 0)


func km_saat() -> float:
	return absf(hiz) * 3.6


func _physics_process(dt: float) -> void:
	if kasaba == null:
		return
	_carpma_bekleme = maxf(0.0, _carpma_bekleme - dt)
	var gz := gaz if not kilitli else 0.0
	var fr := fren if not kilitli else 1.0
	# --- boyuna: gaz, fren, geri vites (frene basılı tutunca durup geri gider)
	if gz > 0.01:
		if hiz < -0.3:
			hiz = move_toward(hiz, 0.0, fren_gucu * gz * dt)
		else:
			var oran := 1.0 - clampf(hiz / max_hiz, 0.0, 1.0)
			hiz += ivme * gz * (0.35 + 0.65 * oran) * dt
	if fr > 0.01:
		if hiz > 0.3:
			hiz = move_toward(hiz, 0.0, fren_gucu * fr * dt)
		else:
			hiz = move_toward(hiz, -geri_max, ivme * 0.7 * fr * dt)
	if gz <= 0.01 and fr <= 0.01:
		hiz = move_toward(hiz, 0.0, surtunme * dt * (1.0 + absf(hiz) * 0.04))
	if el_freni:
		hiz = move_toward(hiz, 0.0, fren_gucu * 1.4 * dt)
	hiz = clampf(hiz, -geri_max, max_hiz)
	# --- direksiyon: hız arttıkça açı azalır (kolay sürüş)
	var hiz_oran := clampf(absf(hiz) / max_hiz, 0.0, 1.0)
	var hedef_dir := -direksiyon_girdi * max_direksiyon * lerpf(1.0, 0.42, hiz_oran)
	direksiyon = move_toward(direksiyon, hedef_dir, dt * 2.6)
	var donus := hiz / dingil * tan(direksiyon)
	yon += donus * dt
	var ileri := Vector3(sin(yon), 0, cos(yon)) * -1.0
	# Godot'ta aracın önü -Z: yaw=0 iken ileri (0,0,-1)
	ileri = Vector3(-sin(yon), 0, -cos(yon))
	var once := global_position
	velocity = ileri * hiz
	move_and_slide()
	# --- çarpışma
	if get_slide_collision_count() > 0:
		var c := get_slide_collision(0)
		var n := c.get_normal()
		n.y = 0
		var darbe := absf(ileri.dot(n.normalized())) * absf(hiz) if n.length() > 0.01 else 0.0
		if darbe > 2.5 and _carpma_bekleme <= 0.0:
			_carpma_bekleme = 0.6
			carpti.emit(darbe)
			hiz *= -0.22
		else:
			# sürtünerek yavaşla
			hiz *= 1.0 - minf(1.0, dt * 1.8)
	# --- zemin yüksekliği ve eğim
	var p := global_position
	var y := kasaba.zemin_y(p.x, p.z)
	p.y = y
	global_position = p
	var on_y := kasaba.zemin_y(p.x + ileri.x * 1.4, p.z + ileri.z * 1.4)
	var arka_y := kasaba.zemin_y(p.x - ileri.x * 1.4, p.z - ileri.z * 1.4)
	var egim := atan2(on_y - arka_y, 2.8)
	# gövde yatışı: viraj ve hızlanmaya göre hafif
	var ivme_su_an := (hiz - _yuk_hiz) / maxf(dt, 0.001)
	_yuk_hiz = hiz
	_yatis = _yatis.lerp(Vector2(clampf(-ivme_su_an * 0.004, -0.04, 0.04), clampf(donus * hiz * 0.006, -0.07, 0.07)), minf(1.0, dt * 5.0))
	rotation = Vector3(egim, yon, 0)
	if model:
		model.rotation = Vector3(_yatis.x, 0, _yatis.y)
		mesafe += (global_position - once).length() * signf(hiz)
		model.tekerleri_dondur(mesafe, direksiyon)
