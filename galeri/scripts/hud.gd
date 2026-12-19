class_name Hud
extends CanvasLayer
## Ekran üstü bilgiler: para, gün ve saat, mini harita, hız göstergesi, bağlama göre
## çıkan eylem düğmesi, ayarlar paneli, FPS ve geçiş karartması.

signal eylem
signal galeri_gorunum(i: int)
signal arabaya_bin
signal perf_testi

var para_etiket: Label
var saat_etiket: Label
var hiz_etiket: Label
var fps_etiket: Label
var eylem_dugme: Button
var harita: MiniHarita
var kontroller: Kontroller
var karartma: ColorRect
var mesaj_etiket: Label
var surus_kok: Control
var galeri_kok: Control
var galeri_baslik: Label
var gorunum_etiket: Label
var ayar_panel: PanelContainer
var _gezinme: Array[Control] = []
var gorunum_dugmeleri: Array[Button] = []
var _mesaj_sure := 0.0
var _fps_zaman := 0.0


func _ready() -> void:
	layer = 5
	var kok := Control.new()
	kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.theme = Arayuz.tema()
	add_child(kok)

	# --- sürüş arayüzü
	surus_kok = Control.new()
	surus_kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surus_kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(surus_kok)
	kontroller = Kontroller.new()
	surus_kok.add_child(kontroller)

	harita = MiniHarita.new()
	Arayuz.yerlestir(harita, Control.PRESET_TOP_RIGHT, Vector2(-330, 26))
	surus_kok.add_child(harita)

	hiz_etiket = Arayuz.etiket("0", 64)
	hiz_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Arayuz.yerlestir(hiz_etiket, Control.PRESET_CENTER_BOTTOM, Vector2(-150, -150), Vector2(300, 80))
	surus_kok.add_child(hiz_etiket)
	var birim := Arayuz.etiket("km/s", 24)
	birim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Arayuz.yerlestir(birim, Control.PRESET_CENTER_BOTTOM, Vector2(-150, -78), Vector2(300, 30))
	surus_kok.add_child(birim)

	eylem_dugme = Arayuz.dugme("Park et ve galeriye gir", 34)
	eylem_dugme.add_theme_stylebox_override("normal", Arayuz.kutu(Color(0.18, 0.62, 0.36, 0.95), 24))
	eylem_dugme.add_theme_stylebox_override("hover", Arayuz.kutu(Color(0.22, 0.7, 0.42, 0.95), 24))
	Arayuz.yerlestir(eylem_dugme, Control.PRESET_CENTER_BOTTOM, Vector2(-260, -300))
	eylem_dugme.custom_minimum_size = Vector2(520, 96)
	eylem_dugme.visible = false
	eylem_dugme.pressed.connect(func() -> void: eylem.emit())
	surus_kok.add_child(eylem_dugme)

	# --- üst bilgi paneli
	var ust := PanelContainer.new()
	ust.position = Vector2(26, 26)
	kok.add_child(ust)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	ust.add_child(v)
	para_etiket = Arayuz.etiket("₺ 5.000", 38, Arayuz.VURGU)
	saat_etiket = Arayuz.etiket("Gün 1 • 08:00", 28)
	v.add_child(para_etiket)
	v.add_child(saat_etiket)

	var ayar := Arayuz.dugme("⚙", 40)
	ayar.custom_minimum_size = Vector2(84, 84)
	ayar.position = Vector2(26, 170)
	ayar.pressed.connect(_ayarlari_ac)
	kok.add_child(ayar)

	fps_etiket = Arayuz.etiket("", 24)
	fps_etiket.position = Vector2(130, 190)
	kok.add_child(fps_etiket)

	mesaj_etiket = Arayuz.etiket("", 34)
	mesaj_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Arayuz.yerlestir(mesaj_etiket, Control.PRESET_CENTER_TOP, Vector2(-600, 150), Vector2(1200, 60))
	kok.add_child(mesaj_etiket)

	# --- galeri arayüzü (sabit kamera)
	galeri_kok = Control.new()
	galeri_kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	galeri_kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	galeri_kok.visible = false
	kok.add_child(galeri_kok)
	galeri_baslik = Arayuz.etiket("Galeri 1 • Toprak saha", 40, Arayuz.VURGU)
	galeri_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Arayuz.yerlestir(galeri_baslik, Control.PRESET_CENTER_TOP, Vector2(-500, 30), Vector2(1000, 50))
	galeri_kok.add_child(galeri_baslik)
	gorunum_etiket = Arayuz.etiket("Saha", 30)
	gorunum_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Arayuz.yerlestir(gorunum_etiket, Control.PRESET_CENTER_TOP, Vector2(-500, 84), Vector2(1000, 40))
	galeri_kok.add_child(gorunum_etiket)
	# görünüm düğmeleri: Mahalle Bakkalı'daki yan düğmeler gibi, ama ekranın altında
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	Arayuz.yerlestir(nav, Control.PRESET_CENTER_BOTTOM, Vector2(-282, -150), Vector2(564, 124))
	galeri_kok.add_child(nav)
	for k in 4:
		var b := Arayuz.kart_dugme(["saha", "giris", "ofis", "masa"][k], ["Saha", "Giriş", "Ofis", "Masa"][k])
		var idx := k
		b.pressed.connect(func() -> void: galeri_gorunum.emit(idx))
		nav.add_child(b)
		gorunum_dugmeleri.append(b)
	var bin := Arayuz.kart_dugme("bin", "Arabaya bin", Vector2(170, 124))
	Arayuz.kart_sec(bin, true, Color(0.18, 0.62, 0.36, 0.95))
	Arayuz.yerlestir(bin, Control.PRESET_BOTTOM_RIGHT, Vector2(-196, -150), Vector2(170, 124))
	bin.pressed.connect(func() -> void: arabaya_bin.emit())
	galeri_kok.add_child(bin)
	var bilgi := PanelContainer.new()
	bilgi.custom_minimum_size = Vector2(860, 0)
	galeri_kok.add_child(bilgi)
	var bl := Arayuz.etiket("Satıcı ve alıcılar gelince haber veririm. Beklemek için Müşteri bekle.", 26)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bilgi.add_child(bl)
	Arayuz.yerlestir(bilgi, Control.PRESET_CENTER_BOTTOM, Vector2(-430, -230))
	_gezinme = [nav, bin, bilgi, gorunum_etiket]

	_ayar_paneli_kur(kok)

	karartma = ColorRect.new()
	karartma.color = Color(0, 0, 0, 0)
	karartma.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	karartma.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(karartma)


func _ayar_paneli_kur(kok: Control) -> void:
	ayar_panel = PanelContainer.new()
	ayar_panel.custom_minimum_size = Vector2(820, 0)
	Arayuz.yerlestir(ayar_panel, Control.PRESET_CENTER, Vector2(-410, -330))
	ayar_panel.visible = false
	kok.add_child(ayar_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	ayar_panel.add_child(v)
	v.add_child(Arayuz.etiket("Ayarlar", 42, Arayuz.VURGU))
	v.add_child(_secenek("Sürüş kontrolü", ["Oklar", "Direksiyon"], 0 if Ayar.kontrol == "oklar" else 1,
		func(i: int) -> void: Ayar.kontrol = ["oklar", "direksiyon"][i]))
	v.add_child(_secenek("Grafik", ["Düşük", "Orta", "Yüksek"], Ayar.kalite, func(i: int) -> void: Ayar.kalite = i))
	v.add_child(_secenek("FPS göstergesi", ["Kapalı", "Açık"], 1 if Ayar.fps_goster else 0, func(i: int) -> void: Ayar.fps_goster = i == 1))
	v.add_child(_secenek("Ses", ["Kapalı", "Açık"], 1 if Ayar.ses_acik else 0, func(i: int) -> void: Ayar.ses_acik = i == 1))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	var perf := Arayuz.dugme("Performans testi", 30)
	perf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	perf.pressed.connect(func() -> void:
		ayar_panel.visible = false
		perf_testi.emit())
	var kapat := Arayuz.dugme("Kapat", 30)
	kapat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kapat.pressed.connect(func() -> void:
		ayar_panel.visible = false
		get_tree().paused = false)
	h.add_child(perf)
	h.add_child(kapat)
	v.add_child(h)


func _secenek(baslik: String, adlar: Array, secili: int, uygula: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := Arayuz.etiket(baslik, 30)
	l.custom_minimum_size = Vector2(280, 0)
	h.add_child(l)
	var grup := ButtonGroup.new()
	for i in adlar.size():
		var b := Arayuz.dugme(adlar[i], 28)
		b.toggle_mode = true
		b.button_group = grup
		b.button_pressed = i == secili
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_color_override("font_pressed_color", Arayuz.KOYU)
		b.pressed.connect(func() -> void:
			uygula.call(i)
			Ayar.kaydet())
		h.add_child(b)
	return h


func _ayarlari_ac() -> void:
	ayar_panel.visible = true
	kontroller.birak_hepsini()


func mesaj(metin: String, sure := 2.5) -> void:
	mesaj_etiket.text = metin
	_mesaj_sure = sure


func para_yaz(miktar: int) -> void:
	para_etiket.text = "₺ " + Hud.binlik(miktar)


static func binlik(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func saat_yaz(gun: int, dakika: float) -> void:
	var dk := int(dakika)
	saat_etiket.text = "Gün %d • %02d:%02d" % [gun, dk / 60, dk % 60]


## Görüşme sırasında galeri gezinme düğmelerini gizler.
func aktif_gorunum(i: int) -> void:
	for k in gorunum_dugmeleri.size():
		Arayuz.kart_sec(gorunum_dugmeleri[k], k == i)


func gezinme_goster(goster: bool) -> void:
	for c in _gezinme:
		c.visible = goster


func mod(galeri: bool) -> void:
	surus_kok.visible = not galeri
	galeri_kok.visible = galeri
	kontroller.birak_hepsini()


func karart(hedef: float, sure := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(karartma, "color:a", hedef, sure)
	await tw.finished


func _process(dt: float) -> void:
	if _mesaj_sure > 0.0:
		_mesaj_sure -= dt
		mesaj_etiket.modulate.a = clampf(_mesaj_sure * 2.0, 0.0, 1.0)
	_fps_zaman += dt
	if _fps_zaman > 0.5:
		_fps_zaman = 0.0
		fps_etiket.visible = Ayar.fps_goster
		if Ayar.fps_goster:
			fps_etiket.text = "%d FPS" % Engine.get_frames_per_second()
