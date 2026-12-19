class_name AracInceleme
extends Node3D
## Araç alırken göz kontrolü, düğmesiz: oyuncu ekranı kaydırarak arabanın etrafında döner, iki parmakla
## (ya da fare tekerleğiyle) yaklaşır; mesafe gövdeden ölçülür. Kamera bir parçaya yeterince yakından ve karşıdan baktığında o
## parçanın durumu öğrenilir; gözle görülebilen bir kusur görüş alanına girince parlar ve listeye eklenir.
## Gizli kusurlar (şanzıman, yağ yakma, km) gözle görülmez.

signal bulundu(satir: String)

const DONUS_HIZ := 0.006          # piksel başına radyan
const BAKIS_SURE := 0.35          # bir noktayı bu kadar süre görünce sayılır

var arac: AracModel
var a: Dictionary                 # araç verisi (AracVeri.uret)
var kamera: Camera3D
var aktif := false
var yaw := -2.3                   # araca göre açı (0: arkadan, -PI/2: soldan)
var pitch := 0.3
var mesafe := 2.6
var _hedef_yaw := -2.3
var _hedef_pitch := 0.3
var _hedef_mesafe := 2.6
var _noktalar: Array = []         # {"tur": "parca"/"kusur", "ad", "parca", "p": yerel, "n": yerel normal, "menzil", "sure", "tamam", "isaret"}
var _dokunuslar := {}
var _cimdik := 0.0
var _parlak_mat: StandardMaterial3D
var _halka: Texture2D


func kur(arac_p: AracModel, veri: Dictionary, kam: Camera3D) -> void:
	arac = arac_p
	a = veri
	kamera = kam
	_parlak_mat = StandardMaterial3D.new()
	_parlak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_parlak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_parlak_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_parlak_mat.albedo_texture = _halka_dokusu()
	_parlak_mat.albedo_color = Color(1.0, 0.72, 0.15, 1.0)
	_parlak_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_parlak_mat.no_depth_test = false
	_noktalari_kur()
	aktif = true


func bitir() -> void:
	aktif = false
	if OS.get_environment("INCELE_HATA") != "":
		for o: Dictionary in _noktalar:
			print("INCELE ", o["tur"], " ", o["ad"], " p=", o["p"], " tamam=", o["tamam"])
	for o: Dictionary in _noktalar:
		if o.has("isaret") and is_instance_valid(o["isaret"]):
			(o["isaret"] as Node3D).queue_free()
	_noktalar.clear()


## Arabanın sınır kutusundan parça bölgeleri ve kusur yerleri (araç yerel koordinatı: ön -z, sağ +x).
func _noktalari_kur() -> void:
	var s := arac.sinir()
	var x0 := s.position.x
	var x1 := s.end.x
	var z0 := s.position.z    # ön
	var z1 := s.end.z         # arka
	var h := s.end.y
	var kaput_y := h * 0.66
	var orta := (z0 + z1) * 0.5
	var on_teker := Vector3(x0 + 0.08, 0.32, z0 + (z1 - z0) * 0.2)
	var arka_teker := Vector3(x1 - 0.08, 0.32, z1 - (z1 - z0) * 0.2)
	for t in arac.tekerler:
		var p := arac.to_local(t.global_position)
		if arac.on_tekerler.has(t) and p.x < 0:
			on_teker = p + Vector3(-0.1, 0, 0)
		elif not arac.on_tekerler.has(t) and p.x > 0:
			arka_teker = p + Vector3(0.1, 0, 0)
	# parça bölgeleri: bakınca durumu öğrenilir (her parça bir kez, birden çok yerden görülebilir)
	_ekle_parca("kaporta", Vector3(x0, 0.62, orta), Vector3(-1, 0, 0), 4.6)
	_ekle_parca("kaporta", Vector3(x1, 0.62, orta), Vector3(1, 0, 0), 4.6)
	_ekle_parca("boya", Vector3(0, kaput_y, z0 + 0.7), Vector3(0, 1, -0.3).normalized(), 4.8)
	_ekle_parca("boya", Vector3(0, h, orta), Vector3(0, 1, 0), 4.8)
	_ekle_parca("lastik", on_teker, Vector3(-1, 0, 0), 2.9)
	_ekle_parca("lastik", arka_teker, Vector3(1, 0, 0), 2.9)
	_ekle_parca("ic", Vector3(x0, h * 0.72, orta - 0.15), Vector3(-1, 0.1, 0).normalized(), 2.7)
	_ekle_parca("ic", Vector3(x1, h * 0.72, orta - 0.15), Vector3(1, 0.1, 0).normalized(), 2.7)
	_ekle_parca("motor", Vector3(0, kaput_y - 0.1, z0), Vector3(0, 0.4, -1).normalized(), 3.0)
	# kusur yerleri: yalnız gözle fark edilebilenler parlar
	var yer := {
		"Ön tamponda çizikler var": [Vector3(x1 * 0.62, 0.42, z0 + 0.03), Vector3(0.35, 0, -1), 3.0],
		"Sağ çamurlukta göçük var": [Vector3(x1, 0.68, z0 + 0.7), Vector3(1, 0, 0), 3.2],
		"Arka kapıda vuruk var": [Vector3(x0, 0.6, orta + 0.45), Vector3(-1, 0, 0), 3.2],
		"Bir kapı boyalı, renk tonu farklı": [Vector3(x0, 0.75, orta - 0.4), Vector3(-1, 0, 0), 3.6],
		"Kaput değişmiş gibi": [Vector3(0, kaput_y, z0 + 0.55), Vector3(0, 1, -0.4), 3.6],
		"Tavanda dolu izleri var": [Vector3(0, h, orta + 0.1), Vector3(0, 1, 0), 3.2],
		"Boya solmuş, cila istiyor": [Vector3(x0 * 0.4, kaput_y, z0 + 0.85), Vector3(0, 1, -0.2), 4.0],
		"Lastikler kel": [on_teker, Vector3(-1, 0, 0), 2.6],
		"Bir jant eğik": [arka_teker, Vector3(1, 0, 0), 2.6],
		"Koltuk yırtık": [Vector3(x0 * 0.35, h * 0.55, orta - 0.25), Vector3(-1, 0.25, 0), 2.5],
		"Torpido çatlak": [Vector3(x0 * 0.3, h * 0.64, orta - 0.85), Vector3(-1, 0.4, 0.2), 2.5],
		"İçeride sigara kokusu var": [Vector3(0, h * 0.7, orta), Vector3(-1, 0.2, 0), 2.5],
		"Motordan yağ sızıyor": [Vector3(x0 * 0.3, kaput_y - 0.15, z0 + 0.05), Vector3(0, 0.3, -1), 2.6],
		"Akü zayıf görünüyor": [Vector3(x1 * 0.4, kaput_y - 0.12, z0 + 0.05), Vector3(0, 0.3, -1), 2.6],
		"Triger kayışı eskimiş": [Vector3(0, kaput_y - 0.2, z0 + 0.03), Vector3(0, 0.2, -1), 2.4],
	}
	for kus: Dictionary in a["kusurlar"]:
		if not kus["gorulur"] or not yer.has(kus["ad"]):
			continue
		var y: Array = yer[kus["ad"]]
		var o := {"tur": "kusur", "ad": kus["ad"], "parca": kus["parca"], "p": y[0], "n": (y[1] as Vector3).normalized(),
			"menzil": y[2], "sure": 0.0, "tamam": (a["bilinen"] as Array).has(kus["ad"])}
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.34, 0.34)
		m.mesh = q
		m.material_override = _parlak_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = o["tamam"]
		arac.add_child(m)
		m.position = o["p"] + o["n"] * 0.04
		o["isaret"] = m
		_noktalar.append(o)


func _ekle_parca(parca: String, p: Vector3, n: Vector3, menzil: float) -> void:
	_noktalar.append({"tur": "parca", "ad": parca, "parca": parca, "p": p, "n": n.normalized(), "menzil": menzil, "sure": 0.0,
		"tamam": (a["incelenen"] as Array).has(parca)})


func _process(dt: float) -> void:
	if not aktif or not is_instance_valid(arac):
		return
	# kamera: hedefe yumuşak yaklaşır (parmak bırakılınca da kısa süre kayar)
	var k := 1.0 - exp(-dt * 10.0)
	yaw = lerp_angle(yaw, _hedef_yaw, k)
	pitch = lerpf(pitch, _hedef_pitch, k)
	mesafe = lerpf(mesafe, _hedef_mesafe, k)
	var oyun := get_parent()
	if oyun and oyun.get("_kamera_tw") and (oyun._kamera_tw as Tween).is_running():
		return
	# yörünge arabanın gövdesinden ölçülür (elips): yaklaşınca kamera arabanın içine girmez,
	# bakış da arabanın ortası yerine kameraya en yakın yüzeye kayar (teker, kapı, kaput yakından görülür)
	var s := arac.sinir()
	var hx := maxf(0.5, s.size.x * 0.5)
	var hz := maxf(0.8, s.size.z * 0.5)
	var cz := s.position.z + hz
	var yon := Vector3(sin(yaw), 0, cos(yaw))
	var r_kutu := 1.0 / sqrt((yon.x / hx) ** 2 + (yon.z / hz) ** 2)
	var yatay := r_kutu + mesafe
	var yerel_poz := Vector3(0, 0, cz) + yon * yatay * cos(pitch) + Vector3(0, 0.75 + sin(pitch) * yatay, 0)
	yerel_poz.y = maxf(yerel_poz.y, 0.35)
	var yakin := clampf((3.2 - mesafe) / 2.6, 0.0, 1.0) * 0.85
	var yuzey := Vector3(clampf(yerel_poz.x, -hx * 0.9, hx * 0.9), clampf(yerel_poz.y - 0.35, 0.3, s.end.y * 0.85),
		clampf(yerel_poz.z, s.position.z + 0.2, s.end.z - 0.2))
	var bakis := Vector3(0, 0.75, cz).lerp(yuzey, yakin)
	var poz := arac.global_transform * yerel_poz
	var hedef := Transform3D(Basis(), poz).looking_at(arac.global_transform * bakis, Vector3.UP)
	kamera.global_transform = kamera.global_transform.interpolate_with(hedef, 1.0 - exp(-dt * 14.0))
	kamera.fov = lerpf(kamera.fov, 58.0, k)
	_gorus_kontrol(dt)
	# bulunan kusurlar nabız gibi parlar
	var parla := 0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.008)
	_parlak_mat.albedo_color = Color(1.0, 0.72, 0.15, parla)


func _gorus_kontrol(dt: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	var cam := kamera.global_position
	for o: Dictionary in _noktalar:
		if o["tamam"]:
			continue
		var p: Vector3 = arac.global_transform * (o["p"] as Vector3)
		var n: Vector3 = (arac.global_transform.basis * (o["n"] as Vector3)).normalized()
		var d := cam.distance_to(p)
		var gorur := d < float(o["menzil"]) and n.dot((cam - p) / d) > 0.3 and not kamera.is_position_behind(p)
		if gorur:
			var e := kamera.unproject_position(p)
			# ekranın sol üçte ikisi (sağda bilgi paneli var), kenarlara çok yakın değil
			gorur = e.x > vp.x * 0.05 and e.x < vp.x * 0.6 and e.y > vp.y * 0.05 and e.y < vp.y * 0.95
		o["sure"] = float(o["sure"]) + dt if gorur else maxf(0.0, float(o["sure"]) - dt)
		if float(o["sure"]) >= BAKIS_SURE:
			o["tamam"] = true
			_buldu(o)


func _buldu(o: Dictionary) -> void:
	if o["tur"] == "parca":
		var parca: String = o["parca"]
		# aynı parçanın diğer bakış noktaları da tamam
		for b: Dictionary in _noktalar:
			if b["tur"] == "parca" and b["parca"] == parca:
				b["tamam"] = true
		if not (a["incelenen"] as Array).has(parca):
			(a["incelenen"] as Array).append(parca)
		bulundu.emit("%s: %s" % [AracVeri.PARCA_ADI[parca], AracVeri.durum_sozu(a["durum"][parca])])
		Ses.cal("tik", -10.0, 0.8)
	else:
		if not (a["bilinen"] as Array).has(o["ad"]):
			(a["bilinen"] as Array).append(o["ad"])
		var m: MeshInstance3D = o["isaret"]
		m.visible = true
		m.scale = Vector3.ONE * 0.2
		create_tween().tween_property(m, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bulundu.emit("• " + str(o["ad"]))
		Ses.cal("makine_bip", -14.0, 1.4)


## Görülmemiş, gözle fark edilebilir kusur sayısı (ipucu için).
func kalan_kusur() -> int:
	var n := 0
	for o: Dictionary in _noktalar:
		if o["tur"] == "kusur" and not o["tamam"]:
			n += 1
	return n


# ------------------------------------------------------------------ dokunma: kaydırarak dön, iki parmakla yaklaş
func _unhandled_input(e: InputEvent) -> void:
	if not aktif:
		return
	if e.device == -1:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_dokunuslar[t.index] = t.position
		else:
			_dokunuslar.erase(t.index)
		_cimdik = _iki_parmak_aralik()
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		_dokunuslar[d.index] = d.position
		if _dokunuslar.size() >= 2:
			var yeni := _iki_parmak_aralik()
			if _cimdik > 0.0 and yeni > 0.0:
				_hedef_mesafe = clampf(_hedef_mesafe * _cimdik / yeni, 0.5, 5.0)
			_cimdik = yeni
		elif d.index == 0:
			_dondur(d.relative)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and ((e as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
		_dondur((e as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		var b := (e as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_UP:
			_hedef_mesafe = clampf(_hedef_mesafe * 0.9, 0.5, 5.0)
		elif b == MOUSE_BUTTON_WHEEL_DOWN:
			_hedef_mesafe = clampf(_hedef_mesafe * 1.1, 0.5, 5.0)
	elif e is InputEventMagnifyGesture:
		_hedef_mesafe = clampf(_hedef_mesafe / (e as InputEventMagnifyGesture).factor, 0.5, 5.0)


func _dondur(r: Vector2) -> void:
	_hedef_yaw -= r.x * DONUS_HIZ
	_hedef_pitch = clampf(_hedef_pitch + r.y * DONUS_HIZ * 0.8, -0.05, 1.25)


func _iki_parmak_aralik() -> float:
	if _dokunuslar.size() < 2:
		return 0.0
	var v: Array = _dokunuslar.values()
	return (v[0] as Vector2).distance_to(v[1] as Vector2)


## Test ve ekran görüntüsü için: kamerayı verilen bakışa götürür.
func bak(y: float, p: float, m: float) -> void:
	_hedef_yaw = y
	_hedef_pitch = p
	_hedef_mesafe = m


func _halka_dokusu() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 0.78, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.15), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.35),
		Color(1, 1, 1, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t
