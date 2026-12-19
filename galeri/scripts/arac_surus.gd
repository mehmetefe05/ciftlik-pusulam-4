class_name AracSurus
extends CharacterBody3D
## Oyuncunun sürdüğü araç. Hafif ama gerçekçi bir "bisiklet modeli" araç fiziği:
##  - Lastik yanal kuvveti kayma açısından gelir ve tutuş sınırında doyar (tanh eğrisi).
##  - Hızlanma ve frende ağırlık ön/arka dingile aktarılır (fren yaparken önü daha iyi tutar).
##  - Arkadan itişli, otomatik vitesli motor: devir, vites, tork eğrisi, motor freni.
##  - Direksiyon hız arttıkça daha az döner ve daha yavaş tepki verir.
##  - Gövde yatışı ve burun dalışı küçük, yay ve amortisörle sönümlenir.
##  - El freni arka tekerlerin tutuşunu kırar; kontrollü kaydırma yapılabilir.
## Kaynaklar: Marco Monster "Car Physics for Games" (kayma açısı, ağırlık aktarımı, sürtünme),
## BeamNG girdi filtresi (hıza göre direksiyon sınırlama). Çarpışma için CharacterBody3D kullanılır:
## RigidBody tabanlı araçtan çok daha ucuzdur ve tablette kararlı çalışır.
## Yerden yükseklik kasabanın zemin formülünden gelir.

signal carpti(siddet: float)

## girdiler (Kontroller doldurur): -1 sol .. 1 sağ, 0..1
var direksiyon_girdi := 0.0
var gaz := 0.0
var fren := 0.0
var el_freni := false

## araç özellikleri (varsayılan: oyuncunun dizel pikabı)
var kutle := 1750.0            # kg
var dingil := 2.95             # m (dingil mesafesi)
var on_oran := 0.52            # ağırlığın öndeki payı
var agirlik_merkezi := 0.62    # ağırlık merkezi yüksekliği (m)
var teker_r := 0.36
var max_direksiyon := deg_to_rad(36.0)
var tutus := 0.9               # lastik sürtünme katsayısı (kuru asfalt ~1)
var on_sertlik := 13.0         # ön/arka yanal sertlik (yük başına, 1/rad); arka daha sert: araç hafif önden kaçar (kararlı)
var arka_sertlik := 16.0
var max_tork := 290.0          # Nm
var tork_devri := 2200.0
var rolanti := 800.0
var kesme := 4300.0
var vites_oranlari := [3.9, 2.3, 1.45, 1.0, 0.78]
var son_oran := 3.7
var geri_oran := 3.6
var verim := 0.85
var cd_a := 1.25               # sürüklenme katsayısı x ön alan
var max_hiz := 38.0            # hız sınırlayıcı (m/s, ~137 km/s)

## durum
var hiz := 0.0                 # ileri hız (m/s), eksi geri
var yanal := 0.0               # yanal hız (m/s), sola artı
var yaw_hiz := 0.0             # rad/s, sola dönüş artı
var yon := 0.0                 # y ekseni açısı
var direksiyon := 0.0          # ön tekerlek açısı (rad), sola artı
var devir := 800.0
var vites := 1                 # 1..n, -1 geri
var mesafe := 0.0
var model: AracModel
var gorsel: Node3D             # model + gölge; fizik adımları arasında yumuşatılarak çizilir
var kasaba: Kasaba
var kilitli := false

var _dir_girdi := 0.0          # yumuşatılmış direksiyon girdisi
var _ax := 0.0                 # boyuna ivme (ağırlık aktarımı için)
var _ay := 0.0
var _vites_bekle := 0.0
var _yatis := 0.0
var _yatis_h := 0.0
var _dalis := 0.0
var _dalis_h := 0.0
var _carpma_bekleme := 0.0
var _onceki_tf := Transform3D.IDENTITY
var _simdiki_tf := Transform3D.IDENTITY

const G := 9.81
const ALT_ADIM := 4


func kur(k: Kasaba, model_adi: String, renk: Color, kir := 0.0, pas := 0.0) -> void:
	kasaba = k
	# Fizik saniyede 30 kez çalışır; ekran 60 kare çizebilir. Görsel ayrı bir düğümde iki fizik
	# adımı arasında ara değerle çizilir: araç ve kamera titremeden, akıcı hareket eder.
	gorsel = Node3D.new()
	gorsel.name = "Gorsel"
	gorsel.top_level = true
	add_child(gorsel)
	model = AracModel.yap(model_adi, renk, kir, pas)
	gorsel.add_child(model)
	var s := model.sinir()
	dingil = clampf(s.size.z * 0.6, 2.3, 3.1)
	teker_r = model.teker_yaricap
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(s.size.x * 0.96, 1.0, s.size.z * 0.97)
	cs.shape = b
	cs.position = Vector3(s.get_center().x, 0.9, s.get_center().z)
	add_child(cs)
	gorsel.add_child(Kasaba.golge_yap(s))
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	safe_margin = 0.04
	wall_min_slide_angle = deg_to_rad(5)


func konumla(p: Vector3, yaw: float) -> void:
	yon = yaw
	hiz = 0.0
	yanal = 0.0
	yaw_hiz = 0.0
	vites = 1
	global_position = Vector3(p.x, kasaba.zemin_y(p.x, p.z), p.z)
	rotation = Vector3(0, yon, 0)
	_onceki_tf = global_transform
	_simdiki_tf = global_transform
	if gorsel:
		gorsel.global_transform = global_transform


func km_saat() -> float:
	return Vector2(hiz, yanal).length() * 3.6


## Motor sesi için 0 (rölanti) .. 1 (kesme devri)
func motor_oran() -> float:
	return clampf((devir - rolanti) / (kesme - rolanti), 0.0, 1.0)


func _tork(rpm: float) -> float:
	# dizel benzeri eğri: düşük devirde dolgun, tepeden sonra düşer
	var x := (rpm - tork_devri) / 2200.0
	return max_tork * clampf(1.0 - x * x * 0.55, 0.45, 1.0)


func _vites_orani() -> float:
	return -geri_oran if vites < 0 else float(vites_oranlari[vites - 1])


## Hıza göre en büyük direksiyon açısı: 30 km/s'te ~%50, 60 km/s'te ~%25, 90 km/s'te ~%15.
func _dir_siniri(v: float) -> float:
	return max_direksiyon / (1.0 + pow(absf(v) / 8.0, 1.5))


func _physics_process(dt: float) -> void:
	if kasaba == null:
		return
	_carpma_bekleme = maxf(0.0, _carpma_bekleme - dt)
	var gz := gaz if not kilitli else 0.0
	var fr := fren if not kilitli else 1.0
	var ef := el_freni or kilitli
	var v := Vector2(hiz, yanal).length()

	# --- direksiyon: girdi hıza göre sınırlanır ve hıza göre yavaşlayan bir hızla döner
	var hedef := -direksiyon_girdi
	var oran_hiz := clampf(v / 25.0, 0.0, 1.0)
	var donme := lerpf(3.4, 1.6, oran_hiz) if absf(hedef) > absf(_dir_girdi) and signf(hedef) == signf(_dir_girdi) else lerpf(5.0, 3.0, oran_hiz)
	_dir_girdi = move_toward(_dir_girdi, hedef, donme * dt)
	direksiyon = _dir_girdi * _dir_siniri(v)

	# --- vites kutusu (otomatik)
	_vites_bekle = maxf(0.0, _vites_bekle - dt)
	if fr > 0.05 and hiz < 0.6 and gz < 0.05:
		vites = -1                        # durunca frene basılı tutmak geri vitese alır
	elif gz > 0.05 and vites < 0 and hiz > -0.6:
		vites = 1
	var tekerden_devir := absf(hiz) / teker_r * absf(_vites_orani()) * son_oran * 60.0 / TAU
	if vites > 0 and _vites_bekle <= 0.0:
		if tekerden_devir > kesme * 0.93 and vites < vites_oranlari.size():
			vites += 1
			_vites_bekle = 0.35
		elif vites > 1:
			var alt_devir := absf(hiz) / teker_r * float(vites_oranlari[vites - 2]) * son_oran * 60.0 / TAU
			if alt_devir < kesme * (0.62 if gz > 0.6 else 0.5):
				vites -= 1
				_vites_bekle = 0.3
	var hedef_devir := maxf(rolanti + gz * 900.0 * (1.0 if absf(hiz) < 2.0 else 0.0), tekerden_devir)
	devir = lerpf(devir, clampf(hedef_devir, rolanti, kesme), minf(1.0, dt * 8.0))

	# --- alt adımlarla lastik kuvvetleri (30 Hz fizikte kararlı kalsın)
	var h := dt / ALT_ADIM
	var a := dingil * (1.0 - on_oran)   # ağırlık merkezinden ön dingile
	var b := dingil * on_oran           # ağırlık merkezinden arka dingile
	var iz := kutle * a * b * 1.15      # dönme ataleti
	for _i in ALT_ADIM:
		# dingil yükleri (ağırlık aktarımı)
		var aktar := agirlik_merkezi / dingil * kutle * _ax
		var fz_on := maxf(kutle * G * on_oran - aktar, kutle * G * 0.15)
		var fz_arka := maxf(kutle * G * (1.0 - on_oran) + aktar, kutle * G * 0.15)
		# boyuna kuvvetler: ileri viteste gaz iter, fren durdurur; geri viteste fren pedalı geri iter, gaz durdurur
		var itis := 0.0
		var fren_kuv := 0.0
		if vites > 0:
			if gz > 0.01 and _vites_bekle <= 0.0 and hiz < max_hiz:
				var tork := _tork(devir) * gz
				if devir >= kesme * 0.99:
					tork *= 0.2
				itis = tork * _vites_orani() * son_oran * verim / teker_r
			if fr > 0.01:
				fren_kuv = fr * kutle * G * 0.95
		else:
			if fr > 0.01 and hiz > -4.5:
				itis = -_tork(devir) * fr * 0.35 * geri_oran * son_oran * verim / teker_r
			if gz > 0.01:
				fren_kuv = gz * kutle * G * 0.9
		# yuvarlanma direnci, hava direnci ve motor freni
		var direnc := kutle * G * 0.013 + cd_a * 0.6 * hiz * hiz
		if gz <= 0.01 and vites > 0:
			direnc += kutle * G * 0.03 * motor_oran()
		var on_fren := fren_kuv * 0.65
		var arka_fren := fren_kuv * 0.35 + (kutle * G * 0.5 if ef else 0.0)
		# arka tekerin boyuna kuvveti (itiş + fren), tutuş sınırında
		var max_arka := tutus * fz_arka
		var fx_arka := clampf(itis, -max_arka, max_arka)
		# çekiş kontrolü: arka teker yana kayıyorsa gazı kıs (el freni yokken)
		if not ef and absf(atan2(yanal - b * yaw_hiz, maxf(absf(hiz), 2.5))) > 0.08:
			fx_arka *= 0.55
		var fren_top := (on_fren + arka_fren + direnc) * signf(hiz)
		if absf(hiz) < 0.4 and itis == 0.0:
			fren_top = hiz * kutle / maxf(h, 0.001) * 0.5   # durunca kaymasın
		# kayma açıları (düşük hızda tanımsızlaşmasın diye en az 2,5 m/s)
		var vx := maxf(absf(hiz), 2.5)
		var alfa_on := atan2(yanal + a * yaw_hiz, vx) - direksiyon * signf(hiz if absf(hiz) > 0.2 else 1.0)
		var alfa_arka := atan2(yanal - b * yaw_hiz, vx)
		# yanal kuvvetler: doğrusal bölgede sertlik, sınırda tutuş (tanh ile yumuşak doyum)
		var max_on := tutus * fz_on
		var max_arka_yan := sqrt(maxf(0.0, max_arka * max_arka - fx_arka * fx_arka))
		if ef:
			max_arka_yan *= 0.38
		var fy_on := -max_on * tanh(on_sertlik * fz_on * alfa_on / maxf(max_on, 1.0))
		var fy_arka := -max_arka_yan * tanh(arka_sertlik * fz_arka * alfa_arka / maxf(max_arka_yan, 1.0))
		# hareket denklemleri (gövde ekseni)
		var c := cos(direksiyon)
		var s := sin(direksiyon)
		var ax := (fx_arka - fy_on * s - fren_top) / kutle
		var ay := (fy_arka + fy_on * c) / kutle
		var r_ivme := (a * fy_on * c - b * fy_arka) / iz
		# denge kontrolü (ESP): el freni çekili değilken dönüş hızını tutuşun izin verdiği
		# geometrik dönüşe çeker ve yan kaymayı söndürür; savrulmayı önler, el freniyle kaydırmaya izin verir
		if not ef:
			var r_lim := tutus * G * 0.9 / maxf(absf(hiz), 1.0)
			var r_hedef := clampf(hiz * tan(direksiyon) / dingil, -r_lim, r_lim)
			r_ivme += (r_hedef - yaw_hiz) * 3.0
			ay -= yanal * 1.2
		hiz += (ax + yanal * yaw_hiz) * h
		yanal += (ay - hiz * yaw_hiz) * h
		yaw_hiz += r_ivme * h
		_ax = lerpf(_ax, ax, 0.25)
		_ay = lerpf(_ay, ay - 0.0, 0.25)
		# düşük hızda geometrik (kaymasız) dönüşe yumuşak geçiş
		var k := clampf(1.0 - absf(hiz) / 4.0, 0.0, 1.0)
		if k > 0.0:
			var r_geo := hiz * tan(direksiyon) / dingil
			yaw_hiz = lerpf(yaw_hiz, r_geo, k * 0.5)
			yanal = lerpf(yanal, 0.0, k * 0.5)
		# fren ya da direnç yön değiştirmesin
		if gz <= 0.01 and vites > 0 and hiz < 0.0 and fr <= 0.01:
			hiz = minf(hiz + 3.0 * h, 0.0)
	yon += yaw_hiz * dt

	# --- dünyada hareket
	var ileri := Vector3(-sin(yon), 0, -cos(yon))
	var sol := Vector3(-cos(yon), 0, sin(yon))
	var once := global_position
	velocity = ileri * hiz + sol * yanal
	move_and_slide()
	# --- çarpışma: darbe sesi ve sarsıntı, sonra gerçek hızı gövde eksenine geri yaz
	if get_slide_collision_count() > 0:
		var col := get_slide_collision(0)
		var n := col.get_normal()
		n.y = 0
		var darbe := absf(velocity.dot(n.normalized())) if n.length() > 0.01 else 0.0
		var gercek := get_real_velocity()
		if darbe > 2.5 and _carpma_bekleme <= 0.0:
			_carpma_bekleme = 0.6
			carpti.emit(darbe)
			gercek = gercek * 0.35 + n.normalized() * minf(darbe * 0.15, 1.5)
			yaw_hiz *= 0.4
		else:
			gercek *= 1.0 - minf(1.0, dt * 1.5)
		hiz = gercek.dot(ileri)
		yanal = gercek.dot(sol)
	# --- zemin yüksekliği ve eğim
	var p := global_position
	p.y = kasaba.zemin_y(p.x, p.z)
	global_position = p
	var on_y := kasaba.zemin_y(p.x + ileri.x * 1.4, p.z + ileri.z * 1.4)
	var arka_y := kasaba.zemin_y(p.x - ileri.x * 1.4, p.z - ileri.z * 1.4)
	var egim := atan2(on_y - arka_y, 2.8)
	rotation = Vector3(egim, yon, 0)
	# --- gövde: virajda dışa az yatış, hızlanınca kalkış, frende burun dalışı (yay + amortisör)
	var yatis_hedef := clampf(-_ay * 0.0032, -0.03, 0.03)
	var dalis_hedef := clampf(_ax * 0.0035, -0.035, 0.025)
	_yatis_h += ((yatis_hedef - _yatis) * 160.0 - _yatis_h * 17.0) * dt
	_yatis += _yatis_h * dt
	_dalis_h += ((dalis_hedef - _dalis) * 160.0 - _dalis_h * 17.0) * dt
	_dalis += _dalis_h * dt
	_onceki_tf = _simdiki_tf
	_simdiki_tf = global_transform
	if model:
		model.rotation = Vector3(_dalis, 0, _yatis)
		mesafe += (global_position - once).dot(ileri)
		model.tekerleri_dondur(mesafe, direksiyon)


func _process(_dt: float) -> void:
	if gorsel:
		gorsel.global_transform = _onceki_tf.interpolate_with(_simdiki_tf, Engine.get_physics_interpolation_fraction())


## Kameranın izlediği, yumuşatılmış konum ve yön.
func gorsel_konum() -> Vector3:
	return gorsel.global_position if gorsel else global_position


func gorsel_yon() -> float:
	return gorsel.global_rotation.y if gorsel else yon
