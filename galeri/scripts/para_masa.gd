class_name ParaMasa
extends Node3D
## Ofis masasındaki 3B para: desteler (10 x 100) ve tek banknotlar.
## Ödemede kasadan alınan para masaya konur, satıcıya itilir.
## Satışta müşterinin parası masaya dağılır; oyuncu her birini parmakla sürükleyip para sayma
## makinesine koyar, makine "trrrr" diye sayar, ekranı artar, sahte banknotu öter ve geri atar.

signal sayac_degisti(toplam: int, bitti: bool)

const NOT_BOY := Vector3(0.152, 0.0016, 0.07)
const DESTE_KALIN := 0.017

var kamera: Camera3D
var masa := Vector3.ZERO        # masa üstünün ortası (dünya), y = tabla yüzeyi
var makine := Vector3.ZERO      # makinenin besleme ağzı (dünya)
var cikis := Vector3.ZERO       # sayılan paraların biriktiği tepsi
var kasa_yeri := Vector3.ZERO   # kasanın üstü (ödemede para buradan gelir)
var ogeler: Array = []          # {"n": Node3D, "deger": 100, "tur": "deste"/"tek", "sahte": bool, "durum": "masa"/"makine"/"sayildi"/"red"}
var toplam := 0                 # makinenin saydığı
var masadaki := 0               # ödemede masaya konan
var _surukle := -1
var _lcd: Label3D
var _cikis_h := 0.0
var _red_yigin := 0
var _sayiyor := 0
var _not_mesh: BoxMesh
var _ust_mesh: QuadMesh
var _bant_mesh: BoxMesh
var _ust_mat: StandardMaterial3D
var _yan_mat: StandardMaterial3D
var _bant_mat: StandardMaterial3D
var mod := ""                   # "", "odeme", "sayma"


func kur(masa_p: Vector3, kasa_p: Vector3) -> void:
	masa = masa_p
	makine = masa + Vector3(-0.5, 0.2, 0.06)
	# makine: galeri.py masa() içinde masanın solunda (x -0.5, z +0.08)
	cikis = masa + Vector3(-0.5, 0.0, 0.32)
	kasa_yeri = kasa_p
	_not_mesh = BoxMesh.new()
	_not_mesh.size = NOT_BOY
	_ust_mesh = QuadMesh.new()
	_ust_mesh.size = Vector2(NOT_BOY.x, NOT_BOY.z)
	_ust_mesh.orientation = PlaneMesh.FACE_Y
	_bant_mesh = BoxMesh.new()
	_bant_mesh.size = Vector3(0.028, DESTE_KALIN + 0.002, NOT_BOY.z + 0.002)
	_ust_mat = StandardMaterial3D.new()
	_ust_mat.albedo_texture = load("res://tex/ui/para_100.png")
	_ust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_ust_mat.roughness = 0.8
	_yan_mat = StandardMaterial3D.new()
	_yan_mat.albedo_color = Color(0.86, 0.74, 0.9)
	_yan_mat.roughness = 0.85
	_bant_mat = StandardMaterial3D.new()
	_bant_mat.albedo_color = Color(0.95, 0.93, 0.86)
	# makinenin ekranı (atlas üstündeki boş ekranın önünde)
	_lcd = Label3D.new()
	_lcd.font = Arayuz.font()
	_lcd.font_size = 40
	_lcd.pixel_size = 0.0011
	_lcd.modulate = Color(0.45, 1.0, 0.6)
	_lcd.outline_size = 0
	_lcd.position = masa + Vector3(-0.5, 0.105, 0.226)
	_lcd.text = "0"
	_lcd.no_depth_test = false
	add_child(_lcd)


func _para_yap(tur: String, sahte := false) -> Node3D:
	var n := Node3D.new()
	var kat := DESTE_KALIN if tur == "deste" else NOT_BOY.y
	var g := MeshInstance3D.new()
	var bm := _not_mesh
	if tur == "deste":
		bm = BoxMesh.new()
		bm.size = Vector3(NOT_BOY.x, kat, NOT_BOY.z)
	g.mesh = bm
	g.material_override = _yan_mat
	g.position.y = kat * 0.5
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(g)
	var u := MeshInstance3D.new()
	u.mesh = _ust_mesh
	u.material_override = _ust_mat
	u.position.y = kat + 0.0004
	u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(u)
	if tur == "deste":
		var b := MeshInstance3D.new()
		b.mesh = _bant_mesh
		b.material_override = _bant_mat
		b.position.y = kat * 0.5
		n.add_child(b)
	if sahte:
		# sahte banknot: rengi biraz soluk (dikkatli bakan anlar)
		var m := _ust_mat.duplicate() as StandardMaterial3D
		m.albedo_color = Color(0.92, 0.95, 0.9)
		u.material_override = m
	add_child(n)
	return n


func temizle() -> void:
	for o: Dictionary in ogeler:
		if is_instance_valid(o["n"]):
			(o["n"] as Node3D).queue_free()
	ogeler.clear()
	toplam = 0
	masadaki = 0
	_cikis_h = 0.0
	_red_yigin = 0
	_sayiyor = 0
	_surukle = -1
	_lcd.text = "0"
	_lcd.modulate = Color(0.45, 1.0, 0.6)
	mod = ""


# ------------------------------------------------------------------ ödeme (kasadan masaya)
func odeme_kur() -> void:
	temizle()
	mod = "odeme"


func ekle(deger: int) -> void:
	var tur := "deste" if deger == 1000 else "tek"
	var n := _para_yap(tur)
	var k := ogeler.size()
	# masanın önünde (müşteri tarafı) desteler yan yana, tekler üstüne
	var hedef := masa + Vector3(0.05 + float(k % 4) * 0.035, 0.0, -0.1 + float(k % 3) * 0.02)
	hedef.y = masa.y + _yigin_yuksekligi(hedef)
	n.global_position = kasa_yeri + Vector3(0, 0.1, 0)
	n.rotation.y = randf_range(-0.25, 0.25)
	var tw := create_tween()
	tw.tween_property(n, "global_position", hedef + Vector3(0, 0.08, 0), 0.18)
	tw.tween_property(n, "global_position", hedef, 0.08)
	ogeler.append({"n": n, "deger": 100, "tur": tur, "sahte": false, "durum": "masa"})
	masadaki += deger
	Ses.cal("para_deste" if tur == "deste" else "para_kagit", -6.0, randf_range(0.9, 1.1))


func _yigin_yuksekligi(p: Vector3) -> float:
	var h := 0.0
	for o: Dictionary in ogeler:
		var n: Node3D = o["n"]
		if o["durum"] == "masa" and Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length() < 0.09:
			h = maxf(h, n.global_position.y - masa.y + (DESTE_KALIN if o["tur"] == "deste" else NOT_BOY.y))
	return h


func geri_al() -> void:
	for o: Dictionary in ogeler:
		var n: Node3D = o["n"]
		var tw := create_tween()
		tw.tween_property(n, "global_position", kasa_yeri + Vector3(0, 0.1, 0), 0.2)
		tw.tween_callback(n.queue_free)
	ogeler.clear()
	masadaki = 0


## Para karşı tarafa itilir (ödeme verildi).
func it(hedef_z := -0.55) -> void:
	for o: Dictionary in ogeler:
		var n: Node3D = o["n"]
		var tw := create_tween()
		tw.tween_property(n, "global_position", n.global_position + Vector3(0, 0, hedef_z), 0.35).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(n.queue_free)
	ogeler.clear()


# ------------------------------------------------------------------ sayma (müşterinin parası)
func sayma_kur(liste: Array) -> void:
	temizle()
	mod = "sayma"
	var i := 0
	for o: Dictionary in liste:
		var tur: String = o["tur"]
		var n := _para_yap(tur, o.get("sahte", false))
		# masanın müşteri tarafına dağınık yerleşim
		var sut := i % 5
		var sat := i / 5
		var p := masa + Vector3(-0.22 + sut * 0.12 + randf_range(-0.015, 0.015), 0, -0.24 + sat * 0.09 + randf_range(-0.01, 0.01))
		n.global_position = p + Vector3(0, 0.3, -0.3)
		n.rotation.y = randf_range(-0.35, 0.35)
		var tw := create_tween()
		tw.tween_interval(0.04 * i)
		tw.tween_property(n, "global_position", p, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ogeler.append({"n": n, "deger": int(o["deger"]), "tur": tur, "sahte": o.get("sahte", false), "durum": "masa"})
		i += 1
	Ses.cal("para_kagit", -4.0)
	sayac_degisti.emit(0, false)


func bitti_mi() -> bool:
	if _sayiyor > 0:
		return false
	for o: Dictionary in ogeler:
		if o["durum"] == "masa" or o["durum"] == "makine":
			return false
	return true


## i. parayı makineye koyar (sürükleyip bırakınca ya da testte çağrılır).
func makineye_at(i: int) -> void:
	if i < 0 or i >= ogeler.size():
		return
	var o: Dictionary = ogeler[i]
	if o["durum"] != "masa":
		return
	o["durum"] = "makine"
	_sayiyor += 1
	var n: Node3D = o["n"]
	var tw := create_tween()
	tw.tween_property(n, "global_position", makine + Vector3(0, 0.03, 0), 0.15)
	tw.tween_property(n, "rotation", Vector3(0.35, 0, 0), 0.08)
	# makine banknotları yutar: sayma süresince aşağı kayar
	var adet := 10 if o["tur"] == "deste" else 1
	var sure := 0.12 + adet * 0.055
	tw.tween_callback(func() -> void:
		Ses.cal("makine_tr", -3.0, randf_range(0.95, 1.08)))
	tw.parallel().tween_property(n, "global_position", makine + Vector3(0, -0.04, -0.02), sure)
	tw.parallel().tween_method(func(k: float) -> void: _say_adim(o, k, adet), 0.0, 1.0, sure)
	tw.tween_callback(func() -> void: _sayildi(o))


func _say_adim(o: Dictionary, k: float, adet: int) -> void:
	if o["sahte"]:
		_lcd.text = Hud.binlik(toplam) if k < 0.6 else "SAHTE!"
		return
	var kac := int(k * adet)
	_lcd.text = Hud.binlik(toplam + kac * int(o["deger"]))


func _sayildi(o: Dictionary) -> void:
	_sayiyor -= 1
	var n: Node3D = o["n"]
	n.rotation = Vector3.ZERO
	if o["sahte"]:
		o["durum"] = "red"
		Ses.cal("makine_bip", -4.0)
		_lcd.text = "SAHTE!"
		_lcd.modulate = Color(1, 0.35, 0.3)
		# geri atılır: makinenin yanındaki red yerine
		var red := masa + Vector3(-0.78, 0, 0.1 + _red_yigin * 0.0)
		red.y = masa.y + _red_yigin * NOT_BOY.y * 2.0
		_red_yigin += 1
		var tw := create_tween()
		tw.tween_property(n, "global_position", red + Vector3(0, 0.12, 0), 0.15)
		tw.tween_property(n, "global_position", red, 0.12)
		tw.tween_callback(func() -> void:
			_lcd.modulate = Color(0.45, 1.0, 0.6)
			_lcd.text = Hud.binlik(toplam))
	else:
		o["durum"] = "sayildi"
		toplam += int(o["deger"]) * (10 if o["tur"] == "deste" else 1)
		_lcd.text = Hud.binlik(toplam)
		# sayılan para çıkış tepsisinde birikir (desteler bantlı halde)
		var kat := DESTE_KALIN if o["tur"] == "deste" else NOT_BOY.y
		n.global_position = Vector3(cikis.x, masa.y + _cikis_h, cikis.z)
		_cikis_h += kat
		n.rotation.y = randf_range(-0.05, 0.05)
	sayac_degisti.emit(toplam, bitti_mi())


func hepsini_besle() -> void:
	for i in ogeler.size():
		makineye_at(i)


# ------------------------------------------------------------------ parmakla sürükleme
func _unhandled_input(e: InputEvent) -> void:
	if mod != "sayma" or kamera == null or not kamera.current:
		return
	# taklit olaylar (dokunmadan fare ya da fareden dokunma) ikinci kez işlenmesin
	if e.device == -1:
		return
	var bas := false
	var birak := false
	var konum := Vector2.ZERO
	var hareket := false
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.index != 0:
			return
		bas = t.pressed
		birak = not t.pressed
		konum = t.position
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index != 0:
			return
		hareket = true
		konum = d.position
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		bas = m.pressed
		birak = not m.pressed
		konum = m.position
	elif e is InputEventMouseMotion and _surukle >= 0:
		hareket = true
		konum = (e as InputEventMouseMotion).position
	else:
		return
	if bas:
		_surukle = _sec(konum)
		if _surukle >= 0:
			Ses.cal("para_kagit", -10.0, 1.3)
			get_viewport().set_input_as_handled()
	elif hareket and _surukle >= 0:
		var p := _masa_noktasi(konum)
		var n: Node3D = ogeler[_surukle]["n"]
		n.global_position = p + Vector3(0, 0.05, 0)
		get_viewport().set_input_as_handled()
	elif birak and _surukle >= 0:
		var i := _surukle
		_surukle = -1
		var n: Node3D = ogeler[i]["n"]
		var d := Vector2(n.global_position.x - makine.x, n.global_position.z - makine.z).length()
		if d < 0.17:
			makineye_at(i)
		else:
			var p := n.global_position
			p.y = masa.y
			n.global_position = p
			Ses.cal("para_kagit", -10.0)
		get_viewport().set_input_as_handled()


func _sec(ekran: Vector2) -> int:
	var en := -1
	var en_d := 90.0
	for i in ogeler.size():
		if ogeler[i]["durum"] != "masa":
			continue
		var n: Node3D = ogeler[i]["n"]
		var d := kamera.unproject_position(n.global_position).distance_to(ekran)
		if d < en_d:
			en_d = d
			en = i
	return en


func _masa_noktasi(ekran: Vector2) -> Vector3:
	var o := kamera.project_ray_origin(ekran)
	var y := kamera.project_ray_normal(ekran)
	if absf(y.y) < 0.001:
		return masa
	var t := (masa.y + 0.02 - o.y) / y.y
	var p := o + y * t
	p.x = clampf(p.x, masa.x - 0.85, masa.x + 0.85)
	p.z = clampf(p.z, masa.z - 0.45, masa.z + 0.45)
	return p
