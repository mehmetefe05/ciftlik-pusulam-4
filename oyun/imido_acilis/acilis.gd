extends Control
## IMIDO GAMES açılış animasyonu (yaklaşık 3,4 sn). Dokununca, tıklayınca ya da bir tuşa basınca geçilir.
## Kullanım: bu sahneyi projenin ana sahnesi yap, "sonraki_sahne" alanına oyunun asıl açılış sahnesini seç.

## Animasyon bitince açılacak sahne. Boşsa sadece "bitti" sinyali gönderilir.
@export_file("*.tscn") var sonraki_sahne: String = ""
## Ses açık mı.
@export var ses_acik: bool = true
## Logonun ekran genişliğine oranı.
@export_range(0.3, 0.95) var logo_orani: float = 0.62

signal bitti

const Konum = preload("res://imido_acilis/konumlar.gd")
const PARCA := "res://imido_acilis/parca/"
const HARFLER := ["i1", "m", "i2", "d", "o"]
const SURE := 3.4

var _logo: Node2D
var _parca := {}
var _malzeme: ShaderMaterial
var _perde: ColorRect
var _ses: AudioStreamPlayer
var _bitiyor := false
var _baslangic_ms := 0

func _ready() -> void:
	# otomatik testler ve ekran görüntüsü çekimi açılışı beklemez
	if not OS.get_cmdline_user_args().is_empty():
		_bitir.call_deferred()
		return
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_arkaplan_kur()
	_logo = Node2D.new()
	add_child(_logo)
	_malzeme = ShaderMaterial.new()
	_malzeme.shader = load("res://imido_acilis/parlama.gdshader")
	for ad in HARFLER + ["games", "star", "play"]:
		var s := Sprite2D.new()
		s.texture = load(PARCA + ad + ".png")
		s.position = Konum.K[ad]
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if ad in HARFLER:
			s.material = _malzeme
		_logo.add_child(s)
		_parca[ad] = s
	_perde = ColorRect.new()
	_perde.color = Color(0, 0, 0, 0)
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_perde)
	resized.connect(_yerlestir)
	_yerlestir()
	_animasyon()
	if ses_acik:
		_ses = AudioStreamPlayer.new()
		_ses.stream = load("res://imido_acilis/ses/acilis.wav")
		add_child(_ses)
		_ses.play()
	_baslangic_ms = Time.get_ticks_msec()

func _arkaplan_kur() -> void:
	var zemin := ColorRect.new()
	zemin.color = Color("0A0B18")
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zemin)
	var g := Gradient.new()
	g.set_color(0, Color("1E1F40"))
	g.set_color(1, Color(0.04, 0.043, 0.094, 0.0))
	var dok := GradientTexture2D.new()
	dok.gradient = g
	dok.fill = GradientTexture2D.FILL_RADIAL
	dok.fill_from = Vector2(0.5, 0.5)
	dok.fill_to = Vector2(1.0, 0.5)
	dok.width = 256
	dok.height = 256
	var isik := TextureRect.new()
	isik.texture = dok
	isik.stretch_mode = TextureRect.STRETCH_SCALE
	isik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	isik.set_anchors_preset(Control.PRESET_FULL_RECT)
	isik.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(isik)

func _yerlestir() -> void:
	if _logo == null:
		return
	var b := size
	var w: float = min(b.x * logo_orani, b.y * 1.15)
	var o: float = w / Konum.GENISLIK
	_logo.scale = Vector2(o, o)
	_logo.position = b * 0.5

func _animasyon() -> void:
	# Harfler sırayla zıplayarak gelir
	for k in HARFLER.size():
		var s: Sprite2D = _parca[HARFLER[k]]
		var hedef: Vector2 = s.position
		s.position = hedef + Vector2(0, 90)
		s.scale = Vector2(0.2, 0.2)
		s.modulate.a = 0.0
		var t0 := 0.20 + k * 0.09
		var tw := create_tween().set_parallel(true)
		tw.tween_property(s, "position", hedef, 0.42).set_delay(t0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector2.ONE, 0.42).set_delay(t0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 1.0, 0.18).set_delay(t0)
	# Yıldız (hayal et) yukarıdan dönerek düşer
	var yildiz: Sprite2D = _parca["star"]
	var yh: Vector2 = yildiz.position
	yildiz.position = yh + Vector2(0, -420)
	yildiz.rotation = -PI * 1.5
	yildiz.scale = Vector2(0.6, 0.6)
	yildiz.modulate.a = 0.0
	var ty := create_tween().set_parallel(true)
	ty.tween_property(yildiz, "modulate:a", 1.0, 0.12).set_delay(0.80)
	ty.tween_property(yildiz, "position", yh, 0.32).set_delay(0.80).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ty.tween_property(yildiz, "rotation", 0.0, 0.32).set_delay(0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	ty.tween_property(yildiz, "scale", Vector2(1.35, 0.8), 0.32).set_delay(0.80)
	ty.chain().tween_property(yildiz, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var tz := create_tween()
	tz.tween_interval(1.12)
	tz.tween_callback(_kivilcim_patlat.bind(Konum.K["star_merkez"]))
	# Oynat tuşu (yap) da yıldız gibi yukarıdan dönerek düşer
	var oynat: Sprite2D = _parca["play"]
	var oh: Vector2 = oynat.position
	oynat.position = oh + Vector2(0, -420)
	oynat.rotation = PI * 1.5
	oynat.scale = Vector2(0.6, 0.6)
	oynat.modulate.a = 0.0
	var to := create_tween().set_parallel(true)
	to.tween_property(oynat, "modulate:a", 1.0, 0.12).set_delay(1.16)
	to.tween_property(oynat, "position", oh, 0.32).set_delay(1.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	to.tween_property(oynat, "rotation", 0.0, 0.32).set_delay(1.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	to.tween_property(oynat, "scale", Vector2(1.35, 0.8), 0.32).set_delay(1.16)
	to.chain().tween_property(oynat, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var th := create_tween()
	th.tween_interval(1.48)
	th.tween_callback(_halka.bind(Konum.K["play_merkez"]))
	# GAMES yazısı
	var games: Sprite2D = _parca["games"]
	var gh: Vector2 = games.position
	games.position = gh + Vector2(0, 30)
	games.modulate.a = 0.0
	var tg := create_tween().set_parallel(true)
	tg.tween_property(games, "modulate:a", 1.0, 0.4).set_delay(1.60)
	tg.tween_property(games, "position", gh, 0.45).set_delay(1.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Işık şeridi harflerin üstünden geçer
	var tp := create_tween()
	tp.tween_interval(1.55)
	tp.tween_method(_parlama, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Kararma ve bitiş
	var tk := create_tween()
	tk.tween_interval(2.95)
	tk.tween_property(_perde, "color:a", 1.0, 0.42)
	tk.tween_callback(_bitir)

func _parlama(u: float) -> void:
	# Şerit logonun solundan sağına, dünya koordinatında ilerler
	var sol: Vector2 = _logo.to_global(Vector2(-Konum.GENISLIK * 0.65, 0))
	var sag: Vector2 = _logo.to_global(Vector2(Konum.GENISLIK * 0.75, 0))
	var y: float = _logo.global_position.y
	_malzeme.set_shader_parameter("parlama_x", lerp(sol.x, sag.x, u) + y * 0.35)
	_malzeme.set_shader_parameter("genislik", 70.0 * _logo.scale.x)

func _kivilcim_patlat(merkez: Vector2) -> void:
	if _bitiyor:
		return
	_parcacik_sac(merkez, [Color("FFE36A"), Color("FFFFFF"), Color("FF9BD0"), Color("B9A2FF")], 10)
	var p := Sprite2D.new()
	p.texture = load(PARCA + "parilti.png")
	p.position = merkez
	p.modulate = Color(1.0, 0.9, 0.5, 0.9)
	p.scale = Vector2(0.3, 0.3)
	_logo.add_child(p)
	_logo.move_child(p, 0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "scale", Vector2(1.6, 1.6), 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(p.queue_free)

func _parcacik_sac(merkez: Vector2, renkler: Array, adet: int) -> void:
	for k in adet:
		var s := Sprite2D.new()
		s.texture = load(PARCA + "kivilcim.png")
		s.position = merkez
		s.modulate = renkler[k % renkler.size()]
		var boy := randf_range(0.25, 0.55)
		s.scale = Vector2(boy, boy)
		_logo.add_child(s)
		var a := TAU * k / float(adet) + randf_range(-0.2, 0.2)
		var uzak := randf_range(110.0, 210.0)
		var sure := randf_range(0.45, 0.7)
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(s, "position", merkez + Vector2(cos(a), sin(a)) * uzak, sure).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t2.tween_property(s, "rotation", randf_range(-2.0, 2.0), sure)
		t2.tween_property(s, "scale", Vector2.ZERO, sure).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t2.chain().tween_callback(s.queue_free)

func _halka(merkez: Vector2) -> void:
	if _bitiyor:
		return
	_parcacik_sac(merkez, [Color("FFC24A"), Color("FFFFFF"), Color("FF8A1F"), Color("FF9BD0")], 8)
	var h := Sprite2D.new()
	h.texture = load(PARCA + "parilti.png")
	h.position = merkez
	h.modulate = Color(1.0, 0.65, 0.25, 0.8)
	h.scale = Vector2(0.4, 0.4)
	_logo.add_child(h)
	_logo.move_child(h, 0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(h, "scale", Vector2(1.3, 1.3), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(h.queue_free)

func _input(olay: InputEvent) -> void:
	if _bitiyor:
		return
	# Açılır açılmaz yanlışlıkla geçilmesin diye ilk 0,3 sn dokunuş sayılmaz
	if Time.get_ticks_msec() - _baslangic_ms < 300:
		return
	var gec := false
	if olay is InputEventScreenTouch and olay.pressed:
		gec = true
	elif olay is InputEventMouseButton and olay.pressed:
		gec = true
	elif olay is InputEventKey and olay.pressed and not olay.echo:
		gec = true
	elif olay is InputEventJoypadButton and olay.pressed:
		gec = true
	if gec:
		get_viewport().set_input_as_handled()
		_gec()

func _gec() -> void:
	_bitiyor = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_perde, "color:a", 1.0, 0.2)
	if _ses:
		tw.tween_property(_ses, "volume_db", -40.0, 0.2)
	tw.chain().tween_callback(_bitir)

var _bitti_mi := false
func _bitir() -> void:
	if _bitti_mi:
		return
	_bitti_mi = true
	_bitiyor = true
	bitti.emit()
	if sonraki_sahne != "":
		get_tree().change_scene_to_file(sonraki_sahne)
