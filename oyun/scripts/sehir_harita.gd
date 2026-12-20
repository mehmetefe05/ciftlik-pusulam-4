class_name SehirHarita
extends Control
## Tablette şehir haritası: mahalleler, nehir, yollar. Mahalleye dokununca seçilir.
## Yalnızca açılınca ve seçim değişince çizilir (her karede değil).

signal secildi(m: String)

var secili := "bizim"
var _font: Font


func _ready() -> void:
	_font = Arayuz.font(800)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func _p(v: Vector2) -> Vector2:
	return Vector2(v.x * size.x, v.y * size.y)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color("e9dfc6"))
	# park ve tarlalar
	draw_circle(_p(Vector2(.08, .12)), size.y * .12, Color("cfdcae"))
	draw_circle(_p(Vector2(.93, .15)), size.y * .14, Color("cfdcae"))
	# nehir
	var nehir := PackedVector2Array([_p(Vector2(0, .86)), _p(Vector2(.18, .78)), _p(Vector2(.34, .88)), _p(Vector2(.52, .97)), _p(Vector2(.72, 1.0))])
	draw_polyline(nehir, Color("7fb6d8"), size.y * .09, true)
	# yollar: her mahalle bizim mahalleye bağlı
	var o := _p(Holding.MAHALLE["bizim"]["harita"])
	for m: String in Holding.MAHALLE:
		if m != "bizim":
			draw_line(o, _p(Holding.MAHALLE[m]["harita"]), Color("c9b994"), size.y * .035, true)
	for m: String in Holding.MAHALLE:
		var c := _p(Holding.MAHALLE[m]["harita"])
		var yr := size.y * (.105 if m != "merkez" else .125)
		var sid: String = Holding.MAHALLE[m]["sube"]
		var biz := m == "bizim" or Durum.subeler.has(sid)
		var mega := Holding.mega_var(m)
		var renk := Color("b9ae98")
		if biz and mega:
			renk = Color("d9932b")
		elif biz:
			renk = Color("2c8a55")
		elif mega:
			renk = Color("1f5fa8")
		if m == secili:
			draw_circle(c, yr + 7, Color("fff3c4"))
		draw_circle(c, yr, renk)
		# pay halkası
		var p := Holding.pay(m)
		if p > 0:
			draw_arc(c, yr - 5, -PI / 2, -PI / 2 + TAU * p / 100.0, 40, Color("fff6e3"), 6, true)
		var ad: String = Holding.MAHALLE[m]["ad"]
		var fs := 22
		var w := _font.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(_font, c + Vector2(-w / 2, yr + 26), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color("2b1d15"))
		draw_string(_font, c + Vector2(-w / 2, yr + 26), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("fff6e3"))
		var ust := ("%%%d" % p) if p > 0 else (Dil.t("Mega") if mega else Dil.t("boş"))
		var fu := 24
		while fu > 14 and _font.get_string_size(ust, HORIZONTAL_ALIGNMENT_LEFT, -1, fu).x > yr * 1.7:
			fu -= 2
		var w2 := _font.get_string_size(ust, HORIZONTAL_ALIGNMENT_LEFT, -1, fu).x
		draw_string(_font, c + Vector2(-w2 / 2, fu * .38), ust, HORIZONTAL_ALIGNMENT_LEFT, -1, fu, Color.WHITE)
	# lejant
	var y := size.y - 14
	var lx := 14.0
	for x: Array in [[Color("2c8a55"), Dil.t("Senin")], [Color("d9932b"), Dil.t("Çekişmeli")], [Color("1f5fa8"), Dil.t("MegaMart")], [Color("b9ae98"), Dil.t("Boş")]]:
		draw_circle(Vector2(lx + 9, y - 7), 9, x[0])
		draw_string(_font, Vector2(lx + 24, y), x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("2b1d15"))
		lx += 30 + _font.get_string_size(x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18


func _gui_input(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		p = e.position
	elif e is InputEventScreenTouch and e.pressed:
		p = e.position
	if p == Vector2.INF:
		return
	var en := ""
	var ed := 1e9
	for m: String in Holding.MAHALLE:
		var dd := p.distance_to(_p(Holding.MAHALLE[m]["harita"]))
		if dd < ed:
			ed = dd
			en = m
	if en != "" and ed < size.y * .2:
		sec(en)
		accept_event()


func sec(m: String) -> void:
	secili = m
	queue_redraw()
	secildi.emit(m)
