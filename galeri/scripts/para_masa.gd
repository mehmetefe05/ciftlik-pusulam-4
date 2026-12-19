class_name ParaMasa
extends Node3D
## Ofis masasındaki 3B para: desteler (10 x 100) ve tek banknotlar.
## Ödemede kasadan alınan para masaya konur, satıcıya itilir.
## Satışta müşterinin parası masaya dağılır; oyuncu her birini parmakla makineye doğru sürükler,
## yaklaşınca makine parayı kendisi alır: para üstü açık besleme haznesine yerleşir, makine "trrrr"
## diye tek tek sayar, banknotlar öndeki tepsiye dökülür, sonra sayılan deste yandaki yığına dizilir.
## Sahte banknotta makine öter ve onu ayrı yere atar.

signal sayac_degisti(toplam: int, bitti: bool)

const NOT_BOY := Vector3(0.152, 0.0016, 0.07)
const DESTE_KALIN := 0.017
const PAKET_KALIN := 0.05       # 10 deste bantlı paket (10.000)


## Bir para öğesindeki banknot sayısı: tek 1, deste 10, paket 100.
static func adet(tur: String) -> int:
	return 100 if tur == "paket" else (10 if tur == "deste" else 1)


static func kalinlik(tur: String) -> float:
	return PAKET_KALIN if tur == "paket" else (DESTE_KALIN if tur == "deste" else NOT_BOY.y)


## Masanın üstündeki kâğıt destesi (sözleşmeler): üstüne konan para kâğıdın üstünde durur, altına girmez.
func zemin(p: Vector3) -> float:
	var d := p - masa
	if d.x > -0.2 and d.x < 0.1 and d.z > -0.17 and d.z < 0.21:
		return masa.y + 0.012
	return masa.y

var kamera: Camera3D
var masa := Vector3.ZERO        # masa üstünün ortası (dünya), y = tabla yüzeyi
var makine := Vector3.ZERO      # besleme haznesinin ortası (dünya)
var govde := Vector3.ZERO       # makine gövdesinin taban ortası (dünya)
var tepsi := Vector3.ZERO       # öndeki çıkış tepsisinin tabanı (dünya)
const HAZNE_EGIM := 0.45        # besleme haznesinin eğimi (arka yüksek)
const ALMA_MESAFE := 0.21       # para bu kadar yaklaşınca makine kendisi alır
var cikis := Vector3.ZERO       # sayılan paraların biriktiği tepsi
var kasa_yeri := Vector3.ZERO   # kasanın üstü (ödemede para buradan gelir)
var ogeler: Array = []          # {"n": Node3D, "deger": 100, "tur": "paket"/"deste"/"tek", "sahte": bool, "durum": "masa"/"makine"/"sayildi"/"red"}
var toplam := 0                 # makinenin saydığı
var masadaki := 0               # ödemede masaya konan
var _surukle := -1
var _lcd: Label3D
var _cikis_h := 0.0
var _red_yigin := 0
var _sayiyor := 0
var _kuyruk: Array = []         # haznedeki sırası gelen paralar
var _mesgul := false
var _hazne_h := 0.0
var _tepsi_notlar: Array = []
var _not_mesh: BoxMesh
var _ust_mesh: QuadMesh
var _bant_mesh: BoxMesh
var _ust_mat: StandardMaterial3D
var _yan_mat: StandardMaterial3D
var _bant_mat: StandardMaterial3D
var mod := ""                   # "", "odeme", "sayma"


func kur(masa_p: Vector3, kasa_p: Vector3) -> void:
	masa = masa_p
	# makine gövdesi: galeri.py masa() içinde masanın solunda (x -0.5, z +0.08), 16 cm yüksek
	govde = masa + Vector3(-0.5, 0.0, 0.08)
	makine = govde + Vector3(0, 0.2, -0.05)
	tepsi = govde + Vector3(0, 0.03, 0.168)
	# sayılan desteler makinenin sağ önünde düzgün bir yığında birikir
	cikis = masa + Vector3(-0.28, 0.0, 0.24)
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
	_makine_ustu()


## Makinenin üstü açık besleme haznesi (eğik taban, iki yan kılavuz, arka dayanak) ve öndeki
## çıkış tepsisinin kenarları. Gövdenin kendisi galeri modelinde.
func _makine_ustu() -> void:
	var acik := StandardMaterial3D.new()
	acik.albedo_color = Color(0.86, 0.86, 0.84)
	acik.roughness = 0.45
	var koyu := StandardMaterial3D.new()
	koyu.albedo_color = Color(0.1, 0.1, 0.11)
	koyu.roughness = 0.5
	var parca := func(merkez: Vector3, boyut: Vector3, mat: Material, rx := 0.0) -> void:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = boyut
		m.mesh = b
		m.material_override = mat
		m.position = govde + merkez
		m.rotation.x = rx
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	# hazne tabanı ve kılavuzlar (arka taraf yüksek, para öne doğru besleme ağzına kayar)
	parca.call(Vector3(0, 0.188, -0.05), Vector3(0.19, 0.008, 0.15), acik, HAZNE_EGIM)
	for x in [-0.1, 0.1]:
		parca.call(Vector3(x, 0.205, -0.05), Vector3(0.008, 0.05, 0.15), koyu, HAZNE_EGIM)
	parca.call(Vector3(0, 0.235, -0.128), Vector3(0.21, 0.1, 0.008), acik, 0.18)
	# besleme ağzı (koyu yarık) ve silindir izi
	parca.call(Vector3(0, 0.162, 0.03), Vector3(0.17, 0.012, 0.03), koyu)
	# çıkış tepsisi kenarları (taban galeri modelinde)
	for x in [-0.098, 0.098]:
		parca.call(Vector3(x, 0.03, 0.168), Vector3(0.008, 0.045, 0.07), koyu)
	parca.call(Vector3(0, 0.035, 0.203), Vector3(0.2, 0.035, 0.008), koyu)


func _para_yap(tur: String, sahte := false) -> Node3D:
	var n := Node3D.new()
	var kat := kalinlik(tur)
	var g := MeshInstance3D.new()
	var bm := _not_mesh
	if tur != "tek":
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
	elif tur == "paket":
		# büyük paket: iki bant çapraz, kenarda deste çizgileri görünsün diye iki sıra
		for x in [-0.04, 0.04]:
			var b := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(0.022, kat + 0.002, NOT_BOY.z + 0.002)
			b.mesh = bb
			b.material_override = _bant_mat
			b.position = Vector3(x, kat * 0.5, 0)
			n.add_child(b)
		var b2 := MeshInstance3D.new()
		var bb2 := BoxMesh.new()
		bb2.size = Vector3(NOT_BOY.x + 0.002, kat + 0.002, 0.016)
		b2.mesh = bb2
		b2.material_override = _bant_mat
		b2.position = Vector3(0, kat * 0.5, 0)
		n.add_child(b2)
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
	_kuyruk.clear()
	_mesgul = false
	_hazne_h = 0.0
	for t in _tepsi_notlar:
		if is_instance_valid(t):
			(t as Node3D).queue_free()
	_tepsi_notlar.clear()
	_surukle = -1
	_lcd.text = "0"
	_lcd.modulate = Color(0.45, 1.0, 0.6)
	mod = ""


# ------------------------------------------------------------------ ödeme (kasadan masaya)
func odeme_kur() -> void:
	temizle()
	mod = "odeme"


func ekle(deger: int) -> void:
	var tur := "paket" if deger == 10000 else ("deste" if deger == 1000 else "tek")
	var n := _para_yap(tur)
	var k := ogeler.size()
	# satıcının önüne (müşteri tarafı, kâğıtların sağında) yan yana iki sıra; aynı yere düşen üst üste biner
	var hedef := masa + Vector3(0.14 + float(k % 2) * 0.17, 0.0, -0.36 + float((k / 2) % 2) * 0.1)
	hedef.y = zemin(hedef) + _yigin_yuksekligi(hedef)
	n.global_position = kasa_yeri + Vector3(0, 0.1, 0)
	n.rotation.y = randf_range(-0.12, 0.12)
	var tw := create_tween()
	tw.tween_property(n, "global_position", hedef + Vector3(0, 0.08, 0), 0.18)
	tw.tween_property(n, "global_position", hedef, 0.08)
	ogeler.append({"n": n, "deger": 100, "tur": tur, "sahte": false, "durum": "masa", "ust": hedef.y + kalinlik(tur) - masa.y,
		"yer": hedef})
	masadaki += deger
	Ses.cal("para_deste" if tur != "tek" else "para_kagit", -6.0, randf_range(0.9, 1.1))


## p noktasındaki para yığınının masadan yüksekliği (havadaki paraya göre değil, varacağı yere göre).
func _yigin_yuksekligi(p: Vector3) -> float:
	var h := 0.0
	for o: Dictionary in ogeler:
		if o["durum"] != "masa" or not o.has("yer"):
			continue
		var y: Vector3 = o["yer"]
		if Vector2(y.x - p.x, y.z - p.z).length() < 0.09:
			h = maxf(h, float(o["ust"]) - (zemin(p) - masa.y))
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
		# masanın müşteri tarafına, kâğıtlardan, makineden ve ekran ayağından uzak 5x3 yuvaya dağınık yerleşim;
		# yuva dolarsa aynı yuvaya üst üste konur
		var yuva := i % 15
		var p := masa + Vector3(-0.27 + (yuva % 5) * 0.15 + randf_range(-0.01, 0.01), 0,
			-0.43 + (yuva / 5) * 0.1 + randf_range(-0.008, 0.008))
		p.y = zemin(p) + _yigin_yuksekligi(p)
		n.global_position = p + Vector3(0, 0.3, -0.3)
		n.rotation.y = randf_range(-0.3, 0.3)
		var tw := create_tween()
		tw.tween_interval(0.04 * i)
		tw.tween_property(n, "global_position", p, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ogeler.append({"n": n, "deger": int(o["deger"]), "tur": tur, "sahte": o.get("sahte", false), "durum": "masa",
			"yer": p, "ust": p.y - masa.y + kalinlik(tur)})
		i += 1
	Ses.cal("para_kagit", -4.0)
	sayac_degisti.emit(0, false)


func bitti_mi() -> bool:
	if _sayiyor > 0 or _mesgul:
		return false
	for o: Dictionary in ogeler:
		if o["durum"] == "masa" or o["durum"] == "makine":
			return false
	return true


## i. parayı makineye verir (yaklaşınca makine kendisi alır; testte doğrudan çağrılır).
## Para haznenin üstüne yerleşir; makine boşsa hemen saymaya başlar, değilse sırasını bekler.
func makineye_at(i: int) -> void:
	if i < 0 or i >= ogeler.size():
		return
	var o: Dictionary = ogeler[i]
	if o["durum"] != "masa":
		return
	o["durum"] = "makine"
	_sayiyor += 1
	var n: Node3D = o["n"]
	var kat := kalinlik(o["tur"])
	# hazne eğik: üst üste binen paralar eğim boyunca hafif yükselir
	var yer := makine + Vector3(0, _hazne_h * cos(HAZNE_EGIM), _hazne_h * sin(HAZNE_EGIM)) + Vector3(0, -0.006, 0)
	_hazne_h += kat
	var tw := create_tween()
	tw.tween_property(n, "global_position", yer + Vector3(0, 0.06, 0.02), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation", Vector3(HAZNE_EGIM, 0, 0), 0.13)
	tw.tween_property(n, "global_position", yer, 0.08)
	tw.tween_callback(func() -> void:
		Ses.cal("para_kagit", -12.0, 1.2)
		_kuyruk.append(o)
		if not _mesgul:
			_siradaki())


func _siradaki() -> void:
	if _kuyruk.is_empty():
		_mesgul = false
		_hazne_h = 0.0
		return
	_mesgul = true
	var o: Dictionary = _kuyruk.pop_front()
	var n: Node3D = o["n"]
	var adet := ParaMasa.adet(o["tur"])
	# gerçek makineler saniyede 15-20 banknot sayar; büyük pakette hızlanır ki oyuncu beklemesin
	var sure := 0.1 + minf(adet, 10) * 0.06 + maxf(0.0, adet - 10) * 0.012
	Ses.cal("makine_tr", -3.0, randf_range(0.97, 1.05))
	var tw := create_tween()
	if o["sahte"]:
		# sahte: banknot içeri çekilir, ekran sayarken durur
		tw.tween_property(n, "global_position", govde + Vector3(0, 0.15, 0.03), sure * 0.6)
		tw.parallel().tween_property(n, "scale", Vector3(1, 1, 0.2), sure * 0.6)
		tw.parallel().tween_method(func(k: float) -> void: _say_adim(o, k, adet), 0.0, 1.0, sure)
	else:
		# deste haznede incelir, banknotlar tek tek öndeki tepsiye dökülür
		tw.tween_method(_sayim_adimi.bind(o, adet, [0]), 0.0, 1.0, sure)
	tw.tween_callback(func() -> void: _sayildi(o))
	tw.tween_interval(0.24)
	tw.tween_callback(_siradaki)


func _sayim_adimi(k: float, o: Dictionary, adet: int, dusen: Array) -> void:
	_say_adim(o, k, adet)
	var n: Node3D = o["n"]
	if o["tur"] != "tek":
		n.scale = Vector3(1, maxf(0.02, 1.0 - k), 1)
	# tepside en çok 20 banknot görünür (büyük pakette her 5 banknottan biri düşer)
	var gorunen := mini(adet, 20)
	var kac := mini(gorunen, int(k * gorunen + 0.999))
	while dusen[0] < kac:
		_tepsiye_dus(dusen[0])
		dusen[0] += 1
	if o["tur"] == "tek" and k >= 0.999:
		n.visible = false


## Makinenin içinden çıkan bir banknot öndeki tepsiye düşer.
func _tepsiye_dus(k: int) -> void:
	var t := _para_yap("tek")
	t.global_position = govde + Vector3(0, 0.06, 0.13)
	t.rotation = Vector3(-0.5, 0, 0)
	var hedef := tepsi + Vector3(randf_range(-0.003, 0.003), k * NOT_BOY.y, randf_range(-0.002, 0.002))
	var tw := create_tween()
	tw.tween_property(t, "global_position", hedef + Vector3(0, 0.004, 0.012), 0.05)
	tw.parallel().tween_property(t, "rotation", Vector3.ZERO, 0.05)
	tw.tween_property(t, "global_position", hedef, 0.03)
	_tepsi_notlar.append(t)


## Tepsideki banknotlar düzgün deste olarak yan taraftaki yığına konur.
func _tepsi_bosalt(liste: Array = []) -> void:
	if liste.is_empty():
		liste = _tepsi_notlar.duplicate()
	for t in liste:
		if is_instance_valid(t):
			var tn := t as Node3D
			var tw := create_tween()
			tw.tween_property(tn, "scale", Vector3(1, 1, 1) * 0.6, 0.12)
			tw.tween_callback(tn.queue_free)
		_tepsi_notlar.erase(t)


func _say_adim(o: Dictionary, k: float, adet: int) -> void:
	if o["sahte"]:
		_lcd.text = Hud.binlik(toplam) if k < 0.6 else "SAHTE!"
		return
	var kac := int(k * adet)
	_lcd.text = Hud.binlik(toplam + kac * int(o["deger"]))


func _sayildi(o: Dictionary) -> void:
	_sayiyor -= 1
	var n: Node3D = o["n"]
	if o["sahte"]:
		o["durum"] = "red"
		Ses.cal("makine_bip", -8.0)
		_lcd.text = "SAHTE!"
		_lcd.modulate = Color(1, 0.35, 0.3)
		# makine sahte banknotu öne geri verir; galerici onu kenara ayırır
		n.scale = Vector3.ONE
		n.rotation = Vector3.ZERO
		n.global_position = tepsi + Vector3(0, 0.02, 0.0)
		var red := masa + Vector3(-0.78, 0, 0.1)
		red.y = masa.y + _red_yigin * NOT_BOY.y * 2.0
		_red_yigin += 1
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(n, "global_position", red + Vector3(0, 0.1, 0), 0.18)
		tw.tween_property(n, "global_position", red, 0.1)
		tw.tween_callback(func() -> void:
			_lcd.modulate = Color(0.45, 1.0, 0.6)
			_lcd.text = Hud.binlik(toplam))
	else:
		o["durum"] = "sayildi"
		toplam += int(o["deger"]) * ParaMasa.adet(o["tur"])
		_lcd.text = Hud.binlik(toplam)
		# sayılan para tepsiden alınıp yandaki yığına düzgünce dizilir (desteler bantlı)
		var kat := kalinlik(o["tur"])
		n.scale = Vector3.ONE
		n.rotation = Vector3.ZERO
		n.global_position = tepsi + Vector3(0, 0.002, 0)
		n.visible = false
		var hedef := Vector3(cikis.x, masa.y + _cikis_h, cikis.z)
		_cikis_h += kat
		var bunlar := _tepsi_notlar.duplicate()
		var tw := create_tween()
		tw.tween_interval(0.18)
		tw.tween_callback(func() -> void:
			n.visible = true
			_tepsi_bosalt(bunlar))
		tw.tween_property(n, "global_position", hedef + Vector3(0, 0.05, 0), 0.14)
		tw.tween_property(n, "global_position", hedef, 0.07)
		tw.tween_callback(func() -> void: Ses.cal("para_deste" if o["tur"] != "tek" else "para_kagit", -10.0))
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
		# makineye yaklaşınca makine parayı parmaktan kendisi alır (içine sokmak gerekmez)
		if Vector2(p.x - makine.x, p.z - makine.z).length() < ALMA_MESAFE:
			var i := _surukle
			_surukle = -1
			makineye_at(i)
		get_viewport().set_input_as_handled()
	elif birak and _surukle >= 0:
		var i := _surukle
		_surukle = -1
		var n: Node3D = ogeler[i]["n"]
		var d := Vector2(n.global_position.x - makine.x, n.global_position.z - makine.z).length()
		if d < ALMA_MESAFE + 0.05:
			makineye_at(i)
		else:
			var p := n.global_position
			ogeler[i].erase("yer")
			p.y = zemin(p) + _yigin_yuksekligi(p)
			n.global_position = p
			ogeler[i]["yer"] = p
			ogeler[i]["ust"] = p.y - masa.y + kalinlik(ogeler[i]["tur"])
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
