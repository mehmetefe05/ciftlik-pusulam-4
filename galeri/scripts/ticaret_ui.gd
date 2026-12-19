class_name TicaretUI
extends Control
## Alım satım arayüzü: yan panelde konuşma ve seçenekler, ortada masa üstü pencereleri
## (kasadan ödeme, para sayma makinesi, sözleşme ve imza, fiyat kartı).
## Bütün adımlar "await" ile beklenir: bekleyen alanı hangi cevabın beklendiğini söyler,
## düğmeler ve testler cevapla() ile cevap verir.

signal cevap(deger: Variant)
signal konustu

const PARA_DOKU := {100: "res://tex/ui/para_100.png", 500: "res://tex/ui/para_500.png"}

var son_secenekler: Array = []
var bekleyen := ""          # "", "soru", "pazarlik", "odeme", "sayma", "imza", "fiyat", "liste", "incele"
var yan: PanelContainer
var yan_kutu: VBoxContainer
var orta: PanelContainer
var orta_kutu: VBoxContainer
var alt_panel: PanelContainer
var alt_kutu: VBoxContainer
var para_masa: ParaMasa
var bildirim: PanelContainer
var bildirim_kutu: VBoxContainer
var alt_dugmeler: HBoxContainer
var araclarim_dugme: Button
var hizli_dugme: Button
var gun_dugme: Button
var itibar_etiket: Label
# adım içi durum (testler okuyabilsin)
var teklif := 0
var imza_alani: ImzaAlani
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
	alt_dugmeler.add_theme_constant_override("separation", 12)
	Arayuz.yerlestir(alt_dugmeler, Control.PRESET_BOTTOM_LEFT, Vector2(26, -150), Vector2(420, 124))
	add_child(alt_dugmeler)
	araclarim_dugme = Arayuz.kart_dugme("araclar", "Araçlarım")
	alt_dugmeler.add_child(araclarim_dugme)
	hizli_dugme = Arayuz.kart_dugme("bekle", "Müşteri bekle", Vector2(160, 124))
	hizli_dugme.toggle_mode = true
	alt_dugmeler.add_child(hizli_dugme)
	gun_dugme = Arayuz.kart_dugme("gun", "Günü bitir")
	gun_dugme.visible = false
	alt_dugmeler.add_child(gun_dugme)

	# masa üstü para işlemleri için alt panel (3B para masada, bu panel yalnız bilgi ve düğmeler)
	alt_panel = PanelContainer.new()
	alt_panel.add_theme_stylebox_override("panel", Arayuz.kutu(Color(0.08, 0.1, 0.14, 0.9), 24))
	Arayuz.yerlestir(alt_panel, Control.PRESET_CENTER_BOTTOM, Vector2(-640, -250), Vector2(1280, 224))
	alt_panel.visible = false
	add_child(alt_panel)
	alt_kutu = VBoxContainer.new()
	alt_kutu.add_theme_constant_override("separation", 10)
	alt_panel.add_child(alt_kutu)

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
	alt_panel.visible = false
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
	konustu.emit()
	bekleyen = "soru"
	var c: Variant = await cevap
	return c


## Göz kontrolü (kamerayla): oyuncu arabanın etrafında döner; bulunanlar bu panele eklenir
## (incele_ekle). "bitti" ya da "vazgec" ile biter.
var _incele_liste: VBoxContainer
var _incele_tahmin: Label
var _incele_istenen := 0


func incele_paneli(baslik: String, bulunanlar: Array[String], tahmin: Vector2i, istenen: int) -> Variant:
	_temizle(yan_kutu)
	_baslik(yan_kutu, baslik, "Parmağını kaydırarak arabanın etrafında dön, iki parmakla yaklaş. Kusurları görünce parlar. " +
		"Motorun içini ve gizli kusurları göz kontrolü göstermez.")
	_incele_liste = VBoxContainer.new()
	yan_kutu.add_child(_incele_liste)
	for s in bulunanlar:
		incele_ekle(s)
	_incele_istenen = istenen
	_incele_tahmin = _yazi(yan_kutu, "", 30, Arayuz.VURGU)
	incele_tahmin(tahmin)
	_dugme(yan_kutu, "Kontrol bitti, pazarlığa geç", "bitti", Arayuz.YESIL)
	_dugme(yan_kutu, "İlgilenmiyorum", "vazgec")
	yan.visible = true
	bekleyen = "incele"
	var c: Variant = await cevap
	return c


func incele_ekle(satir: String) -> void:
	if is_instance_valid(_incele_liste):
		_yazi(_incele_liste, satir, 26, Color(1, 0.85, 0.6) if satir.begins_with("•") else Arayuz.ACIK)


func incele_tahmin(tahmin: Vector2i) -> void:
	if is_instance_valid(_incele_tahmin):
		_incele_tahmin.text = "Satıcının istediği: ₺ %s\nTahminin: ₺ %s – %s" % [Hud.binlik(_incele_istenen), Hud.binlik(tahmin.x),
			Hud.binlik(tahmin.y)]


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
	konustu.emit()
	bekleyen = "pazarlik"
	var c: Variant = await cevap
	return {"eylem": c, "fiyat": teklif}


func _teklif_yaz() -> void:
	if _teklif_etiket:
		_teklif_etiket.text = "₺ " + Hud.binlik(teklif)


# ------------------------------------------------------------------ kasadan ödeme (3B para masaya)
func odeme(tutar: int, kasadaki: int, kime: String) -> bool:
	_temizle(alt_kutu)
	yan.visible = false
	para_masa.odeme_kur()
	set_meta("odeme_tutar", tutar)
	set_meta("odeme_kasa", kasadaki)
	alt_kutu.add_child(Arayuz.etiket("%s ₺ %s ödeyeceksin. Kasadan al, masaya koy. Para üstü yok." % [kime, Hud.binlik(tutar)], 26,
		Color(0.85, 0.88, 0.92)))
	_odeme_etiket = Arayuz.etiket("", 38, Color.WHITE)
	alt_kutu.add_child(_odeme_etiket)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	alt_kutu.add_child(h)
	var secenek := [[1000, "+ 1.000'lik deste"], [100, "+ 100'lük"]]
	if tutar >= 10000:
		secenek.push_front([10000, "+ 10.000'lik paket"])
	for d in secenek:
		var b := Arayuz.dugme(d[1], 28)
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var deger: int = d[0]
		b.pressed.connect(func() -> void: para_koy(deger))
		h.add_child(b)
	var geri := _dugme(h, "Geri al", "geri")
	geri.pressed.connect(func() -> void:
		para_masa.geri_al()
		_odeme_yaz(tutar))
	_ver_dugme = _dugme(h, "Parayı ver", "ver", Arayuz.YESIL)
	_dugme(h, "Vazgeç", "vazgec")
	_odeme_yaz(tutar)
	alt_panel.visible = true
	while true:
		bekleyen = "odeme"
		var c: Variant = await cevap
		if c == "geri":
			continue
		if c == "vazgec":
			para_masa.geri_al()
			alt_panel.visible = false
			return false
		if c == "ver" and para_masa.masadaki == tutar:
			para_masa.it()
			alt_panel.visible = false
			return true
	return false


var masadaki: int:
	get:
		return para_masa.masadaki if para_masa else 0


func para_koy(deger: int) -> void:
	var tutar: int = get_meta("odeme_tutar", 0)
	var kasa: int = get_meta("odeme_kasa", 0)
	if para_masa.masadaki + deger > kasa:
		_odeme_etiket.text = "Kasada o kadar para yok!"
		return
	para_masa.ekle(deger)
	_odeme_yaz(tutar)


func _odeme_yaz(tutar: int) -> void:
	if _odeme_etiket == null:
		return
	var m := para_masa.masadaki
	var renk := Arayuz.YESIL if m == tutar else (Arayuz.KIRMIZI if m > tutar else Color.WHITE)
	_odeme_etiket.add_theme_color_override("font_color", renk)
	_odeme_etiket.text = "Masada: ₺ %s   /   Anlaşılan: ₺ %s" % [Hud.binlik(m), Hud.binlik(tutar)]
	if _ver_dugme:
		_ver_dugme.disabled = m != tutar


# ------------------------------------------------------------------ para sayma makinesi (3B)
## ogeler: [{"tur": "paket"/"deste"/"tek", "deger": int, "sahte": bool}] — her birini sürükleyip makineye koy.
## Dönüş: "tamam" ya da "eksik"
func say(ogeler: Array, anlasilan: int, kimden: String) -> String:
	_temizle(alt_kutu)
	yan.visible = false
	alt_kutu.add_child(Arayuz.etiket("%s parayı masaya koydu. Desteleri ve banknotları parmağınla makineye doğru sürükle, yaklaşınca makine kendisi alıp sayar." % kimden,
		26, Color(0.85, 0.88, 0.92)))
	_makine_etiket = Arayuz.etiket("", 38, Color.WHITE)
	alt_kutu.add_child(_makine_etiket)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	alt_kutu.add_child(h)
	var t := _dugme(h, "Tamam, eksiksiz", "tamam", Arayuz.YESIL)
	var e := _dugme(h, "Eksik var!", "eksik", Arayuz.KIRMIZI)
	t.disabled = true
	e.disabled = true
	var yaz := func(top: int, bitti: bool) -> void:
		_makine_etiket.text = "Makine: ₺ %s   /   Anlaşılan: ₺ %s" % [Hud.binlik(top), Hud.binlik(anlasilan)]
		t.disabled = not bitti
		e.disabled = not bitti
	para_masa.sayac_degisti.connect(yaz)
	para_masa.sayma_kur(ogeler)
	yaz.call(0, false)
	alt_panel.visible = true
	bekleyen = "sayma"
	var c: Variant = await cevap
	para_masa.sayac_degisti.disconnect(yaz)
	alt_panel.visible = false
	return str(c)


var makine: int:
	get:
		return para_masa.toplam if para_masa else 0


func hepsini_say() -> void:
	para_masa.hepsini_besle()


# ------------------------------------------------------------------ sözleşme ve imza (A4 kâğıt)
## s: {"no", "tarih", "satici", "alici", "arac": araç sözlüğü, "plaka", "sasi", "bedel", "galeri_satici": bool}
func imza(s: Dictionary) -> bool:
	_temizle(orta_kutu)
	yan.visible = false
	orta.visible = false
	var kok := Control.new()
	kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kok.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(kok)
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0.55)
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kok.add_child(perde)
	# A4 oranı (1 : 1,414): 1030 piksel yükseklik
	var H := 1030.0
	var W := H / 1.414
	var kagit := PanelContainer.new()
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(0.99, 0.985, 0.97)
	ks.shadow_color = Color(0, 0, 0, 0.45)
	ks.shadow_size = 18
	ks.content_margin_left = 44
	ks.content_margin_right = 44
	ks.content_margin_top = 34
	ks.content_margin_bottom = 28
	kagit.add_theme_stylebox_override("panel", ks)
	Arayuz.yerlestir(kagit, Control.PRESET_CENTER, Vector2(-W / 2 - 150, -H / 2), Vector2(W, H))
	kok.add_child(kagit)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	kagit.add_child(v)
	var KOY := Color(0.1, 0.11, 0.15)
	var GRI := Color(0.38, 0.4, 0.45)
	var yaz := func(metin: String, boy: int, renk: Color, orta_hiza := false) -> Label:
		var l := Label.new()
		l.text = metin
		l.add_theme_font_size_override("font_size", boy)
		l.add_theme_color_override("font_color", renk)
		l.add_theme_constant_override("outline_size", 0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if orta_hiza:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		return l
	var cizgi := func() -> void:
		var c := ColorRect.new()
		c.color = Color(0.2, 0.22, 0.28)
		c.custom_minimum_size = Vector2(0, 2)
		v.add_child(c)
	var a: Dictionary = s["arac"]
	yaz.call("KASABA OTO GALERİ", 20, GRI, true)
	yaz.call("ARAÇ SATIŞ SÖZLEŞMESİ", 40, KOY, true)
	yaz.call("No: %s     Tarih: %s     Yer: Kasaba" % [s["no"], s["tarih"]], 19, GRI, true)
	cizgi.call()
	yaz.call("1. TARAFLAR", 23, KOY)
	yaz.call("Satıcı: %s        Alıcı: %s" % [s["satici"], s["alici"]], 21, KOY)
	yaz.call("2. ARACIN BİLGİLERİ", 23, KOY)
	var tablo := GridContainer.new()
	tablo.columns = 4
	tablo.add_theme_constant_override("h_separation", 18)
	tablo.add_theme_constant_override("v_separation", 2)
	v.add_child(tablo)
	for kv in [["Marka / Model", a["ad"]], ["Model yılı", str(a["yil"])], ["Plaka", s["plaka"]], ["Kilometre", Hud.binlik(a["km"]) + " km"],
			["Renk", TicaretUI.renk_adi(a["renk"])], ["Şasi no", s["sasi"]]]:
		for k2 in 2:
			var l := Label.new()
			l.text = kv[k2]
			l.add_theme_font_size_override("font_size", 20)
			l.add_theme_color_override("font_color", GRI if k2 == 0 else KOY)
			l.add_theme_constant_override("outline_size", 0)
			tablo.add_child(l)
	yaz.call("3. SATIŞ BEDELİ", 23, KOY)
	yaz.call("Satış bedeli ₺ %s (%s Türk lirası) olup imza anında peşin ödenmiş ve sayılarak teslim alınmıştır." %
		[Hud.binlik(s["bedel"]), TicaretUI.yaziyla(s["bedel"])], 20, KOY)
	yaz.call("4. ŞARTLAR", 23, KOY)
	yaz.call("a) Araç, alıcı tarafından görülmüş, beğenilmiş ve bulunduğu haliyle teslim edilmiştir.\n" +
		"b) Satıcı, araç üzerinde haciz, rehin ve benzeri bir kısıtlama olmadığını beyan eder.\n" +
		"c) Teslim tarihine kadarki trafik cezaları ve vergiler satıcıya, sonrakiler alıcıya aittir.\n" +
		"d) Ruhsat ve anahtarlar bu sözleşmeyle birlikte alıcıya teslim edilmiştir.\n" +
		"e) Taraflar sözleşmeyi okuyup kendi istekleriyle imzalamıştır.", 18, KOY)
	cizgi.call()
	# imza kutuları: karşı tarafın imzası hazır, galericinin kutusuna parmakla imza atılır
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	var galeri_sol: bool = s["galeri_satici"]
	imza_alani = ImzaAlani.new()
	imza_alani.kagit = true
	var karsi := ImzaAlani.new()
	karsi.kagit = true
	karsi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k2 in 2:
		var kv2 := VBoxContainer.new()
		kv2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kv2.add_theme_constant_override("separation", 2)
		h.add_child(kv2)
		var sol := k2 == 0
		var galerici := sol == galeri_sol
		var l := Label.new()
		l.text = ("SATICI" if sol else "ALICI") + "\n" + (s["satici"] if sol else s["alici"]) + ("  (sen)" if galerici else "")
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_color_override("font_color", KOY)
		l.add_theme_constant_override("outline_size", 0)
		kv2.add_child(l)
		var alan := imza_alani if galerici else karsi
		alan.custom_minimum_size = Vector2(0, 130)
		alan.size_flags_vertical = Control.SIZE_EXPAND_FILL
		kv2.add_child(alan)
	# yan düğmeler
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 14)
	Arayuz.yerlestir(dv, Control.PRESET_CENTER, Vector2(W / 2 - 110, -200), Vector2(330, 400))
	kok.add_child(dv)
	dv.add_child(Arayuz.etiket("Kendi kutuna\nparmağınla imza at", 26, Arayuz.VURGU))
	var tamam := _dugme(dv, "İmzala", "imzala", Arayuz.YESIL)
	tamam.disabled = true
	imza_alani.degisti.connect(func() -> void: tamam.disabled = not imza_alani.tamam())
	var sil := _dugme(dv, "Sil", "sil")
	sil.pressed.connect(func() -> void: imza_alani.temizle())
	_dugme(dv, "Vazgeç", "vazgec")
	await get_tree().process_frame
	karsi.otomatik_imza(randi())
	var sonuc := false
	while true:
		bekleyen = "imza"
		var c: Variant = await cevap
		if c == "sil":
			continue
		sonuc = c == "imzala" and imza_alani.tamam()
		break
	if sonuc:
		# galerinin kaşesi basılır
		imza_alani.kase = true
		imza_alani.queue_redraw()
		Ses.cal("para_deste", -2.0, 0.8)
		await get_tree().create_timer(0.7).timeout
	kok.queue_free()
	return sonuc


static func renk_adi(hex: String) -> String:
	var c := Color(hex)
	if c.s < 0.18:
		return "Beyaz" if c.v > 0.85 else ("Gümüş gri" if c.v > 0.55 else ("Füme" if c.v > 0.3 else "Siyah"))
	var h := c.h * 360.0
	if h < 18 or h > 340:
		return "Kırmızı" if c.v > 0.6 else "Bordo"
	if h < 45:
		return "Turuncu" if c.s > 0.6 else "Kahverengi"
	if h < 70:
		return "Bej" if c.s < 0.5 else "Sarı"
	if h < 170:
		return "Yeşil"
	if h < 250:
		return "Mavi" if c.v > 0.45 else "Lacivert"
	return "Mor"


## Sayıyı yazıyla yazar (sözleşme için): 4700 -> "dört bin yedi yüz"
static func yaziyla(n: int) -> String:
	if n == 0:
		return "sıfır"
	var birler := ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
	var onlar := ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]
	var uc := func(x: int) -> String:
		var p: Array[String] = []
		var y := x / 100
		if y > 0:
			p.append(("" if y == 1 else birler[y] + " ") + "yüz")
		var o := (x / 10) % 10
		if o > 0:
			p.append(onlar[o])
		if x % 10 > 0:
			p.append(birler[x % 10])
		return " ".join(p)
	var parca: Array[String] = []
	var milyon := n / 1000000
	var bin := (n / 1000) % 1000
	var kalan := n % 1000
	if milyon > 0:
		parca.append(uc.call(milyon) + " milyon")
	if bin > 0:
		parca.append(("" if bin == 1 else uc.call(bin) + " ") + "bin")
	if kalan > 0:
		parca.append(uc.call(kalan))
	return " ".join(parca)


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
