class_name TicaretUI
extends Control
## Alım satım arayüzü: yan panelde konuşma ve seçenekler, ortada masa üstü pencereleri
## (kasadan ödeme, para sayma makinesi, sözleşme ve imza, fiyat kartı).
## Bütün adımlar "await" ile beklenir: bekleyen alanı hangi cevabın beklendiğini söyler,
## düğmeler ve testler cevapla() ile cevap verir.

signal cevap(deger: Variant)

const PARA_DOKU := {100: "res://tex/ui/para_100.png", 500: "res://tex/ui/para_500.png"}

var son_secenekler: Array = []
var bekleyen := ""          # "", "soru", "pazarlik", "odeme", "sayma", "imza", "fiyat", "liste", "incele"
var yan: PanelContainer
var yan_kutu: VBoxContainer
var orta: PanelContainer
var orta_kutu: VBoxContainer
var bildirim: PanelContainer
var bildirim_kutu: VBoxContainer
var alt_dugmeler: HBoxContainer
var araclarim_dugme: Button
var hizli_dugme: Button
var gun_dugme: Button
var itibar_etiket: Label
# adım içi durum (testler okuyabilsin)
var teklif := 0
var masadaki := 0
var makine := 0
var imza_alani: ImzaAlani
var _sayma_ogeleri: Array = []
var _makine_etiket: Label
var _odeme_etiket: Label
var _ver_dugme: Button
var _teklif_etiket: Label
var _sinir := Vector2i(0, 1000000)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Arayuz.tema()

	yan = PanelContainer.new()
	yan.add_theme_stylebox_override("panel", Arayuz.kutu(Color(0.08, 0.1, 0.14, 0.9), 26))
	Arayuz.yerlestir(yan, Control.PRESET_RIGHT_WIDE, Vector2(-720, 150), Vector2(690, -170))
	yan.offset_bottom = -30
	yan.visible = false
	add_child(yan)
	var kay := ScrollContainer.new()
	kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	yan.add_child(kay)
	yan_kutu = VBoxContainer.new()
	yan_kutu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yan_kutu.add_theme_constant_override("separation", 14)
	kay.add_child(yan_kutu)

	orta = PanelContainer.new()
	orta.add_theme_stylebox_override("panel", Arayuz.kutu(Color(0.08, 0.1, 0.14, 0.94), 26))
	Arayuz.yerlestir(orta, Control.PRESET_CENTER, Vector2(-640, -430), Vector2(1280, 860))
	orta.visible = false
	add_child(orta)
	orta_kutu = VBoxContainer.new()
	orta_kutu.add_theme_constant_override("separation", 16)
	orta.add_child(orta_kutu)

	bildirim = PanelContainer.new()
	bildirim.add_theme_stylebox_override("panel", Arayuz.kutu(Color(0.1, 0.14, 0.2, 0.95), 24, 3, Arayuz.VURGU))
	Arayuz.yerlestir(bildirim, Control.PRESET_CENTER_TOP, Vector2(-520, 150), Vector2(1040, 0))
	bildirim.visible = false
	add_child(bildirim)
	bildirim_kutu = VBoxContainer.new()
	bildirim_kutu.add_theme_constant_override("separation", 14)
	bildirim.add_child(bildirim_kutu)

	alt_dugmeler = HBoxContainer.new()
	alt_dugmeler.add_theme_constant_override("separation", 16)
	Arayuz.yerlestir(alt_dugmeler, Control.PRESET_BOTTOM_LEFT, Vector2(30, -130), Vector2(1000, 96))
	add_child(alt_dugmeler)
	araclarim_dugme = Arayuz.dugme("Araçlarım", 32)
	araclarim_dugme.custom_minimum_size = Vector2(240, 96)
	alt_dugmeler.add_child(araclarim_dugme)
	hizli_dugme = Arayuz.dugme("⏩ Müşteri bekle", 32)
	hizli_dugme.toggle_mode = true
	hizli_dugme.custom_minimum_size = Vector2(320, 96)
	hizli_dugme.add_theme_color_override("font_pressed_color", Arayuz.KOYU)
	alt_dugmeler.add_child(hizli_dugme)
	gun_dugme = Arayuz.dugme("Günü bitir", 32)
	gun_dugme.custom_minimum_size = Vector2(260, 96)
	gun_dugme.visible = false
	alt_dugmeler.add_child(gun_dugme)

	itibar_etiket = Arayuz.etiket("İtibar: 50", 28)
	Arayuz.yerlestir(itibar_etiket, Control.PRESET_TOP_LEFT, Vector2(130, 196), Vector2(400, 40))
	add_child(itibar_etiket)


# ------------------------------------------------------------------ ortak
func cevapla(deger: Variant) -> void:
	if bekleyen == "":
		return
	bekleyen = ""
	Ses.cal("tik", -8.0)
	cevap.emit(deger)


func kapat() -> void:
	yan.visible = false
	orta.visible = false
	bildirim.visible = false
	bekleyen = ""


func _temizle(k: Container) -> void:
	for c in k.get_children():
		k.remove_child(c)
		c.queue_free()


func _yazi(k: Container, metin: String, boyut := 28, renk := Arayuz.ACIK) -> Label:
	var l := Arayuz.etiket(metin, boyut, renk)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	k.add_child(l)
	return l


func _dugme(k: Container, metin: String, deger: Variant, renk := Color(0, 0, 0, 0), boyut := 30) -> Button:
	var b := Arayuz.dugme(metin, boyut)
	b.custom_minimum_size = Vector2(0, 84)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if renk.a > 0:
		b.add_theme_stylebox_override("normal", Arayuz.kutu(renk, 18))
		b.add_theme_stylebox_override("hover", Arayuz.kutu(renk.lightened(0.1), 18))
	b.pressed.connect(func() -> void: cevapla(deger))
	k.add_child(b)
	return b


func _baslik(k: Container, baslik: String, alt := "") -> void:
	k.add_child(Arayuz.etiket(baslik, 38, Arayuz.VURGU))
	if alt != "":
		_yazi(k, alt, 26, Color(0.8, 0.84, 0.9))


# ------------------------------------------------------------------ bildirim (müşteri geldi)
func bildir(metin: String, secenekler: Array) -> Variant:
	_temizle(bildirim_kutu)
	var l := _yazi(bildirim_kutu, metin, 32)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(980, 0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	bildirim_kutu.add_child(h)
	for i in secenekler.size():
		_dugme(h, secenekler[i], secenekler[i], Arayuz.YESIL if i == 0 else Color(0, 0, 0, 0))
	bildirim.visible = true
	bekleyen = "bildirim"
	Ses.cal("kapi", -6.0, 1.4)
	var c: Variant = await cevap
	bildirim.visible = false
	return c


# ------------------------------------------------------------------ yan panel: konuşma ve seçenek
func soru(baslik: String, metin: String, secenekler: Array, alt := "", ek := "") -> Variant:
	_temizle(yan_kutu)
	_baslik(yan_kutu, baslik, alt)
	_yazi(yan_kutu, metin, 30)
	if ek != "":
		_yazi(yan_kutu, ek, 26, Color(0.85, 0.9, 0.82))
	son_secenekler = []
	for i in secenekler.size():
		var s: Variant = secenekler[i]
		son_secenekler.append(s[1] if s is Array else s)
		if s is Array:
			_dugme(yan_kutu, s[0], s[1], s[2] if s.size() > 2 else Color(0, 0, 0, 0))
		else:
			_dugme(yan_kutu, str(s), s)
	yan.visible = true
	bekleyen = "soru"
	var c: Variant = await cevap
	return c


## Göz kontrolü: parça düğmeleri ve bulunanlar listesi. Her basışta "parca" adı döner, "bitti" ile biter.
func incele_paneli(baslik: String, bulunanlar: Array[String], tahmin: Vector2i, istenen: int, incelenen: Array) -> Variant:
	_temizle(yan_kutu)
	_baslik(yan_kutu, baslik, "Parçaya dokun, yakından bak. Motorun içini ve gizli kusurları göz kontrolü göstermez.")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	yan_kutu.add_child(g)
	for p in AracVeri.PARCALAR:
		var b := _dugme(g, ("✓ " if incelenen.has(p) else "") + AracVeri.PARCA_ADI[p], p, Color(0, 0, 0, 0), 28)
		b.custom_minimum_size = Vector2(300, 78)
	for s in bulunanlar:
		_yazi(yan_kutu, s, 26, Color(1, 0.85, 0.6) if s.begins_with("•") else Arayuz.ACIK)
	_yazi(yan_kutu, "Satıcının istediği: ₺ %s\nTahminin: ₺ %s – %s" % [Hud.binlik(istenen), Hud.binlik(tahmin.x), Hud.binlik(tahmin.y)], 30,
		Arayuz.VURGU)
	_dugme(yan_kutu, "Kontrol bitti, pazarlığa geç", "bitti", Arayuz.YESIL)
	_dugme(yan_kutu, "İlgilenmiyorum", "vazgec")
	yan.visible = true
	bekleyen = "incele"
	var c: Variant = await cevap
	return c


## Pazarlık: karşı tarafın fiyatı ve bizim teklifimiz (adımlarla). sonuç: {"eylem": "teklif"/"kabul"/"vazgec", "fiyat": int}
func pazarlik(baslik: String, konusma: String, onlarin: int, bizim: int, sinir: Vector2i, alis_mi: bool, sabir: float,
		ek_secenek := "") -> Dictionary:
	_temizle(yan_kutu)
	_baslik(yan_kutu, baslik)
	_yazi(yan_kutu, "“%s”" % konusma, 30)
	var ruh := ProgressBar.new()
	ruh.max_value = 1.0
	ruh.value = sabir
	ruh.show_percentage = false
	ruh.custom_minimum_size = Vector2(0, 22)
	var dolu := StyleBoxFlat.new()
	dolu.bg_color = Arayuz.YESIL.lerp(Arayuz.KIRMIZI, 1.0 - sabir)
	dolu.set_corner_radius_all(8)
	ruh.add_theme_stylebox_override("fill", dolu)
	var bos := StyleBoxFlat.new()
	bos.bg_color = Color(1, 1, 1, 0.12)
	bos.set_corner_radius_all(8)
	ruh.add_theme_stylebox_override("background", bos)
	yan_kutu.add_child(Arayuz.etiket("Sabrı", 22, Color(0.75, 0.78, 0.84)))
	yan_kutu.add_child(ruh)
	_yazi(yan_kutu, ("Satıcının istediği: ₺ %s" if alis_mi else "Müşterinin teklifi: ₺ %s") % Hud.binlik(onlarin), 32, Arayuz.VURGU)
	_sinir = sinir
	teklif = clampi(bizim, sinir.x, sinir.y)
	_teklif_etiket = Arayuz.etiket("", 52, Color.WHITE)
	_teklif_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yan_kutu.add_child(Arayuz.etiket("Senin teklifin" if alis_mi else "Senin istediğin", 24, Color(0.75, 0.78, 0.84)))
	yan_kutu.add_child(_teklif_etiket)
	_teklif_yaz()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	yan_kutu.add_child(h)
	for d in [-1000, -100, 100, 1000]:
		var b := Arayuz.dugme(("+" if d > 0 else "−") + Hud.binlik(absi(d)), 28)
		b.custom_minimum_size = Vector2(0, 80)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			teklif = clampi(teklif + d, _sinir.x, _sinir.y)
			_teklif_yaz())
		h.add_child(b)
	_dugme(yan_kutu, "Teklif ver" if alis_mi else "Bu fiyatı söyle", "teklif", Color(0.2, 0.42, 0.7, 0.95))
	_dugme(yan_kutu, ("Kabul et: ₺ %s" % Hud.binlik(onlarin)), "kabul", Arayuz.YESIL)
	if ek_secenek != "":
		_dugme(yan_kutu, ek_secenek, "ek")
	_dugme(yan_kutu, "Vazgeç", "vazgec")
	yan.visible = true
	bekleyen = "pazarlik"
	var c: Variant = await cevap
	return {"eylem": c, "fiyat": teklif}


func _teklif_yaz() -> void:
	if _teklif_etiket:
		_teklif_etiket.text = "₺ " + Hud.binlik(teklif)


# ------------------------------------------------------------------ kasadan ödeme
func odeme(tutar: int, kasadaki: int, kime: String) -> bool:
	_temizle(orta_kutu)
	_baslik(orta_kutu, "Kasadan ödeme", "%s ₺ %s ödeyeceksin. Para üstü yok: tam tutarı masaya koy." % [kime, Hud.binlik(tutar)])
	masadaki = 0
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	orta_kutu.add_child(h)
	for d in [[1000, "1.000'lik deste\n(10 x 100)"], [500, "500'lük"], [100, "100'lük"]]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		h.add_child(v)
		var b := TextureButton.new()
		b.texture_normal = load(PARA_DOKU[100 if d[0] == 1000 else d[0]])
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(300, 150)
		var deger: int = d[0]
		b.pressed.connect(func() -> void: para_koy(deger))
		if d[0] == 1000:
			# deste: üst üste birkaç banknot görünümü
			for k in 3:
				var g := TextureRect.new()
				g.texture = b.texture_normal
				g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				g.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				g.position = Vector2(-6 * k, 6 * k)
				g.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(g)
		v.add_child(b)
		var l := Arayuz.etiket(d[1], 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	_odeme_etiket = Arayuz.etiket("", 44, Color.WHITE)
	_odeme_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orta_kutu.add_child(_odeme_etiket)
	var kasa := Arayuz.etiket("Kasadaki para: ₺ %s" % Hud.binlik(kasadaki), 26, Color(0.75, 0.8, 0.86))
	kasa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	orta_kutu.add_child(kasa)
	var h2 := HBoxContainer.new()
	h2.add_theme_constant_override("separation", 16)
	orta_kutu.add_child(h2)
	var geri := _dugme(h2, "Masadakini geri al", "geri")
	geri.pressed.connect(func() -> void:
		masadaki = 0
		_odeme_yaz(tutar))
	_ver_dugme = _dugme(h2, "Parayı ver", "ver", Arayuz.YESIL)
	_dugme(h2, "Vazgeç", "vazgec")
	yan.visible = false
	set_meta("odeme_tutar", tutar)
	set_meta("odeme_kasa", kasadaki)
	_odeme_yaz(tutar)
	orta.visible = true
	while true:
		bekleyen = "odeme"
		var c: Variant = await cevap
		if c == "geri":
			continue
		if c == "vazgec":
			orta.visible = false
			return false
		if c == "ver" and masadaki == tutar:
			orta.visible = false
			return true
	return false


func para_koy(deger: int) -> void:
	var tutar: int = get_meta("odeme_tutar", 0)
	var kasa: int = get_meta("odeme_kasa", 0)
	if masadaki + deger > kasa:
		_odeme_etiket.text = "Kasada o kadar para yok!"
		return
	masadaki += deger
	Ses.cal("tik", -12.0, 1.3)
	_odeme_yaz(tutar)


func _odeme_yaz(tutar: int) -> void:
	if _odeme_etiket == null:
		return
	var renk := Arayuz.YESIL if masadaki == tutar else (Arayuz.KIRMIZI if masadaki > tutar else Color.WHITE)
	_odeme_etiket.add_theme_color_override("font_color", renk)
	_odeme_etiket.text = "Masada: ₺ %s  /  Anlaşılan: ₺ %s" % [Hud.binlik(masadaki), Hud.binlik(tutar)]
	if _ver_dugme:
		_ver_dugme.disabled = masadaki != tutar


# ------------------------------------------------------------------ para sayma makinesi
## ogeler: [{"tur": "deste"/"tek", "deger": int, "sahte": bool}] — her birine dokunup makineye koy.
## Dönüş: "tamam" ya da "eksik"
func say(ogeler: Array, anlasilan: int, kimden: String) -> String:
	_temizle(orta_kutu)
	_baslik(orta_kutu, "Para sayma", "%s parayı masaya bıraktı. Her desteye ya da banknota dokun, makine saysın." % kimden)
	makine = 0
	_sayma_ogeleri = ogeler.duplicate(true)
	var akis := HFlowContainer.new()
	akis.add_theme_constant_override("h_separation", 10)
	akis.add_theme_constant_override("v_separation", 10)
	akis.custom_minimum_size = Vector2(1200, 330)
	orta_kutu.add_child(akis)
	for i in _sayma_ogeleri.size():
		var o: Dictionary = _sayma_ogeleri[i]
		var b := TextureButton.new()
		b.texture_normal = load(PARA_DOKU[500 if int(o["deger"]) == 500 else 100])
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(170, 85) if o["tur"] == "tek" else Vector2(210, 105)
		if o["tur"] == "deste":
			var l := Arayuz.etiket("x10", 28, Arayuz.KOYU)
			l.add_theme_constant_override("outline_size", 0)
			l.position = Vector2(120, 60)
			b.add_child(l)
		var idx := i
		b.pressed.connect(func() -> void: makineye_koy(idx, b))
		akis.add_child(b)
	var mk := PanelContainer.new()
	mk.add_theme_stylebox_override("panel", Arayuz.kutu(Color(0.06, 0.14, 0.1), 14, 4, Color(0.6, 0.62, 0.6)))
	orta_kutu.add_child(mk)
	_makine_etiket = Arayuz.etiket("0", 64, Color(0.45, 1.0, 0.6))
	_makine_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mk.add_child(_makine_etiket)
	_yazi(orta_kutu, "Anlaşılan tutar: ₺ %s" % Hud.binlik(anlasilan), 30, Arayuz.VURGU).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	orta_kutu.add_child(h)
	var t := _dugme(h, "Tamam, eksiksiz", "tamam", Arayuz.YESIL)
	var e := _dugme(h, "Eksik var!", "eksik", Arayuz.KIRMIZI)
	t.disabled = true
	e.disabled = true
	yan.visible = false
	set_meta("sayma_dugmeler", [t, e])
	orta.visible = true
	bekleyen = "sayma"
	var c: Variant = await cevap
	orta.visible = false
	return str(c)


func makineye_koy(i: int, b: Control = null) -> void:
	if i < 0 or i >= _sayma_ogeleri.size():
		return
	var o: Dictionary = _sayma_ogeleri[i]
	if o.get("sayildi", false):
		return
	o["sayildi"] = true
	if b:
		b.modulate.a = 0.25
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if o.get("sahte", false):
		Ses.cal("carpma", -14.0, 2.0)
		_makine_etiket.text = "SAHTE! %s" % Hud.binlik(makine)
		_makine_etiket.add_theme_color_override("font_color", Color(1, 0.4, 0.35))
	else:
		makine += int(o["deger"]) * (10 if o["tur"] == "deste" else 1)
		Ses.cal("tik", -14.0, 1.6)
		_makine_etiket.text = Hud.binlik(makine)
		_makine_etiket.add_theme_color_override("font_color", Color(0.45, 1.0, 0.6))
	var hepsi := true
	for x: Dictionary in _sayma_ogeleri:
		if not x.get("sayildi", false):
			hepsi = false
	if hepsi:
		for d: Button in get_meta("sayma_dugmeler", []):
			d.disabled = false


func hepsini_say() -> void:
	for i in _sayma_ogeleri.size():
		makineye_koy(i)


# ------------------------------------------------------------------ sözleşme ve imza
func imza(baslik: String, satirlar: Array[String]) -> bool:
	_temizle(orta_kutu)
	_baslik(orta_kutu, baslik)
	var kagit := PanelContainer.new()
	kagit.add_theme_stylebox_override("panel", Arayuz.kutu(Color(0.98, 0.97, 0.93), 10))
	orta_kutu.add_child(kagit)
	var kv := VBoxContainer.new()
	kv.add_theme_constant_override("separation", 6)
	kagit.add_child(kv)
	for s in satirlar:
		var l := Arayuz.etiket(s, 28, Color(0.12, 0.14, 0.2))
		l.add_theme_constant_override("outline_size", 0)
		kv.add_child(l)
	imza_alani = ImzaAlani.new()
	imza_alani.custom_minimum_size = Vector2(1200, 230)
	orta_kutu.add_child(imza_alani)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	orta_kutu.add_child(h)
	var sil := _dugme(h, "Sil", "sil")
	sil.pressed.connect(func() -> void: imza_alani.temizle())
	var tamam := _dugme(h, "İmzala", "imzala", Arayuz.YESIL)
	tamam.disabled = true
	imza_alani.degisti.connect(func() -> void: tamam.disabled = not imza_alani.tamam())
	_dugme(h, "Vazgeç", "vazgec")
	yan.visible = false
	orta.visible = true
	while true:
		bekleyen = "imza"
		var c: Variant = await cevap
		if c == "sil":
			continue
		orta.visible = false
		return c == "imzala" and imza_alani.tamam()
	return false


# ------------------------------------------------------------------ fiyat kartı ve araç listesi
func fiyat_belirle(a: Dictionary, tahmin: Vector2i) -> int:
	_temizle(yan_kutu)
	_baslik(yan_kutu, "Fiyat kartı", AracVeri.kisa(a))
	_yazi(yan_kutu, "Alış fiyatın: ₺ %s\nPiyasa tahminin: ₺ %s – %s" % [Hud.binlik(a["alis"]), Hud.binlik(tahmin.x), Hud.binlik(tahmin.y)], 28)
	_yazi(yan_kutu, "Yüksek fiyat daha çok kâr, ama müşteri daha seyrek gelir.", 24, Color(0.8, 0.84, 0.9))
	teklif = int(a["ilan"]) if int(a["ilan"]) > 0 else AracVeri.yuvarla(tahmin.y * 1.05, 100)
	_sinir = Vector2i(100, 999900)
	_teklif_etiket = Arayuz.etiket("", 56, Color.WHITE)
	_teklif_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yan_kutu.add_child(_teklif_etiket)
	_teklif_yaz()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	yan_kutu.add_child(h)
	for d in [-1000, -100, 100, 1000]:
		var b := Arayuz.dugme(("+" if d > 0 else "−") + Hud.binlik(absi(d)), 28)
		b.custom_minimum_size = Vector2(0, 80)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			teklif = clampi(teklif + d, _sinir.x, _sinir.y)
			_teklif_yaz())
		h.add_child(b)
	_dugme(yan_kutu, "Kartı arabaya as", "tamam", Arayuz.YESIL)
	yan.visible = true
	bekleyen = "fiyat"
	await cevap
	yan.visible = false
	return teklif


func liste(araclar: Array) -> Variant:
	_temizle(yan_kutu)
	_baslik(yan_kutu, "Araçlarım", "Sahadaki araçlar. Fiyat kartını değiştirebilir ya da aracı yıkatabilirsin.")
	if araclar.is_empty():
		_yazi(yan_kutu, "Sahada araç yok. Satıcı gelince araç alabilirsin.", 28)
	for i in araclar.size():
		var a: Dictionary = araclar[i]
		_yazi(yan_kutu, "%s\nAlış ₺ %s • Kart ₺ %s" % [AracVeri.kisa(a), Hud.binlik(a["alis"]), Hud.binlik(a["ilan"])], 26)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		yan_kutu.add_child(h)
		_dugme(h, "Fiyatı değiştir", ["fiyat", i], Color(0, 0, 0, 0), 26)
		_dugme(h, "Yıka (₺ 50)", ["yika", i], Color(0, 0, 0, 0), 26)
	_dugme(yan_kutu, "Kapat", "kapat")
	yan.visible = true
	bekleyen = "liste"
	var c: Variant = await cevap
	yan.visible = false
	return c
