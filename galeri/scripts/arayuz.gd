class_name Arayuz
extends RefCounted
## Arayüz yardımcıları: yazı tipi, düğme ve panel stilleri (tek yerden).

const KOYU := Color("1d2733")
const ACIK := Color("fdf8ee")
const VURGU := Color("f2b632")
const YESIL := Color("2f9e5b")
const KIRMIZI := Color("d6453d")

static var _font: FontVariation
static var _tema: Theme


static func font() -> Font:
	if _font == null:
		_font = FontVariation.new()
		_font.base_font = load("res://font/Montserrat.ttf")
		_font.variation_embolden = 0.6
	return _font


static func kutu(renk: Color, yaricap := 18, kenar := 0, kenar_renk := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = renk
	s.set_corner_radius_all(yaricap)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	if kenar > 0:
		s.set_border_width_all(kenar)
		s.border_color = kenar_renk
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s


static func tema() -> Theme:
	if _tema == null:
		_tema = Theme.new()
		_tema.default_font = font()
		_tema.default_font_size = 30
		_tema.set_stylebox("normal", "Button", kutu(Color(0.12, 0.16, 0.22, 0.86)))
		_tema.set_stylebox("hover", "Button", kutu(Color(0.18, 0.24, 0.32, 0.9)))
		_tema.set_stylebox("pressed", "Button", kutu(Color(0.95, 0.71, 0.2, 0.95)))
		_tema.set_stylebox("focus", "Button", StyleBoxEmpty.new())
		_tema.set_color("font_color", "Button", ACIK)
		_tema.set_color("font_pressed_color", "Button", KOYU)
		_tema.set_color("font_hover_color", "Button", ACIK)
		_tema.set_color("font_color", "Label", ACIK)
		_tema.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.6))
		_tema.set_constant("outline_size", "Label", 6)
		_tema.set_stylebox("panel", "PanelContainer", kutu(Color(0.1, 0.13, 0.18, 0.82), 22))
	return _tema


static func dugme(metin: String, boyut := 30) -> Button:
	var b := Button.new()
	b.text = metin
	b.add_theme_font_size_override("font_size", boyut)
	b.focus_mode = Control.FOCUS_NONE
	return b


static func etiket(metin: String, boyut := 30, renk := ACIK) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	return l


## Çapaya göre yerleştirme: konum, çapa noktasına göre ofsettir (ör. sağ üst için eksi x).
static func yerlestir(c: Control, preset: int, konum: Vector2, boyut := Vector2.ZERO) -> void:
	if boyut == Vector2.ZERO:
		boyut = c.custom_minimum_size if c.custom_minimum_size != Vector2.ZERO else c.size
	c.set_anchors_preset(preset)
	c.offset_left = konum.x
	c.offset_top = konum.y
	c.offset_right = konum.x + boyut.x
	c.offset_bottom = konum.y + boyut.y


## Mahalle Bakkalı'daki gibi kart düğme: üstte simge, altta yazı. Seçili olan kırmızı.
static func kart_dugme(ikon: String, metin: String, boyut := Vector2(132, 124)) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = boyut
	b.toggle_mode = false
	b.add_theme_stylebox_override("normal", kutu(Color(0.12, 0.14, 0.18, 0.86), 22))
	b.add_theme_stylebox_override("hover", kutu(Color(0.18, 0.2, 0.26, 0.9), 22))
	b.add_theme_stylebox_override("pressed", kutu(Color(0.85, 0.22, 0.22, 0.95), 22))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := TextureRect.new()
	t.texture = load("res://tex/ui/ik_%s.png" % ikon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(0, boyut.y * 0.42)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var l := etiket(metin, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	b.set_meta("etiket", l)
	return b


static func kart_sec(b: Button, secili: bool, renk := Color(0.85, 0.22, 0.22, 0.95)) -> void:
	b.add_theme_stylebox_override("normal", kutu(renk if secili else Color(0.12, 0.14, 0.18, 0.86), 22))
	b.add_theme_stylebox_override("hover", kutu(renk.lightened(0.08) if secili else Color(0.18, 0.2, 0.26, 0.9), 22))
