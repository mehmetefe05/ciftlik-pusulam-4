class_name Kontroller
extends Control
## Dokunmatik sürüş kontrolleri. İki tip var (ayarlardan seçilir):
##   "oklar": solda ◀ ▶ düğmeleri, sağda gaz ve fren pedalları
##   "direksiyon": solda döndürülen direksiyon, sağda pedallar
## Çoklu dokunma desteklenir. Boş yerde kaydırmak kamerayı döndürür.
## Frenin üstünde el freni düğmesi vardır (basılı tutunca arka tekerler kayar).
## Klavye: ok tuşları / WASD, boşluk el freni.

signal kamera_kaydir(fark: Vector2)

var arac: AracSurus
var direksiyon := 0.0
var gaz := 0.0
var fren := 0.0
var _dokunus := {}          # indeks -> "sol" | "sag" | "gaz" | "fren" | "teker" | "kamera"
var _teker_bas_aci := 0.0
var _teker_aci := 0.0       # görsel direksiyon açısı
var _teker_merkez := Vector2.ZERO
var _sol_basili := false
var _sag_basili := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Ayar.degisti.connect(queue_redraw)
	resized.connect(queue_redraw)


func _bolgeler() -> Dictionary:
	var s := size
	var b := {}
	if Ayar.kontrol == "direksiyon":
		_teker_merkez = Vector2(270, s.y - 270)
		b["teker"] = Rect2(_teker_merkez - Vector2(230, 230), Vector2(460, 460))
	else:
		b["sol"] = Rect2(60, s.y - 300, 230, 240)
		b["sag"] = Rect2(310, s.y - 300, 230, 240)
	b["gaz"] = Rect2(s.x - 250, s.y - 380, 190, 330)
	b["fren"] = Rect2(s.x - 470, s.y - 270, 190, 220)
	b["el"] = Rect2(s.x - 470, s.y - 410, 190, 118)
	return b


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			var hangi := "kamera"
			var b := _bolgeler()
			for ad: String in b:
				if (b[ad] as Rect2).grow(30).has_point(t.position):
					hangi = ad
			# arayüz düğmelerinin bulunduğu üst şeridi kamera için kullanma
			if hangi == "kamera" and t.position.y < 150:
				return
			_dokunus[t.index] = hangi
			if hangi == "teker":
				_teker_bas_aci = (t.position - _teker_merkez).angle() - _teker_aci
		else:
			_dokunus.erase(t.index)
		_guncelle()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		var hangi: String = _dokunus.get(d.index, "")
		if hangi == "kamera":
			kamera_kaydir.emit(d.relative)
		elif hangi == "teker":
			var aci := (d.position - _teker_merkez).angle() - _teker_bas_aci
			aci = wrapf(aci, -PI, PI)
			_teker_aci = clampf(aci, -PI * 0.8, PI * 0.8)
			queue_redraw()
		elif hangi in ["sol", "sag", "gaz", "fren", "el"]:
			# parmak kayarsa başka düğmeye geçebilsin
			var b := _bolgeler()
			for ad: String in b:
				if ad != "teker" and (b[ad] as Rect2).grow(30).has_point(d.position):
					_dokunus[d.index] = ad
			_guncelle()


func _guncelle() -> void:
	var degerler := _dokunus.values()
	_sol_basili = degerler.has("sol")
	_sag_basili = degerler.has("sag")
	if not degerler.has("teker"):
		pass
	queue_redraw()


func _process(dt: float) -> void:
	if arac == null:
		return
	var degerler := _dokunus.values()
	var k_sol := Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A)
	var k_sag := Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D)
	var k_gaz := Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W)
	var k_fren := Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	var hedef := 0.0
	if Ayar.kontrol == "direksiyon" and degerler.has("teker"):
		hedef = clampf(_teker_aci / (PI * 0.7), -1.0, 1.0)
	else:
		if not degerler.has("teker"):
			_teker_aci = move_toward(_teker_aci, 0.0, dt * 6.0)
			if absf(_teker_aci) > 0.001:
				queue_redraw()
		if _sol_basili or k_sol:
			hedef -= 1.0
		if _sag_basili or k_sag:
			hedef += 1.0
	# yumuşatmanın asıl kısmı araçta (hıza göre); burada yalnız dokunuşu hemen iletir
	direksiyon = move_toward(direksiyon, hedef, dt * (9.0 if Ayar.kontrol == "oklar" else 14.0))
	gaz = 1.0 if (degerler.has("gaz") or k_gaz) else 0.0
	fren = 1.0 if (degerler.has("fren") or k_fren) else 0.0
	arac.direksiyon_girdi = direksiyon
	arac.gaz = gaz
	arac.fren = fren
	arac.el_freni = degerler.has("el") or Input.is_key_pressed(KEY_SPACE)


func birak_hepsini() -> void:
	_dokunus.clear()
	_sol_basili = false
	_sag_basili = false
	_teker_aci = 0.0
	queue_redraw()


func _draw() -> void:
	var b := _bolgeler()
	var degerler := _dokunus.values()
	var acik := Color(1, 1, 1, 0.85)
	var zemin := Color(0.08, 0.1, 0.14, 0.42)
	var basili := Color(0.95, 0.71, 0.2, 0.75)
	if Ayar.kontrol == "direksiyon":
		var c := _teker_merkez
		draw_circle(c, 205, zemin)
		draw_arc(c, 185, 0, TAU, 64, acik, 26, true)
		var a := _teker_aci
		for kol in [PI / 2, PI / 2 + PI * 2 / 3, PI / 2 - PI * 2 / 3]:
			var d := Vector2.from_angle(kol + a + PI)
			draw_line(c, c + d * 172, acik, 20, true)
		draw_circle(c, 46, Color(0.2, 0.24, 0.3, 0.95))
		draw_circle(c + Vector2.from_angle(a - PI / 2) * 185, 16, Color(0.95, 0.71, 0.2))
	else:
		for ad in ["sol", "sag"]:
			var r: Rect2 = b[ad]
			var bas := (_sol_basili if ad == "sol" else _sag_basili)
			draw_style_box(Arayuz.kutu(basili if bas else zemin, 40), r)
			var c := r.get_center()
			var s := 1.0 if ad == "sag" else -1.0
			var ok := PackedVector2Array([c + Vector2(55 * s, 0), c + Vector2(-35 * s, -70), c + Vector2(-35 * s, 70)])
			draw_colored_polygon(ok, acik)
	# el freni
	var re: Rect2 = b["el"]
	draw_style_box(Arayuz.kutu(basili if degerler.has("el") else zemin, 26), re)
	var fe := Arayuz.font()
	var me := "EL FRENİ"
	var we := fe.get_string_size(me, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string_outline(fe, Vector2(re.get_center().x - we / 2, re.get_center().y + 10), me, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6,
		Color(0, 0, 0, 0.6))
	draw_string(fe, Vector2(re.get_center().x - we / 2, re.get_center().y + 10), me, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, acik)
	# pedallar
	for ad in ["fren", "gaz"]:
		var r: Rect2 = b[ad]
		var bas := degerler.has(ad)
		draw_style_box(Arayuz.kutu(basili if bas else zemin, 26), r)
		var ic := r.grow(-26)
		var adim := 34.0
		var y := ic.position.y + 14
		var cizgiler := PackedVector2Array()
		while y < ic.end.y - 10:
			cizgiler.append(Vector2(ic.position.x + 10, y))
			cizgiler.append(Vector2(ic.end.x - 10, y))
			y += adim
		draw_multiline(cizgiler, Color(1, 1, 1, 0.35), 8)
		var f := Arayuz.font()
		var metin := "GAZ" if ad == "gaz" else "FREN"
		var w := f.get_string_size(metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string_outline(f, Vector2(r.get_center().x - w / 2, r.end.y - 18), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 6, Color(0, 0, 0, 0.6))
		draw_string(f, Vector2(r.get_center().x - w / 2, r.end.y - 18), metin, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, acik)
