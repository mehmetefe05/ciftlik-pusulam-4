class_name Arayuz
extends CanvasLayer
## Bütün 2D arayüz: üst bilgi, sahne düğmeleri, balonlar, para üstü ve POS panelleri, gün sonu, menü.

const KREM := Color("fff6e3")
const KOYU := Color("2b1d15")
const KIRMIZI := Color("b3261e")
const YESIL := Color("2c8a55")
const SARI := Color("ffc93c")
const GRI := Color("8d7f72")
static var _f := {}

var main: Node
var kok: Control
var ust: HBoxContainer
var l_gun: Label
var l_saat: Label
var l_para: Label
var l_hedef: Label
var b_hedef: ProgressBar
var ipucu_p: PanelContainer
var ipucu_l: Label
var gez := {}
var rozet := {}
var ana: Button
var nakit: PanelContainer
var n_l := {}
var ver_b: Button
var defterp: PanelContainer
var defter_l: Label
var gorev_p: PanelContainer
var gorev_l: Label
var kurye_p: PanelContainer
var kurye_l: Label
var kasiyer_b: Button
var _bildir_v: VBoxContainer
var son: Control
var menu: Control
var ayar_p: Control
var balon := {}
var el: TextureRect
var el_a := Vector3.INF
var el_b := Vector3.INF
var _el_t := 0.0
var _paneller: Array[Control] = []
var tus := {}                  # PC: sol düğmelerin köşesindeki sayı tuşu etiketi
var _tus_sira: Array = []      # PC: görünen sol düğmeler, 1. tuştan başlayarak
var _reyon_sira: Array = []    # PC: reyon seçicideki düğmeler


## PC: klavye kısayolları (oyun duraklatılmışken de çalışır)
class _Tuslar extends Node:
	var a: Arayuz

	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and not e.echo and a.tus_bas(e):
			get_viewport().set_input_as_handled()


static func font(w: int) -> Font:
	if not _f.has(w):
		var v := FontVariation.new()
		v.base_font = load("res://font/Montserrat.ttf")
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
		_f[w] = v
	return _f[w]


static func stil(c: Color, r: int = 22, kenar: Color = Color.TRANSPARENT, k: int = 0, pay: int = 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.corner_detail = 10
	if k > 0:
		s.border_color = kenar
		s.set_border_width_all(k)
	s.content_margin_left = pay
	s.content_margin_right = pay
	s.content_margin_top = pay * .55
	s.content_margin_bottom = pay * .55
	s.shadow_color = Color(0, 0, 0, .28)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	return s


static func yazi(t: String, b: int, c: Color = KOYU, w: int = 700) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font(w))
	l.add_theme_font_size_override("font_size", b)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func dugme(t: String, b: int, c: Color, f: Callable, ik: String = "") -> Button:
	var d := Button.new()
	d.text = t
	d.focus_mode = Control.FOCUS_NONE
	if PC.aktif():
		d.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	d.add_theme_font_override("font", font(800))
	d.add_theme_font_size_override("font_size", b)
	for k: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		d.add_theme_color_override(k, Color.WHITE)
	var s := stil(c, 24, c.lightened(.25), 3, 26)
	var p := stil(c.darkened(.18), 24, c, 3, 26)
	p.shadow_size = 2
	d.add_theme_stylebox_override("normal", s)
	d.add_theme_stylebox_override("hover", s)
	d.add_theme_stylebox_override("pressed", p)
	var ds := stil(Color("9b8f84"), 24, Color("b3a89d"), 3, 26)
	d.add_theme_stylebox_override("disabled", ds)
	if ik != "":
		d.icon = load(Dil.doku("ik_" + ik))
		d.expand_icon = false
		d.add_theme_constant_override("icon_max_width", int(b * 1.35))
		d.add_theme_constant_override("h_separation", 14)
	d.pressed.connect(func() -> void:
		Ses.cal("tus")
		f.call())
	return d


func kur(mn: Node) -> void:
	main = mn
	kok = Control.new()
	kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kok)
	_ust()
	_gezinme()
	_nakit()
	_defter()
	_elle()
	el = TextureRect.new()
	el.texture = load(Dil.doku("ik_el"))
	el.size = Vector2(118, 118)
	el.mouse_filter = Control.MOUSE_FILTER_IGNORE
	el.visible = false
	kok.add_child(el)
	get_viewport().size_changed.connect(_kenar)
	_kenar()
	if PC.aktif():
		var t := _Tuslar.new()
		t.a = self
		t.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(t)


## Çentik ve yuvarlak köşelerden uzak dur
func _kenar() -> void:
	var sol := 26.0
	var sag := 26.0
	if OS.has_feature("mobile"):
		var g := DisplayServer.get_display_safe_area()
		var e := DisplayServer.window_get_size()
		var o := get_viewport().get_visible_rect().size.x / maxf(1, e.x)
		sol = maxf(sol, g.position.x * o + 8)
		sag = maxf(sag, (e.x - g.end.x) * o + 8)
	kok.offset_left = sol
	kok.offset_right = -sag
	kok.offset_top = 18
	kok.offset_bottom = -22


func _hap(ik: String, c: Color) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stil(KREM, 30, Color("e6d3ac"), 3, 18))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	if ik != "":
		var t := TextureRect.new()
		t.texture = load(Dil.doku("ik_" + ik))
		t.modulate = c
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(38, 38)
		h.add_child(t)
	var l := yazi("", 33, KOYU, 800)
	h.add_child(l)
	return [p, l, h]


func _ust() -> void:
	ust = HBoxContainer.new()
	ust.add_theme_constant_override("separation", 14)
	ust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(ust)
	var a := _hap("saat", KIRMIZI)
	l_gun = a[1]
	ust.add_child(a[0])
	l_saat = l_gun
	a = _hap("para", Color("c98a12"))
	l_para = a[1]
	ust.add_child(a[0])
	a = _hap("yildiz", Color("f0a91b"))
	l_hedef = a[1]
	b_hedef = ProgressBar.new()
	b_hedef.custom_minimum_size = Vector2(110, 22)
	b_hedef.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_hedef.show_percentage = false
	b_hedef.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_hedef.add_theme_stylebox_override("background", _cubuk(Color("e2d5bd")))
	b_hedef.add_theme_stylebox_override("fill", _cubuk(YESIL))
	(a[2] as Control).add_child(b_hedef)
	ust.add_child(a[0])
	var m := dugme("", 30, Color("6b4a34"), func() -> void: ayar_ac(), "menu")
	m.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	m.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	kok.add_child(m)
	_paneller.append(m)
	ipucu_p = PanelContainer.new()
	ipucu_p.add_theme_stylebox_override("panel", stil(Color(.14, .09, .06, .84), 26, Color.TRANSPARENT, 0, 22))
	ipucu_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ipucu_l = yazi("", 25, Color("fff3d6"), 700)
	ipucu_p.add_child(ipucu_l)
	kok.add_child(ipucu_p)
	ipucu_p.visible = false


var atla_b: Button


## Hikâye sonrası sabah: "Kepengi kaldır"ın altında
func atla_goster(g: bool) -> void:
	atla_b.visible = g
	if g:
		atla_b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
		atla_b.offset_top += 140
		atla_b.offset_bottom += 140


## Sabah sağ kenarda, kasada sağ altta
func ana_yer(t: String, altta: bool) -> void:
	ana.text = t
	ana.custom_minimum_size = Vector2(330, 108) if altta else Vector2(225, 170)
	ana.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT if altta else Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
	ana.visible = true


func _cubuk(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(11)
	return s


var _gez_g: GridContainer


func _gezinme() -> void:
	# sol düğmeler: ekrana sığmazsa küçülür, gerekirse iki sütuna geçer
	var v := GridContainer.new()
	v.columns = 1
	v.add_theme_constant_override("h_separation", 10)
	v.add_theme_constant_override("v_separation", 10)
	v.set_anchors_preset(Control.PRESET_TOP_LEFT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(v)
	_gez_g = v
	kok.resized.connect(_gez_boyut)
	for x: Array in [["kasa", Dil.t("Kasa"), "kasa"], ["raf", Dil.t("Raflar"), "raf"], ["dolap", Dil.t("Dolap"), "dolap"], ["raf2", Dil.t("Raflar 2"), "raf"], ["dolap2", Dil.t("Dolap 2"), "dolap"], ["manav", Dil.t("Manav"), "urun"], ["dondurucu", Dil.t("Dondurucu"), "dolap"], ["reyonlar", Dil.t("Reyonlar"), "raf"], ["tablet", Dil.t("Tablet"), "tablet"]]:
		var b := dugme(x[1], 23, Color("6b4a34"), func() -> void: _gez_bas(x[0]), x[2])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 38)
		b.custom_minimum_size = Vector2(136, 92)
		v.add_child(b)
		gez[x[0]] = b
		_paneller.append(b)
		var r := PanelContainer.new()
		r.add_theme_stylebox_override("panel", stil(Color("e0311f"), 24, Color.WHITE, 3, 12))
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(yazi("1", 25, Color.WHITE, 900))
		r.position = Vector2(106, -12)
		r.visible = false
		b.add_child(r)
		rozet[x[0]] = r
		var tk := _tus_kutu()
		tk.visible = PC.aktif()
		b.add_child(tk)
		tus[x[0]] = tk
	kasiyer_b = dugme("", 27, Color("6b4a34"), func() -> void:
		Durum.kasiyer_acik = not Durum.kasiyer_acik
		gezinme_yenile(), "kisi")
	kasiyer_b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	kasiyer_b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	kasiyer_b.offset_left = 190
	kasiyer_b.visible = false
	kok.add_child(kasiyer_b)
	_paneller.append(kasiyer_b)
	gorev_p = PanelContainer.new()
	gorev_p.add_theme_stylebox_override("panel", stil(Color(1, .96, .86, .94), 22, Color("e0b65a"), 3, 16))
	gorev_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gorev_p.position = Vector2(0, 82)
	gorev_l = yazi("", 23, KOYU, 700)
	gorev_p.add_child(gorev_l)
	kok.add_child(gorev_p)
	kurye_p = PanelContainer.new()
	kurye_p.add_theme_stylebox_override("panel", stil(Color("f07d1a"), 22, Color.WHITE, 3, 18))
	kurye_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kurye_p.position = Vector2(0, 140)
	kurye_l = yazi("", 27, Color.WHITE, 800)
	kurye_p.add_child(kurye_l)
	kurye_p.visible = false
	kok.add_child(kurye_p)
	_bildir_v = VBoxContainer.new()
	_bildir_v.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bildir_v.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bildir_v.offset_top = 96
	_bildir_v.add_theme_constant_override("separation", 8)
	_bildir_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(_bildir_v)
	atla_b = dugme(Dil.t("Günü atla"), 28, Color("3c4a5c"), func() -> void: main.gunu_atla())
	atla_b.name = "gunu_atla"
	atla_b.custom_minimum_size = Vector2(240, 104)
	atla_b.visible = false
	kok.add_child(atla_b)
	_paneller.append(atla_b)
	ana = dugme("", 40, YESIL, func() -> void: main.ana_dugme())
	ana.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ana.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ana.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ana.visible = false
	kok.add_child(ana)
	_paneller.append(ana)


## Markette raf düğmeleri yerine tek "Reyonlar" düğmesi: reyon seçici açar
func _gez_bas(k: String) -> void:
	if k == "tablet":
		main.tablet.ac("")
	elif k == "reyonlar":
		reyon_ac()
	else:
		main.sahne(k)


var reyon_p: Control
var _reyon_say := {}


func reyon_ac() -> void:
	if reyon_p and is_instance_valid(reyon_p):
		reyon_p.queue_free()
	reyon_p = _karart(.45)
	_reyon_sira = []
	var v := _orta(reyon_p, 900)
	v.add_child(yazi(Dil.t("Reyonlar"), 40, KIRMIZI, 900))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	for r: String in Dukkan.MARKET_GOR:
		if not main.dukkan.gor_acik(r):
			continue
		var n := int(_reyon_say.get(r, 0))
		var b := dugme(Dukkan.MARKET_AD[r] + ("  (%d)" % n if n > 0 else ""), 28, KIRMIZI if n > 0 else Color("6b4a34"), func() -> void:
			reyon_p.queue_free()
			reyon_p = null
			main.sahne(r))
		b.name = "reyon_" + r
		b.custom_minimum_size = Vector2(280, 96)
		g.add_child(b)
		_reyon_sira.append(b)
		if PC.aktif() and _reyon_sira.size() <= 10:
			var tk := _tus_kutu()
			(tk.get_child(0) as Label).text = str(_reyon_sira.size() % 10)
			b.add_child(tk)
	var k := dugme(Dil.t("Kapat") + (Dil.t("  (Esc)") if PC.aktif() else ""), 28, Color("9b8f84"), func() -> void:
		reyon_p.queue_free()
		reyon_p = null)
	k.name = "reyon_kapat"
	k.custom_minimum_size.y = 76
	v.add_child(k)


func gezinme_yenile() -> void:
	var mk := Dukkan.market()
	for k: String in ["raf", "dolap", "raf2", "dolap2", "manav", "dondurucu"]:
		gez[k].visible = not mk
	gez["reyonlar"].visible = mk
	if mk:
		kasiyer_b.text = Dil.t("Kasayı devral") if Durum.kasiyer_acik else Dil.t("Kasayı %s'e bırak") % (Dil.t("Sinan") if Durum.var_mi("ekkasa") else Dil.t("Elif"))
		_gez_boyut()
		return
	gez["raf2"].visible = Durum.var_mi("genislet")
	gez["dolap2"].visible = Durum.var_mi("genislet")
	gez["manav"].visible = Durum.var_mi("manav")
	gez["dondurucu"].visible = Durum.var_mi("dondurucu")
	(gez["dolap"] as Button).text = Dil.t("Dolap") if Durum.var_mi("dolap1") else Dil.t("Ekmek")
	kasiyer_b.text = Dil.t("Kasayı devral") if Durum.kasiyer_acik else Dil.t("Kasayı %s'e bırak") % (Dil.t("Sinan") if Durum.var_mi("ekkasa") else Dil.t("Elif"))
	_gez_boyut()


## Görünen düğme sayısına ve ekran yüksekliğine göre düğme boyu ve sütun sayısı
func _gez_boyut() -> void:
	if _gez_g == null:
		return
	var bl: Array = _gez_g.get_children().filter(func(b: Control) -> bool: return b.visible)
	_tus_yaz(bl)
	var n := maxi(1, bl.size())
	var ust := 162.0
	var alan := maxf(200.0, kok.size.y - ust - 16.0)
	# önce büyük boy dene; içerik (simge + yazı) sığmıyorsa küçült, yine sığmazsa iki sütun
	for deneme in 3:
		var sut := 1 if deneme < 2 else 2
		var buyuk := deneme == 0
		var w := 136.0 if sut == 1 else 118.0
		var enaz := 0.0
		for b: Button in bl:
			b.add_theme_font_size_override("font_size", 23 if buyuk else 19)
			b.add_theme_constant_override("icon_max_width", 38 if buyuk else 26)
			b.custom_minimum_size = Vector2(w, 0)
			enaz = maxf(enaz, b.get_combined_minimum_size().y)
		var sira := int(ceil(float(n) / sut))
		var h := clampf((alan - 10.0 * (sira - 1)) / sira, enaz, 100.0)
		if h * sira + 10.0 * (sira - 1) <= alan or deneme == 2:
			_gez_g.columns = sut
			for b: Button in bl:
				b.custom_minimum_size = Vector2(w, h)
				(rozet_of(b)).position = Vector2(w - 30.0, -12)
			_gez_g.reset_size()
			var top := (h + 10.0) * sira - 10.0
			_gez_g.position = Vector2(0.0, maxf(ust, (kok.size.y - top) / 2.0 + 40.0))
			return


func rozet_of(b: Button) -> Control:
	for k: String in gez:
		if gez[k] == b:
			return rozet[k]
	return b


func gorev_yaz() -> void:
	if Durum.gorev >= Veri.GOREV.size():
		gorev_p.visible = false
		return
	var g: Dictionary = Veri.GOREV[Durum.gorev]
	var bit := Durum.gorev_bitti(g["id"])
	var t := (Dil.t("Görev tamam! Ödül tablette: %s") % Veri.tl(g["odul"])) if bit else Dil.t("Görev: ") + str(g["ad"])
	if gorev_l.text != t:
		gorev_l.text = t
		gorev_l.add_theme_color_override("font_color", YESIL if bit else KOYU)
		gorev_p.reset_size()


## Üst ortada birkaç saniye duran haber
func bildir(t: String, c: Color = Color("2b1d15"), sure: float = 4.5) -> void:
	# ekranda aynısı duruyorsa tekrar gösterme
	for o: Node in _bildir_v.get_children():
		if not o.is_queued_for_deletion() and o.has_meta("t") and o.get_meta("t") == t:
			return
	var p := PanelContainer.new()
	p.set_meta("t", t)
	p.add_theme_stylebox_override("panel", stil(c, 24, Color(1, 1, 1, .35), 2, 26))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := yazi(t, 28, Color("fff6e3"), 700)
	# uzun haber ekrandan taşmasın: genişliği sınırla, alt satıra geç
	var en := kok.size.x * .62
	if l.get_minimum_size().x > en:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = en
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sure += 3.0
	p.add_child(l)
	_bildir_v.add_child(p)
	while _bildir_v.get_child_count() > 4:
		var e := _bildir_v.get_child(0)
		e.queue_free()
		break
	p.modulate.a = 0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, .25)
	tw.tween_interval(sure)
	tw.tween_property(p, "modulate:a", 0.0, .4)
	tw.tween_callback(p.queue_free)


func _panel_sag(g: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stil(KREM, 30, Color("d9b777"), 5, 30))
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.offset_top = 96
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.custom_minimum_size.x = g
	p.visible = false
	kok.add_child(p)
	_paneller.append(p)
	return p


func _satir(u: Container, a: String, b: int, c: Color = KOYU, w: int = 800) -> Label:
	var h := HBoxContainer.new()
	var x := yazi(a, int(b * .78), GRI.darkened(.25), 700)
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(x)
	var l := yazi("", b, c, w)
	h.add_child(l)
	u.add_child(h)
	return l


func _nakit() -> void:
	nakit = _panel_sag(430)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	nakit.add_child(v)
	n_l["t"] = _satir(v, Dil.t("Toplam"), 34)
	n_l["v"] = _satir(v, Dil.t("Verilen"), 34)
	v.add_child(HSeparator.new())
	v.add_child(yazi(Dil.t("Para üstü"), 28, GRI.darkened(.25), 700))
	n_l["u"] = yazi("", 60, KIRMIZI, 900)
	v.add_child(n_l["u"])
	n_l["k"] = _satir(v, Dil.t("Tablada"), 36)
	ver_b = dugme(Dil.t("Ver"), 42, YESIL, func() -> void: main.kasa.ustu_ver())
	ver_b.custom_minimum_size.y = 96
	v.add_child(ver_b)


func nakit_ac(t: int, v: int, u: int) -> void:
	n_l["t"].text = Veri.tl(t)
	n_l["v"].text = Veri.tl(v)
	n_l["u"].text = Veri.tl(u) if Durum.var_mi("ustu") else Dil.t("Sen hesapla")
	n_l["u"].add_theme_font_size_override("font_size", 60 if Durum.var_mi("ustu") else 40)
	nakit.visible = true
	nakit_yaz(0, u)


func nakit_yaz(t: int, u: int) -> void:
	n_l["k"].text = Veri.tl(t)
	var g := Durum.var_mi("ustu")
	n_l["k"].add_theme_color_override("font_color", KOYU if not g else (YESIL if t == u else (KIRMIZI if t > u else KOYU)))
	ver_b.modulate = Color.WHITE if t == u or not g else Color(1, 1, 1, .6)


func _defter() -> void:
	defterp = _panel_sag(440)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	defterp.add_child(v)
	v.add_child(yazi(Dil.t("Veresiye"), 38, KIRMIZI, 900))
	defter_l = yazi("", 28, KOYU, 700)
	defter_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	defter_l.custom_minimum_size.x = 380
	v.add_child(defter_l)
	var a := dugme(Dil.t("Deftere yaz"), 36, YESIL, func() -> void: main.kasa.defter_cevap(true))
	a.name = "defter_evet"
	a.custom_minimum_size.y = 92
	v.add_child(a)
	var b := dugme(Dil.t("Peşin olsun"), 32, Color("6b4a34"), func() -> void: main.kasa.defter_cevap(false))
	b.name = "defter_hayir"
	b.custom_minimum_size.y = 80
	v.add_child(b)


# ---------- elektrik yokken fiyatı elle girme
var ellep: PanelContainer
var elle_u: Label
var elle_g: Label
var elle_s := ""


func _elle() -> void:
	ellep = _panel_sag(400)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	ellep.add_child(v)
	elle_b = yazi(Dil.t("Barkod okumuyor!"), 30, KIRMIZI, 900)
	v.add_child(elle_b)
	elle_u = yazi("", 24, KOYU, 700)
	elle_u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elle_u.custom_minimum_size.x = 340
	v.add_child(elle_u)
	var ek := PanelContainer.new()
	ek.add_theme_stylebox_override("panel", stil(Color("1d2a22"), 14, Color.TRANSPARENT, 0, 10))
	elle_g = yazi("", 44, Color("bfe3b4"), 900)
	elle_g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ek.add_child(elle_g)
	v.add_child(ek)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for t: String in ["1", "2", "3", "4", "5", "6", "7", "8", "9", ",", "0", "⌫"]:
		var ad: String = {",": "virgul", "⌫": "sil"}.get(t, t)
		var b := dugme(Dil.kesir_isareti() if t == "," else t, 36, Color("6b4a34") if t in [",", "⌫"] else Color("3c4a5c"), func() -> void: _elle_tus(t))
		b.name = "elle_" + ad
		b.custom_minimum_size = Vector2(110, 74)
		g.add_child(b)
	var gb := dugme(Dil.t("Gir"), 36, YESIL, func() -> void: _elle_gir())
	gb.name = "elle_gir"
	gb.custom_minimum_size.y = 80
	v.add_child(gb)


var elle_b: Label


func elle_ac(u: String, f: int, okuyucusuz: bool = false) -> void:
	elle_b.text = Dil.t("Fiyatı kasaya yaz") if okuyucusuz else Dil.t("Barkod okumuyor!")
	elle_u.text = Dil.t("%s\nEtiket: %s") % [Veri.URUN[u]["ad"], Veri.tl(f)]
	elle_temizle()
	ellep.visible = true


func elle_temizle() -> void:
	elle_s = ""
	elle_g.text = Dil.isaretli("0")


func elle_kapat() -> void:
	if ellep:
		ellep.visible = false


func _elle_tus(t: String) -> void:
	if t == "⌫":
		elle_s = elle_s.left(-1)
	elif t == ",":
		var ks := Dil.kesir_isareti()
		if not ks in elle_s and int(Dil.p()["ondalik"]) > 0:
			elle_s += ks if elle_s != "" else "0" + ks
	elif elle_s.length() < 7 and not (Dil.kesir_isareti() in elle_s and elle_s.get_slice(Dil.kesir_isareti(), 1).length() >= 2):
		elle_s += t
	elle_g.text = Dil.isaretli(elle_s if elle_s != "" else "0")


## "23,9" -> 2390 kuruş
static func elle_kurus(t: String) -> int:
	return Dil.elle(t)


func _elle_gir() -> void:
	if elle_s == "":
		return
	main.kasa.elle_gir(elle_kurus(elle_s))


func defter_sor(m: Musteri, t: int) -> void:
	var eski := int(Durum.defter.get(m.ad, {"borc": 0})["borc"])
	defter_l.text = Dil.t("%s %s tutarı deftere yazdırmak istiyor.%s") % [m.ad, Veri.tl(t), Dil.t(" Zaten %s borcu var.") % Veri.tl(eski) if eski > 0 else ""]
	defterp.visible = true


func defter_kapat() -> void:
	defterp.visible = false


func odeme_kapat() -> void:
	nakit.visible = false
	defterp.visible = false


# ---------- bilgi
var _bilgi_son := []


func bilgi(gun: int, h: float, para: int, ciro: int, hedef: int, acik: bool) -> void:
	var anahtar := [gun, int(h * 60) if acik else -1, para, ciro, hedef, acik, Durum.gece]
	if anahtar == _bilgi_son:
		return
	_bilgi_son = anahtar
	l_gun.text = Dil.t("Gün %d   %02d:%02d") % [gun, int(h), int(fmod(h, 1.0) * 60)] if acik else Dil.t("Gün %d   %s") % [gun, Dil.t("Akşam") if Durum.gece else Dil.t("Hazırlık")]
	l_para.text = Veri.tl(para)
	l_hedef.text = Dil.t("%s / %s") % [Dil.sayi(ciro - ciro % 100), Veri.tl(hedef)]
	b_hedef.max_value = hedef
	b_hedef.value = ciro


func ipucu(t: String) -> void:
	ipucu_l.text = t
	ipucu_p.visible = t != ""
	ipucu_p.reset_size()
	var x0 := ust.size.x + 18
	var x1 := kok.size.x - 110
	ipucu_p.position = Vector2(clampf((x0 + x1 - ipucu_p.size.x) / 2, x0, maxf(x0, x1 - ipucu_p.size.x)), 6)


func rozet_yaz(k: String, n: int) -> void:
	if not rozet.has(k) or (Dukkan.market() and k in Dukkan.MARKET_GOR):
		_reyon_say[k] = n
		var t := 0
		for x: String in _reyon_say:
			t += int(_reyon_say[x])
		rozet["reyonlar"].visible = t > 0
		(rozet["reyonlar"].get_child(0) as Label).text = str(t)
		if not rozet.has(k):
			return
	rozet[k].visible = n > 0
	(rozet[k].get_child(0) as Label).text = str(n)


func sahne_isaret(k: String) -> void:
	for x: String in gez:
		var c := KIRMIZI if x == k else Color("6b4a34")
		(gez[x] as Button).add_theme_stylebox_override("normal", stil(c, 24, c.lightened(.25), 3, 16))
		(gez[x] as Button).add_theme_stylebox_override("hover", stil(c, 24, c.lightened(.25), 3, 16))


func el_goster(a: Vector3, b: Vector3) -> void:
	if a == el_a and b == el_b:
		return
	el_a = a
	el_b = b
	_el_t = 0
	el.visible = a != Vector3.INF


func ucan(t: String, c: Color, yer: Vector3) -> void:
	var l := yazi(t, 40, c, 900)
	l.add_theme_color_override("font_outline_color", Color(.12, .07, .04))
	l.add_theme_constant_override("outline_size", 12)
	add_child(l)
	var p: Vector2 = main.dukkan.cam.unproject_position(yer)
	l.reset_size()
	var s := get_viewport().get_visible_rect().size
	l.position = Vector2(clampf(p.x - l.size.x / 2, 20, s.x - l.size.x - 20), clampf(p.y, 120, s.y - 120))
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 90, .95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, .35).set_delay(.6)
	tw.chain().tween_callback(l.queue_free)


# ---------- balonlar
func _balon(m: Musteri) -> Dictionary:
	if balon.has(m):
		return balon[m]
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", stil(Color(1, 1, 1, .97), 22, Color("d8c9b0"), 2, 18))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var ad := yazi(m.ad, 22, GRI, 800)
	ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ad)
	var l := yazi("", 29, KOYU, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 330
	v.add_child(l)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(120, 15)
	b.max_value = 1.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("background", _cubuk(Color("ddd3c4")))
	var dolu := _cubuk(YESIL)
	b.add_theme_stylebox_override("fill", dolu)
	v.add_child(b)
	add_child(p)
	move_child(p, 0)
	balon[m] = {"p": p, "l": l, "ad": ad, "b": b, "d": dolu, "t": 0.0, "kalici": ""}
	return balon[m]


func soyle(m: Musteri, t: String, kizgin: bool = false, kalici: bool = false) -> void:
	var b := _balon(m)
	b["l"].text = t
	b["l"].add_theme_color_override("font_color", KIRMIZI if kizgin else KOYU)
	b["t"] = 3.6
	if kalici:
		b["kalici"] = t
	(b["p"] as Control).reset_size()


func balon_sil(m: Musteri) -> void:
	if balon.has(m):
		(balon[m]["p"] as Node).queue_free()
		balon.erase(m)


func _process(delta: float) -> void:
	var ekran := get_viewport().get_visible_rect().size
	var c: Camera3D = main.dukkan.cam
	var dolu_yer: Array[Rect2] = []
	var hepsi: Array = balon.keys()
	hepsi.sort_custom(func(a: Musteri, b: Musteri) -> bool: return a.hal == "kasa" and b.hal != "kasa")
	for m: Musteri in hepsi:
		var b: Dictionary = balon[m]
		var p: PanelContainer = b["p"]
		b["t"] = maxf(0, float(b["t"]) - delta)
		if b["t"] <= 0.0 and b["kalici"] != "" and b["l"].text != b["kalici"]:
			b["l"].text = b["kalici"]
			b["l"].add_theme_color_override("font_color", KOYU)
		var kasada: bool = m.hal == "kasa"
		var konus: bool = b["t"] > 0.0 or (kasada and b["kalici"] != "")
		var sirada: bool = m.hal in ["sira", "kasa"]
		var gor: bool = main.dukkan.gorunum in ["kasa", "odeme", "kart"] and (konus or sirada) and not c.is_position_behind(m.kafa()) and not _perde()
		p.visible = gor
		if not gor:
			continue
		b["l"].visible = konus
		b["ad"].visible = konus
		b["b"].visible = sirada
		b["b"].value = m.sabir
		(b["d"] as StyleBoxFlat).bg_color = YESIL if m.sabir > .5 else (Color("f09a1a") if m.sabir > .25 else Color("e0311f"))
		p.reset_size()
		var q := c.unproject_position(m.kafa())
		var y := q.y - p.size.y - 6
		p.position = Vector2(clampf(q.x - p.size.x / 2, 190, ekran.x - p.size.x - (500 if nakit.visible or defterp.visible else 24)), clampf(y, 108, ekran.y - p.size.y - 20))
		var rc := Rect2(p.position, p.size).grow(6)
		if dolu_yer.any(func(o: Rect2) -> bool: return o.intersects(rc)):
			p.visible = false
		else:
			dolu_yer.append(rc)
	# eğitim eli
	if el.visible:
		_el_t = fmod(_el_t + delta, 1.5)
		var t := smoothstep(.15, 1.05, _el_t)
		var w := el_a.lerp(el_b, t)
		el.position = c.unproject_position(w) - kok.position - Vector2(44, 14)
		el.modulate.a = clampf(minf(_el_t * 6, (1.5 - _el_t) * 4), 0, 1)
	if ana.visible and not ana.disabled:
		ana.pivot_offset = ana.size / 2
		ana.scale = Vector2.ONE * (1.0 + .025 * sin(Time.get_ticks_msec() * .006))


func _perde() -> bool:
	return (reyon_p != null and is_instance_valid(reyon_p)) or (son != null and is_instance_valid(son)) or (menu != null and is_instance_valid(menu) and menu.visible) or (ayar_p != null and is_instance_valid(ayar_p)) or (main.tablet != null and main.tablet.acik)


## Dokunuş bir panelin/düğmenin üstünde mi?
func ustunde(p: Vector2) -> bool:
	if _perde():
		return true
	for c in _paneller:
		if c.is_visible_in_tree() and c.get_global_rect().has_point(p):
			return true
	return false


# ---------- tam ekran paneller
func _karart(a: float) -> Control:
	var k := ColorRect.new()
	k.color = Color(.07, .04, .02, a)
	k.set_anchors_preset(Control.PRESET_FULL_RECT)
	k.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(k)
	return k


func _orta(k: Control, g: float) -> VBoxContainer:
	var m := CenterContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_child(m)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stil(KREM, 36, Color("d9b777"), 6, 46))
	p.custom_minimum_size.x = g
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v


func gun_sonu(s: Dictionary) -> void:
	son = _karart(.55)
	kok.visible = false
	var v := _orta(son, 880)
	var b := yazi(Dil.t("%d. gün bitti") % s["gun"], 52, KIRMIZI, 900)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	var ad := [Dil.t("Satış hedefi"), Dil.t("Kaçan müşteri yok"), Dil.t("Hatasız kasa, dolu raf")]
	for i in 3:
		var y := VBoxContainer.new()
		y.custom_minimum_size.x = 235
		var t := TextureRect.new()
		t.texture = load(Dil.doku("ik_yildiz"))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(112, 112)
		t.modulate = Color("f5b323") if s["yildiz"][i] else Color("d6c8b2")
		y.add_child(t)
		var l := yazi(ad[i], 22, KOYU if s["yildiz"][i] else GRI, 700)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.add_child(l)
		h.add_child(y)
		t.pivot_offset = Vector2(117, 56)
		t.scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_interval(.25 + i * .28)
		tw.tween_property(t, "scale", Vector2.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for x: Array in [[Dil.t("Satış (%d müşteri)") % s["musteri"], s["ciro"], YESIL], [Dil.t("Satılan malın alışı"), -s["maliyet"], KOYU], [Dil.t("Kira ve elektrik"), -s["kira"], KOYU], [Dil.t("Personel maaşı"), -s["maas"], KOYU], [Dil.t("Bayat ekmek ve kayıp"), -s["zarar"], KOYU]]:
		if x[1] != 0 or x[0].begins_with(Dil.t("Satış")):
			_satir(v, x[0], 34, x[2]).text = Veri.tl(x[1])
	v.add_child(HSeparator.new())
	var kar: int = s["kar"]
	_satir(v, Dil.t("Günün kârı"), 44, YESIL if kar >= 0 else KIRMIZI, 900).text = Veri.tl(kar)
	for o: String in s.get("olay", []):
		var ol := yazi(o, 25, Color("8c1812"), 700)
		ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ol)
	var n := yazi(Dil.t("Kasada %s var%s. Şimdi raflara bakıp yarının siparişini verebilirsin.") % [Veri.tl(Durum.para), Dil.t(", defterde %s alacak") % Veri.tl(Durum.borc_toplam()) if Durum.borc_toplam() > 0 else ""], 24, GRI.darkened(.2), 600)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(n)
	var d := dugme(Dil.t("Raflara bak, sipariş ver"), 40, YESIL, func() -> void:
		son.queue_free()
		son = null
		kok.visible = true
		main.gece_basla())
	d.name = "devam"
	d.custom_minimum_size.y = 100
	v.add_child(d)


func menu_ac() -> void:
	if menu and is_instance_valid(menu):
		menu.queue_free()
	menu = _karart(.12)
	kok.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	v.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BOTH
	v.offset_left = 110
	v.custom_minimum_size.x = 720
	menu.add_child(v)
	var t := TextureRect.new()
	t.texture = load(Dil.doku("tabela"))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = Vector2(720, 180)
	v.add_child(t)
	var o := dugme(Dil.t("Devam et: %d. gün") % Durum.gun if Durum.kayit_var else Dil.t("Oyna"), 46, YESIL, func() -> void:
		menu.queue_free()
		menu = null
		kok.visible = true
		main.basla())
	o.name = "oyna"
	o.custom_minimum_size.y = 118
	v.add_child(o)
	if Durum.kayit_var:
		var y := dugme(Dil.t("Yeni oyun"), 32, Color("6b4a34"), func() -> void: _yeni_sor())
		y.custom_minimum_size.y = 84
		v.add_child(y)
	var dl := dugme(Dil.t("Dil: %s") % Dil.AD[Dil.kod], 30, Color("3c4a5c"), func() -> void: dil_sec_ac())
	dl.name = "dil_dugme"
	dl.custom_minimum_size.y = 76
	v.add_child(dl)


## Dil ve para birimi seçimi; seçince ekran baştan kurulur
func dil_sec_ac() -> void:
	var p := _karart(.5)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.name = "dil_panel"
	var v := _orta(p, 640)
	var b := yazi(Dil.t("Dil ve para birimi"), 40, KIRMIZI, 900)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	for k: String in Dil.DILLER:
		var d := dugme("%s  ·  %s" % [Dil.AD[k], Dil.ULKE[k]], 32, YESIL if k == Dil.kod else Color("6b4a34"), func() -> void:
			get_tree().paused = false
			Durum.kaydet()
			Dil.degistir(k)
			get_tree().reload_current_scene())
		d.name = "dil_" + k
		d.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(d)
	var vz := dugme(Dil.t("Vazgeç"), 30, Color("3c4a5c"), func() -> void: p.queue_free())
	v.add_child(vz)


func _yeni_sor() -> void:
	ayar_p = _karart(.5)
	var v := _orta(ayar_p, 760)
	var l := yazi(Dil.t("Kayıtlı dükkânın silinecek. Baştan başlansın mı?"), 34, KOYU, 700)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	v.add_child(dugme(Dil.t("Baştan başla"), 34, KIRMIZI, func() -> void:
		Durum.sifirla()
		Durum.kaydet()
		get_tree().reload_current_scene()))
	var vz := dugme(Dil.t("Vazgeç"), 34, Color("6b4a34"), func() -> void:
		ayar_p.queue_free()
		ayar_p = null)
	vz.name = "vazgec"
	v.add_child(vz)


func ayar_ac() -> void:
	if _perde():
		return
	get_tree().paused = true
	ayar_p = _karart(.5)
	ayar_p.process_mode = Node.PROCESS_MODE_ALWAYS
	var v := _orta(ayar_p, 620)
	var b := yazi(Dil.t("Mola"), 48, KIRMIZI, 900)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	# düğme yazıları lambda içinden düğmeyi adından bulup günceller
	var mz := dugme(Dil.t("Müzik: %s") % (Dil.t("açık") if Durum.muzik else Dil.t("kapalı")), 34, Color("6b4a34"), func() -> void:
		Durum.muzik = not Durum.muzik
		(ayar_p.find_child("ayar_muzik", true, false) as Button).text = "Müzik: %s" % ("açık" if Durum.muzik else "kapalı")
		Ses.ayar())
	mz.name = "ayar_muzik"
	v.add_child(mz)
	var se := dugme(Dil.t("Ses efektleri: %s") % (Dil.t("açık") if Durum.efekt else Dil.t("kapalı")), 34, Color("6b4a34"), func() -> void:
		Durum.efekt = not Durum.efekt
		(ayar_p.find_child("ayar_efekt", true, false) as Button).text = "Ses efektleri: %s" % ("açık" if Durum.efekt else "kapalı")
		Ses.ayar())
	se.name = "ayar_efekt"
	v.add_child(se)
	var gad := [Dil.t("Düşük (30 FPS)"), Dil.t("Orta (60 FPS)"), Dil.t("Yüksek (60 FPS, keskin kenar)")] if PC.aktif() else [Dil.t("Pil dostu"), Dil.t("Dengeli"), Dil.t("Akıcı (60 FPS)")]
	var gr := dugme(Dil.t("Grafik: %s") % gad[Durum.grafik], 34, Color("6b4a34"), func() -> void:
		Durum.grafik = (Durum.grafik + 1) % 3
		(ayar_p.find_child("ayar_grafik", true, false) as Button).text = Dil.t("Grafik: %s") % gad[Durum.grafik]
		main.grafik())
	gr.name = "ayar_grafik"
	v.add_child(gr)
	if PC.aktif():
		_pc_ayarlar(v)
	var dl := dugme(Dil.t("Dil: %s") % Dil.AD[Dil.kod], 30, Color("3c4a5c"), func() -> void: dil_sec_ac())
	dl.name = "dil_dugme"
	v.add_child(dl)
	var am := dugme(Dil.t("Ana menüye dön"), 30, Color("6b4a34"), func() -> void:
		get_tree().paused = false
		Durum.kaydet()
		get_tree().reload_current_scene())
	am.name = "ana_menu"
	v.add_child(am)
	if Durum.mekan != "market":
		# deneme kısayolu: hikâyeyi bitirip Halil Market'e geçer
		var tm := dugme(Dil.t("Test: Halil Market'e geç"), 28, Color("3c4a5c"), func() -> void:
			get_tree().paused = false
			ayar_p.queue_free()
			ayar_p = null
			Durum.hikaye_bitti = true
			Durum.esya["saat"] = true
			Durum.olay["market"] = Durum.gun
			Durum.para = maxi(Durum.para, 2000000)
			main.markete_tasin())
		tm.name = "test_market"
		v.add_child(tm)
	var d := dugme(Dil.t("Devam et"), 40, YESIL, func() -> void:
		get_tree().paused = false
		Durum.kaydet()
		ayar_p.queue_free()
		ayar_p = null)
	d.name = "devam"
	d.custom_minimum_size.y = 96
	v.add_child(d)


# ---------- hikâye
## secenekler: [[etiket, sonuç yazısı, iş], ...] verilirse son sayfada "Devam" yerine seçim düğmeleri çıkar
func hikaye(sayfalar: Array, bitince: Callable, secenekler: Array = [], resim: bool = true) -> void:
	son = _karart(.62)
	kok.visible = false
	var k := son
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER)
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.grow_vertical = Control.GROW_DIRECTION_BOTH
	h.add_theme_constant_override("separation", 46)
	k.add_child(h)
	var f := TextureRect.new()
	f.texture = load(Dil.doku("foto_dede"))
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.custom_minimum_size = Vector2(420, 525)
	h.add_child(f)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stil(Color("f7ebcb"), 18, Color("c9a769"), 5, 50))
	p.custom_minimum_size = Vector2(900, 525)
	h.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 24)
	p.add_child(v)
	var b := yazi("", 46, KIRMIZI, 900)
	v.add_child(b)
	var l := yazi("", 34, KOYU, 600)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 780
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	var no := [0]
	var sec := VBoxContainer.new()
	sec.add_theme_constant_override("separation", 12)
	sec.visible = false
	var kapat := func() -> void:
		son.queue_free()
		son = null
		kok.visible = true
	for i in secenekler.size():
		var x: Array = secenekler[i]
		var sb := dugme(x[0], 32, YESIL if i == 0 else Color("6b4a34"), func() -> void:
			kapat.call()
			(x[2] as Callable).call()
			if str(x[1]) != "":
				bildir(x[1], Color("2b1d15"), 6.0)
			Durum.kaydet()
			bitince.call())
		sb.name = "secim_%d" % i
		sb.custom_minimum_size.y = 78
		sec.add_child(sb)
	var dh: Array = [null]
	var yaz := func() -> void:
		b.text = sayfalar[no[0]][0]
		l.text = sayfalar[no[0]][1]
		# sayfanın kişisi: üçüncü öğe (portre adı ya da "dede")
		var kim: String = str(sayfalar[no[0]][2]) if (sayfalar[no[0]] as Array).size() > 2 else ("dede" if resim else "")
		f.visible = kim != ""
		if kim != "":
			f.texture = load(Dil.doku("foto_dede") if kim == "dede" else Dil.doku("portre/" + kim))
		l.visible_ratio = 0.0
		l.create_tween().tween_property(l, "visible_ratio", 1.0, 1.4)
		var sonda: bool = no[0] == sayfalar.size() - 1 and not secenekler.is_empty()
		sec.visible = sonda
		(dh[0] as Button).visible = not sonda
	var d := dugme(Dil.t("Devam"), 38, YESIL, func() -> void:
		no[0] += 1
		if no[0] >= sayfalar.size():
			son.queue_free()
			son = null
			kok.visible = true
			bitince.call()
		else:
			yaz.call())
	d.name = "hikaye_devam"
	d.custom_minimum_size.y = 92
	dh[0] = d
	v.add_child(d)
	v.add_child(sec)
	yaz.call()


# ---------- PC: sayı tuşları, Esc, tam ekran
## Düğmenin sol üst köşesindeki klavye tuşu görünümlü küçük etiket
func _tus_kutu() -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "tus"
	var s := StyleBoxFlat.new()
	s.bg_color = Color(1, .97, .9, .93)
	s.set_corner_radius_all(7)
	s.border_color = Color("2b1d15")
	s.set_border_width_all(2)
	s.border_width_bottom = 4
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 1
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := yazi("", 22, KOYU, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.position = Vector2(8, 7)
	return p


## Görünen sol düğmelere sırayla 1, 2, 3... numarası ver
func _tus_yaz(bl: Array) -> void:
	_tus_sira = bl
	if not PC.aktif():
		return
	for k: String in gez:
		var tk: PanelContainer = tus[k]
		var i := bl.find(gez[k])
		tk.visible = i >= 0 and i < 9
		(tk.get_child(0) as Label).text = str(i + 1)


func tus_bas(e: InputEventKey) -> bool:
	var k := e.keycode
	# tabletteki fiyat kutusuna yazılırken kısayollar çalışmaz; Esc yalnız kutudan çıkar
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		if k == KEY_ESCAPE:
			var le := f as LineEdit
			le.text = str(le.get_meta("eski", le.text))
			le.release_focus()
			return true
		return false
	if k == KEY_F11 or (k == KEY_ENTER and e.alt_pressed):
		PC.tam_ekran_degistir(get_window())
		_pc_yazilari()
		return true
	if e.ctrl_pressed or e.alt_pressed or e.meta_pressed:
		return false
	if k == KEY_ESCAPE:
		return _esc()
	var n := -1
	if k >= KEY_1 and k <= KEY_9:
		n = k - KEY_0
	elif k >= KEY_KP_1 and k <= KEY_KP_9:
		n = k - KEY_KP_0
	elif k == KEY_0 or k == KEY_KP_0:
		n = 10
	if n < 0:
		return false
	return sayi_tusu(n)


## n. sayı tuşu: reyon seçici açıksa n. reyon, değilse soldaki n. düğme
func sayi_tusu(n: int) -> bool:
	if reyon_p != null and is_instance_valid(reyon_p):
		if n <= _reyon_sira.size():
			var rb: Button = _reyon_sira[n - 1]
			_tus_parla(rb)
			rb.pressed.emit()
			return true
		return false
	if (son != null and is_instance_valid(son)) or (menu != null and is_instance_valid(menu) and menu.visible) or (ayar_p != null and is_instance_valid(ayar_p)):
		return false
	if main.hal in ["menu", "bitti"] or n > 9 or n > _tus_sira.size():
		return false
	var b: Button = _tus_sira[n - 1]
	if main.tablet != null and main.tablet.acik:
		main.tablet.kapat()
		if b == gez["tablet"]:
			# tabletin tuşu açık tableti kapatır
			return true
	if b.disabled or not b.is_visible_in_tree():
		return false
	_tus_parla(b)
	b.pressed.emit()
	return true


func _esc() -> bool:
	if reyon_p != null and is_instance_valid(reyon_p):
		reyon_p.queue_free()
		reyon_p = null
		return true
	if main.tablet != null and main.tablet.acik:
		main.tablet.kapat()
		return true
	if ayar_p != null and is_instance_valid(ayar_p):
		for ad: String in ["devam", "vazgec"]:
			var d := ayar_p.find_child(ad, true, false) as Button
			if d:
				d.pressed.emit()
				return true
		return false
	if (son != null and is_instance_valid(son)) or (menu != null and is_instance_valid(menu) and menu.visible):
		return false
	if main.hal in ["menu", "bitti"]:
		return false
	ayar_ac()
	return true


func _tus_parla(b: Control) -> void:
	b.pivot_offset = b.size / 2
	var t := b.create_tween()
	t.tween_property(b, "scale", Vector2.ONE * .9, .06)
	t.tween_property(b, "scale", Vector2.ONE, .1)


## Mola menüsünde PC'ye özel satır: ekran modu, arayüz boyutu, kısayollar
func _pc_ayarlar(v: VBoxContainer) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var te := dugme("", 28, Color("6b4a34"), func() -> void:
		PC.tam_ekran_degistir(get_window())
		_pc_yazilari())
	te.name = "ayar_ekran"
	te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(te)
	var ol := dugme("", 28, Color("6b4a34"), func() -> void:
		PC.olcek_degistir(get_window())
		_pc_yazilari())
	ol.name = "ayar_olcek"
	ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ol)
	var l := yazi(Dil.t("1-9: ekranlar   ·   Esc: mola   ·   F11: tam ekran"), 22, GRI, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	_pc_yazilari()


func _pc_yazilari() -> void:
	if ayar_p == null or not is_instance_valid(ayar_p):
		return
	var te := ayar_p.find_child("ayar_ekran", true, false) as Button
	if te:
		te.text = Dil.t("Ekran: %s") % (Dil.t("Tam ekran") if PC.tam_ekran else Dil.t("Pencere"))
	var ol := ayar_p.find_child("ayar_olcek", true, false) as Button
	if ol:
		ol.text = Dil.t("Yazı boyu: %s") % PC.OLCEK_AD[PC.olcek]
