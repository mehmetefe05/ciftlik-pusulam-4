class_name Tablet
extends CanvasLayer
## Dükkân tableti: sipariş, geliştirme, ürün çeşitleri, personel, veresiye defteri ve görevler.

static var SEKME := [["mahalle", "Mahalle", "rakip"], ["siparis", "Sipariş", "kamyon"], ["gelistir", "Geliştir", "yukselt"], ["urun", "Ürünler", "urun"], ["personel", "Personel", "kisi"], ["defter", "Veresiye", "defter"], ["gorev", "Görevler", "gorev"], ["gorunum", "Görünüm", "gorunum"], ["sube", "Şubeler", "sube"]]
const ZEMIN := Color("fbf3e2")
var main: Node
var acik := false
var sekme := "siparis"
var sepet := {}              # urun -> koli
var _kok: Control
var _ic: VBoxContainer
var _alt: HBoxContainer
var _kay: ScrollContainer
var _sek := {}
var _para: Label
var _say := {}
var _b_acil: Button
var _b_yarin: Button
var _toplam: Label


func _ready() -> void:
	layer = 3


func ac(s: String) -> void:
	if acik or main.hal in ["menu", "bitti"] or main.arayuz._perde():
		return
	if s != "":
		sekme = s
	elif Durum.gorev < Veri.GOREV.size() and Durum.gorev_bitti(Veri.GOREV[Durum.gorev]["id"]):
		sekme = "gorev"
	acik = true
	Ses.cal("al")
	_kur()
	_doldur()


func kapat() -> void:
	if not acik:
		return
	acik = false
	_kok.queue_free()
	_kok = null
	Durum.kaydet()


func _kur() -> void:
	_kok = ColorRect.new()
	(_kok as ColorRect).color = Color(.06, .04, .02, .55)
	_kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kok.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_kok)
	var e := get_viewport().get_visible_rect().size
	var gov := PanelContainer.new()
	var st := Arayuz.stil(Color("1c1d22"), 52, Color("3b3d46"), 4, 30)
	st.content_margin_top = 26
	st.content_margin_bottom = 26
	gov.add_theme_stylebox_override("panel", st)
	gov.size = Vector2(minf(1660, e.x - 90), minf(1010, e.y - 50))
	gov.position = (e - gov.size) / 2
	_kok.add_child(gov)
	var ek := PanelContainer.new()
	var es := Arayuz.stil(ZEMIN, 28, Color.TRANSPARENT, 0, 0)
	es.shadow_size = 0
	ek.add_theme_stylebox_override("panel", es)
	ek.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	gov.add_child(ek)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	ek.add_child(h)
	# sol menü
	var sol := PanelContainer.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color("4a3222")
	ss.set_content_margin_all(16)
	sol.add_theme_stylebox_override("panel", ss)
	sol.custom_minimum_size.x = 268
	h.add_child(sol)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	sol.add_child(sv)
	_sek.clear()
	for x: Array in SEKME:
		if x[0] == "defter" and Dukkan.market() and Durum.defter.is_empty():
			continue
		var b := Arayuz.dugme(x[1], 27, Color("4a3222"), func() -> void:
			sekme = x[0]
			_kay.scroll_vertical = 0
			_doldur(), x[2])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 72
		b.name = "sek_" + x[0]
		sv.add_child(b)
		_sek[x[0]] = b
	# sağ taraf
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	var ust := PanelContainer.new()
	var us := StyleBoxFlat.new()
	us.bg_color = Color("efe0c0")
	us.set_content_margin_all(14)
	us.content_margin_left = 30
	ust.add_theme_stylebox_override("panel", us)
	v.add_child(ust)
	var uh := HBoxContainer.new()
	uh.add_theme_constant_override("separation", 24)
	ust.add_child(uh)
	var bas := Arayuz.yazi("", 38, Arayuz.KIRMIZI, 900)
	bas.name = "baslik"
	bas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	uh.add_child(bas)
	_para = Arayuz.yazi("", 36, Arayuz.KOYU, 800)
	uh.add_child(_para)
	var k := Arayuz.dugme(Dil.t("Kapat"), 28, Arayuz.KIRMIZI, kapat)
	k.name = "tablet_kapat"
	uh.add_child(k)
	_kay = ScrollContainer.new()
	_kay.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kay.scroll_deadzone = 18
	v.add_child(_kay)
	var pay := MarginContainer.new()
	for y: String in ["left", "right", "top", "bottom"]:
		pay.add_theme_constant_override("margin_" + y, 24)
	pay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pay.mouse_filter = Control.MOUSE_FILTER_PASS
	_kay.add_child(pay)
	_ic = VBoxContainer.new()
	_ic.add_theme_constant_override("separation", 16)
	_ic.mouse_filter = Control.MOUSE_FILTER_PASS
	pay.add_child(_ic)
	var ap := PanelContainer.new()
	ap.add_theme_stylebox_override("panel", us)
	v.add_child(ap)
	_alt = HBoxContainer.new()
	_alt.add_theme_constant_override("separation", 18)
	ap.add_child(_alt)
	# açılış hareketi
	gov.pivot_offset = gov.size / 2
	gov.scale = Vector2.ONE * .9
	create_tween().tween_property(gov, "scale", Vector2.ONE, .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _temiz(n: Node) -> void:
	for c in n.get_children():
		c.hide()
		c.queue_free()


func _doldur() -> void:
	if not acik:
		return
	_temiz(_ic)
	_temiz(_alt)
	_say.clear()
	for k: String in _sek:
		var c := Arayuz.KIRMIZI if k == sekme else Color("4a3222")
		for d: String in ["normal", "hover"]:
			(_sek[k] as Button).add_theme_stylebox_override(d, Arayuz.stil(c, 20, c.lightened(.15), 2, 16))
	_para.text = Veri.tl(Durum.para)
	var bas: Label = _kok.find_child("baslik", true, false)
	bas.text = {"siparis": Dil.t("Toptancı siparişi"), "gelistir": Dil.t("Dükkânı geliştir"), "urun": Dil.t("Yeni ürün çeşitleri"), "personel": Dil.t("Personel"), "defter": Dil.t("Veresiye defteri"), "gorev": Dil.t("Görevler"), "mahalle": Dil.t("Mahalle ve rakip"), "gorunum": Dil.t("Dükkânın görünümü"), "sube": Dil.t("Şubeler")}[sekme]
	match sekme:
		"siparis":
			_siparis()
		"gelistir":
			_gelistir()
		"urun":
			_urunler()
		"personel":
			_personel()
		"defter":
			_defter()
		"gorev":
			_gorevler()
		"mahalle":
			_mahalle()
		"gorunum":
			_gorunum()
		"sube":
			_sube()
	(_alt.get_parent() as Control).visible = _alt.get_child_count() > 0


func _izgara() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", 14)
	g.mouse_filter = Control.MOUSE_FILTER_PASS
	_ic.add_child(g)
	return g


## Ortak kart: resim, iki satır yazı, sağda düğme yeri
func _kart(ust: Node, t: Texture2D, ad: String, alt_: String, soluk: bool = false, renk: Color = Color.WHITE) -> HBoxContainer:
	var p := PanelContainer.new()
	var s := Arayuz.stil(Color.WHITE if not soluk else Color("efe6d4"), 20, Color("e6d6b6"), 2, 16)
	s.shadow_size = 3
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	ust.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(h)
	var r := TextureRect.new()
	r.texture = t
	r.modulate = renk if not soluk else renk * Color(1, 1, 1, .55)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(78, 88)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(r)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var a := Arayuz.yazi(ad, 27, Arayuz.KOYU, 800)
	a.name = "ad"
	v.add_child(a)
	var b := Arayuz.yazi(alt_, 20, Arayuz.GRI.darkened(.25), 600)
	b.name = "alt"
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.x = 200
	v.add_child(b)
	return h


func _dgm(t: String, b: int, c: Color, f: Callable, ad: String, en: float = 0.0) -> Button:
	var d := Arayuz.dugme(t, b, c, f)
	d.mouse_filter = Control.MOUSE_FILTER_PASS
	d.name = ad
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.custom_minimum_size = Vector2(en, 70)
	return d


# ---------- sipariş
func _siparis() -> void:
	if Durum.yuvalar.all(func(y: Dictionary) -> bool: return y["urun"] == ""):
		return
	var g := _izgara()
	for u: String in Durum.urunler:
		var h := _kart(g, Gorsel.kucuk(u), Veri.URUN[u]["ad"], _stok(u))
		(h.find_child("alt", true, false) as Label).add_theme_color_override("font_color", Arayuz.KIRMIZI if Durum.toplam(u) <= 2 else Arayuz.GRI.darkened(.25))
		h.add_child(_dgm("–", 34, Color("6b4a34"), func() -> void: _kolu(u, -1), "eksi_" + u, 66))
		var l := Arayuz.yazi("0", 32, Arayuz.KOYU, 900)
		l.custom_minimum_size.x = 46
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
		_say[u] = l
		h.add_child(_dgm("+", 34, Arayuz.YESIL, func() -> void: _kolu(u, 1), "arti_" + u, 66))
	_alt.add_child(_dgm(Dil.t("Eksikleri doldur"), 26, Color("c98a12"), _oner, "oner", 250))
	_toplam = Arayuz.yazi("", 24, Arayuz.KOYU, 700)
	_toplam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toplam.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toplam.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_alt.add_child(_toplam)
	_b_yarin = _dgm("", 26, Arayuz.YESIL, func() -> void: _ver(false), "yarin", 290)
	_alt.add_child(_b_yarin)
	_b_acil = _dgm("", 26, Color("e0701a"), func() -> void: _ver(true), "acil", 290)
	if not Durum.gece:
		_alt.add_child(_b_acil)
	_sepet_yaz()


func _stok(u: String) -> String:
	var y := int(Durum.yolda.get(u, 0))
	return Dil.t("Rafta %d · Depoda %d%s\nKoli (%d adet) %s") % [Durum.rafta(u), int(Durum.depo.get(u, 0)), Dil.t(" · Yolda %d") % y if y > 0 else "", Veri.koli(u), Veri.tl(Veri.koli_fiyat(u, false))]


func _kolu(u: String, d: int) -> void:
	if d > 0:
		var dene := sepet.duplicate()
		dene[u] = int(dene.get(u, 0)) + d
		if not main.depoya_sigar(dene):
			main.arayuz.bildir(Dil.t("Depoda yer kalmadı (%d/%d koli).") % [main.depo_koli(sepet), Veri.depo_kapasite()], Arayuz.KIRMIZI)
			return
	sepet[u] = clampi(int(sepet.get(u, 0)) + d, 0, 9)
	if sepet[u] == 0:
		sepet.erase(u)
	_sepet_yaz()


func _oner() -> void:
	sepet.clear()
	var kal := Durum.para
	# önce en çok eksiği olanlar; para yetmezse durur
	var l := Durum.urunler.duplicate()
	l.sort_custom(func(a: String, b: String) -> bool: return float(Durum.toplam(a)) / Durum.hedef(a) < float(Durum.toplam(b)) / Durum.hedef(b))
	for tur in 3:
		for u: String in l:
			if int(sepet.get(u, 0)) < Durum.oneri(u, Durum.gece) and Veri.koli_fiyat(u, false) <= kal:
				# depoya sığmayan koli sepete girmez
				var dene := sepet.duplicate()
				dene[u] = int(dene.get(u, 0)) + 1
				if not main.depoya_sigar(dene):
					continue
				sepet[u] = int(sepet.get(u, 0)) + 1
				kal -= Veri.koli_fiyat(u, false)
	if sepet.is_empty() and main.depo_koli() >= Veri.depo_kapasite():
		main.arayuz.bildir(Dil.t("Depo dolu: önce koli dizip yer aç."), Arayuz.KIRMIZI)
	elif sepet.is_empty():
		main.arayuz.bildir(Dil.t("Eksik görünmüyor, raflar ve depo iyi durumda."))
	_sepet_yaz()


func tutar(hizli: bool) -> int:
	var t := 0
	for u: String in sepet:
		t += Veri.koli_fiyat(u, hizli) * int(sepet[u])
	return t


func _sepet_yaz() -> void:
	for u: String in _say:
		_say[u].text = str(int(sepet.get(u, 0)))
		_say[u].add_theme_color_override("font_color", Arayuz.YESIL if sepet.has(u) else Arayuz.GRI)
	var a := tutar(false)
	var b := tutar(true)
	_b_yarin.text = Dil.t("Yarın sabah · %s") % Veri.tl(a)
	_b_yarin.disabled = sepet.is_empty() or a > Durum.para
	_b_acil.text = Dil.t("Acil, 10 sn · %s") % Veri.tl(b)
	_b_acil.disabled = sepet.is_empty() or b > Durum.para
	_toplam.text = Dil.t("Paran yetmiyor") if a > Durum.para else Dil.t("Depo: %d/%d koli") % [main.depo_koli(sepet), Veri.depo_kapasite()]


func _ver(hizli: bool) -> void:
	if main.siparis(sepet, hizli):
		sepet.clear()
		_doldur()


# ---------- geliştirme
func _durum(k: String) -> String:
	var g: Dictionary = Veri.GELISTIRME[k]
	if Durum.gun_kilidi and Durum.gun < int(g.get("gun", 0)) and Durum.mekan != "market":
		return Dil.t("%d. günde açılır") % int(g["gun"])
	if g.has("sart"):
		var sa: String = g["sart"]
		if Veri.PERSONEL.has(sa) and not Durum.personel.has(sa):
			return Dil.t("Önce: %s'i işe al") % Veri.PERSONEL[sa]["ad"]
		if Veri.GELISTIRME.has(sa) and not Durum.sart_tamam(sa):
			return Dil.t("Önce: ") + str(Veri.GELISTIRME[sa]["ad"])
	if int(g.get("yildiz", 0)) > Durum.yildiz:
		return Dil.t("%d yıldız gerek (sende %d)") % [g["yildiz"], Durum.yildiz]
	return ""


func _gelistir() -> void:
	var g := _izgara()
	# markette bakkala ait yapılar (raf2, genişletme…) gizlenir; bakkalda marketinkiler
	var mk := Dukkan.market()
	var l := Veri.GELISTIRME.keys().filter(func(k: String) -> bool:
		if Veri.GELISTIRME[k].get("mekan", "") == "market":
			return mk
		return not (mk and k in ["raf2", "raf3", "raf4", "dolap1", "dolap2", "genislet"]))
	l.sort_custom(func(a: String, b: String) -> bool:
		var x := (2 if Durum.var_mi(a) else (1 if _durum(a) != "" else 0)) * 100000000 + int(Veri.GELISTIRME[a]["fiyat"])
		var y := (2 if Durum.var_mi(b) else (1 if _durum(b) != "" else 0)) * 100000000 + int(Veri.GELISTIRME[b]["fiyat"])
		return x < y)
	for k: String in l:
		var v: Dictionary = Veri.GELISTIRME[k]
		var kilit := _durum(k)
		var h := _kart(g, load(Dil.doku("ik_" + (v["ik"] if kilit == "" else "kilit"))), v["ad"], v["acik"] if kilit == "" else str(v["acik"]) + "\n" + kilit, kilit != "", Color("b3261e") if not Durum.var_mi(k) else Arayuz.YESIL)
		if Durum.var_mi(k):
			h.add_child(Arayuz.yazi(Dil.t("Alındı"), 24, Arayuz.YESIL, 800))
		else:
			var b := _dgm(Veri.tl(v["fiyat"]), 25, Arayuz.YESIL, func() -> void: _al(k), "al_" + k, 170)
			b.disabled = kilit != "" or Durum.para < int(v["fiyat"])
			h.add_child(b)


func _al(k: String) -> void:
	if main.gelistirme_al(k):
		_doldur()


# ---------- ürünler
func _urunler() -> void:
	var ac := Arayuz.yazi(Dil.t("Satış fiyatların: ucuz satarsan çok satar ve mahalle payın artar, pahalı satarsan kâr artar ama müşteri karşıya kayar. %%%d üstü fahiş sayılır, zabıta ceza yazar.") % Veri.FAHIS, 23, Arayuz.GRI.darkened(.3), 600)
	ac.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ac.custom_minimum_size.x = 300
	_ic.add_child(ac)
	_toplu()
	var fg := _izgara()
	_fiyat_kutu.clear()
	for u: String in Durum.urunler:
		var h := _kart(fg, Gorsel.kucuk(u), Veri.URUN[u]["ad"], "")
		_urun_alt_yaz(h, u)
		if klavyeli():
			_fiyat_kutusu(h, u)
		h.add_child(_dgm("–", 32, Color("6b4a34"), func() -> void: _fiyat(u, -5), "ucuz_" + u, 62))
		h.add_child(_dgm("+", 32, Arayuz.YESIL, func() -> void: _fiyat(u, 5), "pahali_" + u, 62))
	# Tab bir sonraki ürünün fiyat kutusuna geçer
	for i in _fiyat_kutu.size():
		var a := _fiyat_kutu[i]
		var b := _fiyat_kutu[(i + 1) % _fiyat_kutu.size()]
		a.focus_next = a.get_path_to(b)
		b.focus_previous = b.get_path_to(a)
	_ic.add_child(HSeparator.new())
	_ic.add_child(Arayuz.yazi(Dil.t("%d çeşit satıyorsun. Yeni çeşit için uygun raf ya da dolapta boş göz gerekir.") % Durum.urunler.size(), 24, Arayuz.GRI.darkened(.3), 600))
	var g := _izgara()
	var l := Veri.URUN.keys().filter(func(u: String) -> bool: return not Durum.urunler.has(u) and not Veri.URUN[u].get("ozel", false) and (Dukkan.market() or Veri.URUN[u].get("mekan", "") != "market"))
	l.sort_custom(func(a: String, b: String) -> bool: return (0 if Durum.bos_goz(a) >= 0 else 10000000) + int(Veri.URUN[a]["lisans"]) < (0 if Durum.bos_goz(b) >= 0 else 10000000) + int(Veri.URUN[b]["lisans"]))
	for u: String in l:
		var v: Dictionary = Veri.URUN[u]
		var yer := Durum.bos_goz(u) >= 0
		var h := _kart(g, Gorsel.kucuk(u), v["ad"], Dil.t("Alış %s · Satış %s%s") % [Veri.tl(Durum.alis(u)), Veri.tl(Durum.satis(u)), "" if yer else Dil.t("\nBoş göz yok: ") + {"raf": Dil.t("yeni raf al"), "dolap": Dil.t("dolap al"), "manav": Dil.t("manav genişletme al") if Durum.var_mi("manav") else Dil.t("manav tezgâhı al")}.get(v["yer"], "")], not yer)
		var b := _dgm(Veri.tl(v["lisans"]), 25, Arayuz.YESIL, func() -> void:
			if main.urun_al(u):
				_doldur(), "urun_" + u, 150)
		b.disabled = not yer or Durum.para < int(v["lisans"])
		h.add_child(b)


## Toplu fiyat: bir reyonu ya da bütün ürünleri birden değiştir
var toplu_yer := "hepsi"
static var TOPLU_AD := {"hepsi": "Hepsi", "raf": "Raflar", "dolap": "Dolaplar", "ekmek": "Ekmek", "manav": "Manav", "dondurucu": "Dondurucu"}


func _toplu_liste() -> Array:
	return Durum.urunler.filter(func(u: String) -> bool: return toplu_yer == "hepsi" or Veri.URUN[u]["yer"] == toplu_yer)


func _toplu() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Arayuz.stil(Color("f3e9d4"), 20, Color("e0cfa8"), 2, 14))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	_ic.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(Arayuz.yazi(Dil.t("Toplu fiyat değişikliği"), 26, Arayuz.KOYU, 800))
	var yerler := ["hepsi"]
	for u: String in Durum.urunler:
		var y: String = Veri.URUN[u]["yer"]
		if not y in yerler:
			yerler.append(y)
	if not toplu_yer in yerler:
		toplu_yer = "hepsi"
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(h)
	for y: String in yerler:
		var b := _dgm(TOPLU_AD[y], 22, Arayuz.KIRMIZI if y == toplu_yer else Color("9b8f84"), func() -> void:
			toplu_yer = y
			_yenile_kal(), "toplu_" + y, 0)
		b.custom_minimum_size.y = 58
		h.add_child(b)
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 10)
	a.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(a)
	var l := _toplu_liste()
	var ort := 0
	for u: String in l:
		ort += Durum.fiyat_yuzde(u)
	var bl := Arayuz.yazi(Dil.t("%d ürün · ortalama %%%d") % [l.size(), ort / maxi(1, l.size())], 22, Arayuz.GRI.darkened(.3), 700)
	bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.add_child(bl)
	a.add_child(_dgm("–%5", 26, Color("6b4a34"), func() -> void: _fiyat_ayarla(_toplu_liste(), -5), "toplu_ucuz", 120))
	a.add_child(_dgm("+%5", 26, Arayuz.YESIL, func() -> void: _fiyat_ayarla(_toplu_liste(), 5), "toplu_pahali", 120))
	a.add_child(_dgm(Dil.t("Normal"), 24, Color("3c4a5c"), func() -> void: _fiyat_ayarla(_toplu_liste(), 0), "toplu_normal", 140))


func _yenile_kal() -> void:
	var k := _kay.scroll_vertical
	_doldur()
	await get_tree().process_frame
	if acik:
		_kay.scroll_vertical = k


func _fiyat(u: String, d: int) -> void:
	_fiyat_ayarla([u], d)


func _urun_alt_yaz(h: Control, u: String) -> void:
	var f := Durum.fiyat_yuzde(u)
	var l := h.find_child("alt", true, false) as Label
	l.text = Dil.t("Alış %s · Satış %s (%%%d)%s") % [Veri.tl(Durum.alis(u)), Veri.tl(Durum.satis(u)), f, Dil.t(" · FAHİŞ") if f > Veri.FAHIS else ""]
	l.add_theme_color_override("font_color", Arayuz.YESIL if f < 100 else (Arayuz.KIRMIZI if f > 100 else Arayuz.GRI.darkened(.25)))


# ---------- PC: fiyatı klavyeyle para olarak yaz (telefon ve tablette görünmez)
static func klavyeli() -> bool:
	return OS.has_feature("pc_surum") or OS.get_environment("PC_DENE") != ""


var _fiyat_kutu: Array[LineEdit] = []


func _fiyat_kutusu(h: Control, u: String) -> void:
	var le := LineEdit.new()
	le.name = "fiyatgir_" + u
	le.text = Dil.sayi(Durum.satis(u))
	le.custom_minimum_size = Vector2(128, 56)
	le.add_theme_font_size_override("font_size", 24)
	le.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	le.select_all_on_focus = true
	le.max_length = 9
	le.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	le.tooltip_text = Dil.t("Satış fiyatını yaz, Enter ile onayla. Esc vazgeçer, Tab sonraki ürüne geçer.")
	le.focus_entered.connect(func() -> void: le.set_meta("eski", le.text))
	le.text_submitted.connect(func(t: String) -> void:
		fiyat_yaz(u, t, h, le)
		le.set_meta("eski", le.text))
	le.focus_exited.connect(func() -> void:
		if le.text != str(le.get_meta("eski", "")):
			fiyat_yaz(u, le.text, h, le))
	h.add_child(le)
	_fiyat_kutu.append(le)


## Yazılan fiyatı (para) en yakın yüzdeye çevirir; kayıtta yine yüzde tutulur.
## Boş ya da geçersiz yazı eski fiyata döner; %80-%140 dışı sınıra çekilir.
func fiyat_yaz(u: String, t: String, h: Control = null, le: LineEdit = null) -> void:
	var k := Dil.elle(t.strip_edges())
	var taban := float(Veri.URUN[u]["satis"]) * Durum.zam / 100.0
	if k > 0 and taban > 0.0:
		var ham := int(round(k * 100.0 / taban))
		var y := clampi(ham, 80, 140)
		if ham != y:
			main.arayuz.bildir(Dil.t("Fiyat %%%d ile %%%d arasında olabilir: %s oldu.") % [80, 140, Veri.tl(int(round(taban * y / 100.0 / 25.0)) * 25)], Arayuz.KIRMIZI)
		var o := Durum.fiyat_yuzde(u)
		if y != o:
			Durum.fiyat[u] = y
			if y == 100:
				Durum.fiyat.erase(u)
			if y > Veri.FAHIS and o <= Veri.FAHIS:
				main.arayuz.bildir(Dil.t("Dikkat: %s artık fahiş fiyat (%%%d üstü). Zabıta denetiminde ceza yazar!") % [Veri.URUN[u]["ad"], Veri.FAHIS], Arayuz.KIRMIZI, 6.0)
			main.dukkan.etiket_yaz()
	if le != null and is_instance_valid(le):
		le.text = Dil.sayi(Durum.satis(u))
	if h != null and is_instance_valid(h):
		_urun_alt_yaz(h, u)


## Fiyatı değiştirir; fahiş sınırını geçen olursa uyarır
func _fiyat_ayarla(l: Array, d: int) -> void:
	var asan := []
	for u: String in l:
		var o := Durum.fiyat_yuzde(u)
		var y := 100 if d == 0 else clampi(o + d, 80, 140)
		Durum.fiyat[u] = y
		if y == 100:
			Durum.fiyat.erase(u)
		if y > Veri.FAHIS and o <= Veri.FAHIS:
			asan.append(Veri.URUN[u]["ad"])
	if not asan.is_empty():
		main.arayuz.bildir(Dil.t("Dikkat: %s artık fahiş fiyat (%%%d üstü). Zabıta denetiminde ceza yazar!") % [", ".join(asan.slice(0, 3)) + (" …" if asan.size() > 3 else ""), Veri.FAHIS], Arayuz.KIRMIZI, 6.0)
	main.dukkan.etiket_yaz()
	_yenile_kal()


# ---------- mahalle
func _mahalle() -> void:
	var z := Durum.zincir()
	var bas: String = {"insaat": Dil.t("Karşıdaki inşaat sürüyor. Ucuz Zincir 3. gün açılacak."), "acik": Dil.t("Ucuz Zincir açık. Mahalle payını yüksek tut!"), "kapali": Dil.t("Ucuz Zincir kapandı. Mahalle senin!")}[z]
	_ic.add_child(Arayuz.yazi(bas, 28, Arayuz.KIRMIZI, 800))
	if z == "acik":
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		_ic.add_child(h)
		h.add_child(Arayuz.yazi(Dil.t("Sen %%%d") % Durum.pay, 28, Arayuz.YESIL, 900))
		var b := ProgressBar.new()
		b.show_percentage = false
		b.max_value = 100
		b.value = Durum.pay
		b.custom_minimum_size = Vector2(500, 34)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var a := StyleBoxFlat.new()
		a.bg_color = Color("f0c419")
		a.set_corner_radius_all(14)
		var d := StyleBoxFlat.new()
		d.bg_color = Arayuz.YESIL
		d.set_corner_radius_all(14)
		b.add_theme_stylebox_override("background", a)
		b.add_theme_stylebox_override("fill", d)
		h.add_child(b)
		h.add_child(Arayuz.yazi(Dil.t("%%%d Zincir") % (100 - Durum.pay), 28, Color("c81e1e"), 900))
		_ic.add_child(Arayuz.yazi(Dil.t("Payı artıran: üç yıldızlı gün, kaçmayan müşteri, yüksek itibar, uygun fiyat. Fiyat ortalaman: %%%d") % int(Durum.fiyat_endeksi()), 22, Arayuz.GRI.darkened(.3), 600))
	if Durum.unvan != "":
		_ic.add_child(Arayuz.yazi(Dil.t("Unvanın: ") + Dil.t(Durum.unvan), 28, Color("b8860b"), 900))
	var o: Olay = main.olay
	var bg := o.senaryo(Durum.gun)
	# zabıta ve müdür dükkâna kendileri gelir; tablette ayrıca duyurulmaz
	if not bg.is_empty() and bg["id"] != "zabita":
		_kart(_ic, load(Dil.doku("ik_olay")), Dil.t("Bugün: ") + str(bg["ad"]), bg["haber"], false, Arayuz.KIRMIZI)
	var yr := o.yarin()
	if not yr.is_empty():
		_kart(_ic, load(Dil.doku("ik_olay")), Dil.t("Yarın: ") + str(yr["ad"]), str(yr.get("yarin", yr["haber"])), false, Color("e0701a"))
	if not o.dugun.is_empty():
		var t := ""
		for u: String in o.dugun["liste"]:
			t += Dil.t("%s: %d (elde %d)   ") % [Veri.URUN[u]["ad"], o.dugun["liste"][u], Durum.rafta(u) + int(Durum.depo.get(u, 0))]
		var dk := _kart(_ic, load(Dil.doku("ik_gorev")), Dil.t("Düğün siparişi · %s + 300 TL ikram") % Veri.tl(o.dugun_tutar()), t + (Dil.t("\nGönderildi!") if o.dugun["bitti"] else (Dil.t("\nYetişmedi.") if o.dugun["iptal"] else Dil.t("\n19:00'a kadar. Eksik varsa acil sipariş ver."))), o.dugun["bitti"] or o.dugun["iptal"], Arayuz.YESIL)
		if not o.dugun["bitti"] and not o.dugun["iptal"]:
			var b := _dgm(Dil.t("Hazırla, gönder"), 25, Arayuz.YESIL, func() -> void:
				if o.dugun_gonder():
					_doldur(), "dugun", 240)
			b.disabled = not o.dugun_hazir()
			dk.add_child(b)


# ---------- görünüm (kozmetik, oyunu etkilemez)
func _gorunum() -> void:
	_ic.add_child(Arayuz.yazi(Dil.t("Görünüm sadece süs: satışı etkilemez. Bir kere alırsın, istediğin zaman değiştirirsin."), 23, Arayuz.GRI.darkened(.3), 600))
	var bas := {"duvar": Dil.t("Duvar rengi"), "fayans": Dil.t("Tezgâh çinisi"), "zemin": Dil.t("Karo zemin"), "isik": Dil.t("Işık tonu")}
	for kat: String in bas:
		var not_ := ""
		if kat == "duvar" and not Durum.var_mi("boya"):
			not_ = Dil.t(" (önce duvarları boyat)")
		if kat == "zemin" and not Durum.var_mi("zemin"):
			not_ = Dil.t(" (önce karo zemin al)")
		_ic.add_child(Arayuz.yazi(bas[kat] + not_, 27, Arayuz.KIRMIZI, 800))
		var g := _izgara()
		for x: Array in Veri.KOZMETIK:
			if x[0] != kat:
				continue
			var id: String = x[1]
			var var_: bool = int(x[4]) == 0 or Durum.kozmetik.has(id)
			var secili := Durum.sec(kat) == id
			var t: Texture2D = load(Dil.doku(id)) if x[3] is String else load(Dil.doku("ik_gorunum"))
			var rk := Color(x[3].x * .85, x[3].y * .85, x[3].z * .8) if x[3] is Vector3 else Color.WHITE
			var h := _kart(g, t, x[2], Dil.t("Seçili") if secili else (Dil.t("Sende var") if var_ else Veri.tl(x[4])), not_ != "", rk)
			if secili:
				h.add_child(Arayuz.yazi("✓", 34, Arayuz.YESIL, 900))
				continue
			var b := _dgm(Dil.t("Seç") if var_ else Dil.t("Al"), 25, Arayuz.YESIL if var_ else Color("c98a12"), func() -> void:
				if not var_:
					if Durum.para < int(x[4]):
						return
					Durum.para -= int(x[4])
					Durum.kozmetik[id] = true
				Durum.gorunum[kat] = id
				Ses.cal("mutlu")
				main.dukkan.oda_kur()
				var k := _kay.scroll_vertical
				_doldur()
				await get_tree().process_frame
				_kay.scroll_vertical = k, "koz_" + id, 110)
			b.disabled = not_ != "" or (not var_ and Durum.para < int(x[4]))
			h.add_child(b)


# ---------- şubeler
var _harita_sec := "bizim"


func _yenile_kayarak() -> void:
	var k := _kay.scroll_vertical
	_doldur()
	await get_tree().process_frame
	_kay.scroll_vertical = k


func _sube() -> void:
	if not Holding.zincir():
		_zincir_kilit()
		if Durum.mekan == "market":
			_ic.add_child(Arayuz.yazi(Dil.t("Zincir kurmadan %d şube açabilirsin (%d/%d). Merkez depo, kamyon ve MegaMart zincirle gelir.") % [Holding.ZINCIRSIZ_SUBE, mini(Durum.subeler.size(), Holding.ZINCIRSIZ_SUBE), Holding.ZINCIRSIZ_SUBE], 25, Arayuz.KOYU, 800))
			_harita_ekle()
		return
	var sp := Holding.sehir_payi()
	_ic.add_child(Arayuz.yazi(Dil.t("Halil Holding · Şehir payı %%%d (hedef %%%d) · %d şube") % [sp, Holding.KRAL_PAY, Durum.subeler.size()], 28, Arayuz.KIRMIZI, 900))
	var pb := ProgressBar.new()
	pb.max_value = 100
	pb.value = sp
	pb.show_percentage = false
	pb.custom_minimum_size.y = 18
	pb.add_theme_stylebox_override("fill", Arayuz.stil(Arayuz.YESIL, 9))
	pb.add_theme_stylebox_override("background", Arayuz.stil(Color("e6d6b6"), 9))
	_ic.add_child(pb)
	# holding yatırımları
	var g := _izgara()
	var hd := Holding.h()
	var dp := int(hd["depo"])
	var hk := _kart(g, load(Dil.doku("ik_kamyon")), Dil.t("Merkez depo · %d/3") % dp, Dil.t("Toptan alım ucuzlar: bütün alışlar %%%d ucuz.") % int(Holding.DEPO_INDIRIM[mini(dp + 1, 3)] * 100) if dp < 3 else Dil.t("En büyük depo: alışlar %15 ucuz."), false, Arayuz.YESIL if dp > 0 else Arayuz.GRI)
	if dp < 3:
		var f: int = Holding.DEPO_FIYAT[dp]
		var b := _dgm(Veri.tl(f), 24, Arayuz.YESIL, func() -> void:
			if Durum.para >= f:
				Durum.para -= f
				hd["depo"] = dp + 1
				Holding.unvan_kontrol(main)
				Durum.kaydet()
				_yenile_kayarak(), "hol_depo", 200)
		b.disabled = Durum.para < f
		hk.add_child(b)
	var kk := _kart(g, load(Dil.doku("ik_kamyon")), Dil.t("Kamyon · %d") % int(hd["kamyon"]), Dil.t("Şubeleri besler. Kapasite %d şube (şu an %d). Yetmezse şube yarım mal ile çalışır.") % [Holding.tasima_kapasitesi(), Durum.subeler.size()], false, Arayuz.YESIL if Holding.tasima_kapasitesi() >= Durum.subeler.size() else Arayuz.KIRMIZI)
	var kb := _dgm(Veri.tl(Holding.KAMYON_FIYAT), 24, Arayuz.YESIL, func() -> void:
		if Durum.para >= Holding.KAMYON_FIYAT:
			Durum.para -= Holding.KAMYON_FIYAT
			hd["kamyon"] = int(hd["kamyon"]) + 1
			Durum.kaydet()
			_yenile_kayarak(), "hol_kamyon", 200)
	kb.disabled = Durum.para < Holding.KAMYON_FIYAT
	kk.add_child(kb)
	var ku := _kart(g, load(Dil.doku("ik_kamyon")), Dil.t("Kurye filosu"), Dil.t("Acil sipariş yarı sürede gelir ve fark ödemezsin.") if not bool(hd["kurye"]) else Dil.t("Kuryeler hazır: acil sipariş hızlı ve farksız."), false, Arayuz.YESIL if bool(hd["kurye"]) else Arayuz.GRI)
	if not bool(hd["kurye"]):
		var ub := _dgm(Veri.tl(Holding.KURYE_FIYAT), 24, Arayuz.YESIL, func() -> void:
			if Durum.para >= Holding.KURYE_FIYAT:
				Durum.para -= Holding.KURYE_FIYAT
				hd["kurye"] = true
				Durum.kaydet()
				_yenile_kayarak(), "hol_kurye", 200)
		ub.disabled = Durum.para < Holding.KURYE_FIYAT
		ku.add_child(ub)
	var mk := _kart(g, load(Dil.doku("ik_urun")), Dil.t("Halil markası"), (Dil.t("Kendi etiketli ürünler: alışlar %5 daha ucuz, şubeler daha çok kazanır.") if dp >= 2 else Dil.t("Önce: merkez depo 2. seviye")) if not bool(hd["marka"]) else Dil.t("Raflarda Halil etiketli ürünler var."), dp < 2 and not bool(hd["marka"]), Arayuz.YESIL if bool(hd["marka"]) else Arayuz.GRI)
	if not bool(hd["marka"]):
		var mb := _dgm(Veri.tl(Holding.MARKA_FIYAT), 24, Arayuz.YESIL, func() -> void:
			if Durum.para >= Holding.MARKA_FIYAT and int(hd["depo"]) >= 2:
				Durum.para -= Holding.MARKA_FIYAT
				hd["marka"] = true
				Durum.kaydet()
				_yenile_kayarak(), "hol_marka", 200)
		mb.disabled = Durum.para < Holding.MARKA_FIYAT or dp < 2
		mk.add_child(mb)
	_harita_ekle()


func _harita_ekle() -> void:
	# şehir haritası
	var hr := SehirHarita.new()
	hr.custom_minimum_size = Vector2(0, 440)
	hr.secili = _harita_sec
	hr.name = "sehir_harita"
	_ic.add_child(hr)
	hr.secildi.connect(func(m: String) -> void:
		_harita_sec = m
		_yenile_kayarak())
	_mahalle_karti(_harita_sec)


func _zincir_kilit() -> void:
	if not Durum.hikaye_bitti and Durum.mekan != "market":
		# hikâye bitmeden şubelerin nasıl açılacağı söylenmez (sürprizi bozmasın)
		_ic.add_child(Arayuz.yazi(Dil.t("Şubeler"), 28, Arayuz.KIRMIZI, 800))
		_kart(_ic, load(Dil.doku("ik_sube")), Dil.t("Kilitli"), Dil.t("Gün 30'u bekle."), true, Arayuz.GRI)
		return
	_ic.add_child(Arayuz.yazi(Dil.t("Halil Zinciri: başka mahallelere şube aç, rakip MegaMart'la şehri kapış."), 28, Arayuz.KIRMIZI, 800))
	var neden := Holding.zincir_kurulabilir()
	var h := _kart(_ic, load(Dil.doku("ik_sube")), Dil.t("Halil Zinciri'ni kur"), Dil.t("Sınırsız şube, merkez depo, kamyonlar ve MegaMart kapışması. Gerekenler: Halil Market, açık %d şube, %s.\n%s") % [Holding.ZINCIR_SUBE, Veri.tl(Holding.ZINCIR_FIYAT), neden if neden != "" else Dil.t("Hazırsın!")], neden != "", Arayuz.YESIL if neden == "" else Arayuz.GRI)
	var b := _dgm(Dil.t("Kur · ") + Veri.tl(Holding.ZINCIR_FIYAT), 24, Arayuz.YESIL, func() -> void:
		if Holding.zincir_kur(main):
			main.arayuz.bildir(Dil.t("Halil Zinciri kuruldu! MegaMart da şehre geldi: ilk mağazası Merkez'de."), Color("2c8a55"), 8.0)
			_doldur(), "zincir_kur", 260)
	b.disabled = neden != ""
	h.add_child(b)
	if not Durum.subeler.is_empty():
		_ic.add_child(Arayuz.yazi(Dil.t("Eski şubelerin çalışmaya devam ediyor: %s") % ", ".join(Durum.subeler.keys().map(func(x: String) -> String: return Veri.SUBE[x]["ad"])), 24, Arayuz.GRI.darkened(.3), 700))


func _mahalle_karti(m: String) -> void:
	var v: Dictionary = Holding.MAHALLE[m]
	var talep := ", ".join((v["talep"] as Array).map(func(k: String) -> String: return Holding.KATEGORI[k]))
	var bilgi := Dil.t("Nüfus %d bin · %s%s · Payın %%%d%s") % [int(Holding.nufus(m) * 40), Holding.GELIR_AD[v["gelir"]], (Dil.t(" · Çok satan: ") + talep) if talep != "" else "", Holding.pay(m), Dil.t(" · MegaMart burada!") if Holding.mega_var(m) else ""]
	if m == "bizim":
		_kart(_ic, load(Dil.doku("ik_sube")), Dil.t("Bizim Mahalle · Halil Market"), bilgi + Dil.t("\nAna mağazan. Buradaki payın market ününe ve mahalle payına bağlı."), false, Arayuz.YESIL)
		return
	var sid: String = v["sube"]
	var sv: Dictionary = Veri.SUBE[sid]
	if not Durum.subeler.has(sid):
		var h := _kart(_ic, load(Dil.doku("ik_sube")), Dil.t("%s · %s") % [v["ad"], sv["ad"]], Dil.t("%s\n%s\n%d raf ile başlar, günlük kira %s") % [bilgi, sv["acik"], sv["raf"], Veri.tl(sv["kira"])], false, Arayuz.GRI)
		var izin := Holding.sube_alinabilir()
		var b := _dgm(Dil.t("Satın al · ") + Veri.tl(sv["fiyat"]) if izin else Dil.t("Önce Halil Zinciri"), 24, Arayuz.YESIL, func() -> void:
			if main.sube_al(sid):
				_yenile_kayarak(), "sube_al_" + sid, 300)
		b.disabled = Durum.para < int(sv["fiyat"]) or not izin
		h.add_child(b)
		return
	var d := Holding.sube(sid)
	var md: Dictionary = d["mudur"]
	var h := _kart(_ic, load(Dil.doku("ik_sube")), Dil.t("%s · %s") % [v["ad"], sv["ad"]], Dil.t("%s\nRaf %d/%d · Personel %d/%d · Dekor %d/%d · Dün %s\nGünlük brüt ~%s, masraf %s") % [bilgi, d["raf"], sv["max"], d["kisi"], Veri.SUBE_KISI, d["dekor"], Veri.SUBE_DEKOR, Veri.tl(int(d.get("son", 0))), Veri.tl(Holding.sube_brut(main, sid)), Veri.tl(Holding.sube_masraf(main, sid))], false, Arayuz.YESIL)
	for ne: Array in [["raf", Dil.t("+Raf")], ["kisi", Dil.t("+Personel")], ["dekor", Dil.t("Yenile")]]:
		var ust: int = {"raf": sv["max"], "kisi": Veri.SUBE_KISI, "dekor": Veri.SUBE_DEKOR}[ne[0]]
		var f: int = main.sube_maliyet(sid, ne[0])
		var b := _dgm(Dil.t("%s\n%s") % [ne[1], Veri.tl(f)] if int(d[ne[0]]) < ust else ne[1] + Dil.t("\ntamam"), 19, Color("c98a12"), func() -> void:
			if main.sube_gelistir(sid, ne[0]):
				_yenile_kayarak(), "sube_%s_%s" % [ne[0], sid], 132)
		b.custom_minimum_size.y = 84
		b.disabled = int(d[ne[0]]) >= ust or Durum.para < f
		h.add_child(b)
	# müdür
	if md.is_empty():
		_ic.add_child(Arayuz.yazi(Dil.t("Şube müdürü yok: şube %80 verimle çalışıyor. Bir aday seç:"), 25, Arayuz.KIRMIZI, 800))
		if (d["adaylar"] as Array).is_empty():
			Holding.aday_uret(main, sid)
		var ag := _izgara()
		var ai := 0
		for a: Dictionary in d["adaylar"]:
			var ah := _kart(ag, load(Dil.doku("ik_kisi")), str(a["ad"]), Dil.t("Satış %s\nDürüstlük %s\nGünlük maaş %s") % [Holding.mudur_yildiz(float(a["hiz"]), .85, 1.25), Holding.mudur_yildiz(float(a["durust"]), .3, 1.0), Veri.tl(int(a["maas"]))], false, Arayuz.YESIL)
			var aa := a
			ah.add_child(_dgm(Dil.t("Seç"), 24, Arayuz.YESIL, func() -> void:
				d["mudur"] = aa.duplicate()
				d["adaylar"] = []
				_yenile_kayarak(), "mudur_%s_%d" % [sid, ai], 110))
			ai += 1
	else:
		var mh := _kart(_ic, load(Dil.doku("ik_kisi")), Dil.t("Müdür %s") % md["ad"], Dil.t("Satış %s · Dürüstlük %s · Maaş %s") % [Holding.mudur_yildiz(float(md["hiz"]), .85, 1.25), Holding.mudur_yildiz(float(md["durust"]), .3, 1.0), Veri.tl(int(md["maas"]))], false, Arayuz.YESIL)
		mh.add_child(_dgm(Dil.t("Değiştir"), 22, Color("6b4a34"), func() -> void:
			d["mudur"] = {}
			Holding.aday_uret(main, sid)
			_yenile_kayarak(), "mudur_degis_" + sid, 160))
	# ürün yelpazesi (en çok 2) ve fiyat politikası
	_ic.add_child(Arayuz.yazi(Dil.t("Ürün yelpazesi (2 tane seç; mahallenin çok sattığına uyarsa ciro artar):"), 24, Arayuz.KOYU, 800))
	var yg := HFlowContainer.new()
	yg.add_theme_constant_override("h_separation", 10)
	yg.add_theme_constant_override("v_separation", 10)
	_ic.add_child(yg)
	for k: String in Holding.KATEGORI:
		var sec: bool = k in (d["yelpaze"] as Array)
		var kk := k
		var yb := _dgm(Holding.KATEGORI[k], 22, Arayuz.YESIL if sec else Color("8a7a66"), func() -> void:
			var l: Array = d["yelpaze"]
			if kk in l:
				l.erase(kk)
			else:
				l.append(kk)
				while l.size() > 2:
					l.pop_front()
			_yenile_kayarak(), "yelpaze_%s_%s" % [sid, k], 0)
		yg.add_child(yb)
	_ic.add_child(Arayuz.yazi(Dil.t("Fiyat politikası: ucuz çok satar ve pay kazanır, pahalı az satar ama kâr bırakır."), 24, Arayuz.KOYU, 800))
	var fg := HBoxContainer.new()
	fg.add_theme_constant_override("separation", 10)
	_ic.add_child(fg)
	for k: String in Holding.FIYAT_AD:
		var kk := k
		fg.add_child(_dgm(Holding.FIYAT_AD[k], 24, Arayuz.YESIL if str(d["fiyat"]) == k else Color("8a7a66"), func() -> void:
			d["fiyat"] = kk
			_yenile_kayarak(), "fiyat_%s_%s" % [sid, k], 170))
	# pazar payı hamleleri
	var pg := HBoxContainer.new()
	pg.add_theme_constant_override("separation", 10)
	_ic.add_child(pg)
	var kmp := int((Holding.h()["kampanya"] as Dictionary).get(m, 0)) >= Durum.gun
	var kb := _dgm(Dil.t("Kampanya (5 gün) · %s") % Veri.tl(Holding.KAMPANYA_FIYAT) if not kmp else Dil.t("Kampanya sürüyor"), 22, Color("c98a12"), func() -> void:
		if Holding.kampanya(m):
			_yenile_kayarak(), "kampanya_" + m, 300)
	kb.disabled = kmp or Durum.para < Holding.KAMPANYA_FIYAT
	pg.add_child(kb)
	var bb := _dgm(Dil.t("Broşür dağıt · %s") % Veri.tl(Holding.BROSUR_FIYAT), 22, Color("c98a12"), func() -> void:
		if Holding.brosur(m):
			_yenile_kayarak(), "brosur_" + m, 260)
	bb.disabled = Durum.para < Holding.BROSUR_FIYAT
	pg.add_child(bb)
	if Holding.mega_var(m):
		var guc := bool((Holding.h()["guclu"] as Dictionary).get(m, false))
		var f := Holding.mega_satin_fiyat(m)
		var gb := _dgm(Dil.t("MegaMart'ı satın al · %s") % Veri.tl(f) if guc else Dil.t("MegaMart'ı satın almak için pay %72 olmalı (kampanya yap)"), 22, Color("1f5fa8"), func() -> void:
			if Holding.mega_satin_al(m):
				main.arayuz.bildir(Dil.t("MegaMart'ın %s mağazası artık Halil Zinciri'nin!") % v["ad"], Color("2c8a55"), 7.0)
				_yenile_kayarak(), "mega_al_" + m, 0)
		gb.disabled = not guc or Durum.para < f
		_ic.add_child(gb)


# ---------- personel
func _personel() -> void:
	_ic.add_child(Arayuz.yazi(Dil.t("Personel her gün maaş alır. Eğittikçe hızlanır."), 24, Arayuz.GRI.darkened(.3), 600))
	for k: String in Veri.PERSONEL:
		var v: Dictionary = Veri.PERSONEL[k]
		if k.begins_with("kasiyer") and k.length() == 8 and int(k.substr(7)) >= 3 and not Dukkan.market():
			continue
		if k in ["cirak2", "cirak3", "cirak4"] and not Dukkan.market():
			continue
		var s := Durum.seviye(k)
		var sart: String = v["sart"]
		var gun_kilit := Durum.gun_kilidi and Durum.gun < int(v.get("gun", 0)) and Durum.mekan != "market" and s == 0
		var tamam := Durum.sart_tamam(sart) and not gun_kilit
		var sad: String = Veri.GELISTIRME[sart]["ad"] if Veri.GELISTIRME.has(sart) else Veri.PERSONEL[sart]["ad"]
		var t := str(v["is"]) + Dil.t("\nGünlük maaş %s") % Veri.tl(main.maas(k, maxi(1, s)))
		if gun_kilit:
			t += Dil.t(" · %d. günde açılır") % int(v["gun"])
		elif not tamam:
			t += Dil.t(" · Önce: ") + sad
		elif s > 0:
			t += Dil.t(" · Seviye %d / %d") % [s, Veri.MAX_SEVIYE]
		# her seviyenin ne kazandırdığı: şimdiki ve bir sonraki
		var sa: String = main.seviye_acik(k, maxi(1, s))
		if sa != "":
			t += Dil.t("\nSeviye %d: %s") % [maxi(1, s), sa]
			if s > 0 and s < Veri.MAX_SEVIYE:
				t += Dil.t("\nEğitince (%d): %s") % [s + 1, main.seviye_acik(k, s + 1)]
		var h := _kart(_ic, load(Dil.doku("ik_" + ("kisi" if tamam else "kilit"))), v["ad"], t, not tamam, Arayuz.YESIL if s > 0 else Arayuz.KIRMIZI)
		if s == 0:
			var b := _dgm(Dil.t("İşe al · ") + Veri.tl(v["fiyat"]), 25, Arayuz.YESIL, func() -> void:
				if main.ise_al(k):
					_doldur(), "ise_" + k, 280)
			b.disabled = not tamam or Durum.para < int(v["fiyat"])
			h.add_child(b)
			continue
		if s < Veri.MAX_SEVIYE:
			var f: int = main.egitim(k)
			var b := _dgm(Dil.t("Eğit · ") + Veri.tl(f), 25, Color("c98a12"), func() -> void:
				if main.egit(k):
					_doldur(), "egit_" + k, 240)
			b.disabled = Durum.para < f
			h.add_child(b)
		else:
			h.add_child(Arayuz.yazi(Dil.t("Usta"), 26, Arayuz.YESIL, 900))


# ---------- veresiye
func _defter() -> void:
	var t := Durum.borc_toplam()
	_ic.add_child(Arayuz.yazi(Dil.t("Toplam alacak: %s. Güvendiğin öder, güvenmediğin kaybolabilir.") % Veri.tl(t) if t > 0 else Dil.t("Defter boş. Bazı mahalleliler alışverişi deftere yazdırmak ister."), 26, Arayuz.GRI.darkened(.3), 600))
	for k: String in Durum.defter:
		var d: Dictionary = Durum.defter[k]
		if int(d["borc"]) <= 0 and int(d.get("odedi", 0)) == 0:
			continue
		var g := Durum.gun - int(d["gun"])
		var h := _kart(_ic, load(Dil.doku("ik_defter")), k, (Dil.t("%d gündür borçlu") % g if int(d["borc"]) > 0 else Dil.t("Borcu yok")) + (Dil.t(" · Bugüne kadar %s ödedi") % Veri.tl(d["odedi"]) if int(d.get("odedi", 0)) > 0 else ""), false, Arayuz.KIRMIZI if int(d["borc"]) > 0 else Arayuz.YESIL)
		h.add_child(Arayuz.yazi(Veri.tl(d["borc"]), 32, Arayuz.KIRMIZI if int(d["borc"]) > 0 else Arayuz.YESIL, 900))


# ---------- görevler
func _gorevler() -> void:
	for i in Veri.GOREV.size():
		if i > Durum.gorev + 4:
			break
		var g: Dictionary = Veri.GOREV[i]
		var bit := i < Durum.gorev
		var simdi := i == Durum.gorev
		var h := _kart(_ic, load(Dil.doku("ik_" + ("yildiz" if bit or simdi else "kilit"))), g["ad"], (Dil.t("Tamamlandı") if bit else Dil.t("Ödül: ") + Veri.tl(g["odul"])) + ({"radyo": Dil.t(" + dedenin radyosu"), "tabela": Dil.t(" + dedenin eski tabelası")}.get(g.get("esya", ""), "")), not bit and not simdi, Arayuz.YESIL if bit else Color("f0a91b"))
		if simdi:
			var ok := Durum.gorev_bitti(g["id"])
			var b := _dgm(Dil.t("Ödülü al") if ok else Dil.t("Sürüyor"), 26, Arayuz.YESIL, func() -> void:
				main.gorev_odul()
				_doldur(), "odul", 200)
			b.disabled = not ok
			h.add_child(b)
	_ic.add_child(HSeparator.new())
	_ic.add_child(Arayuz.yazi(Dil.t("Rozetler (%d / %d) · her biri %s") % [Durum.rozet.size(), Veri.ROZET.size(), Veri.tl(Veri.ROZET_ODUL)], 28, Arayuz.KIRMIZI, 800))
	var g := _izgara()
	for r: Array in Veri.ROZET:
		var var_ := Durum.rozet.has(r[0])
		_kart(g, load(Dil.doku("ik_" + ("rozet" if var_ else "kilit"))), r[1], r[2] + (Dil.t(" · %d. gün") % Durum.rozet[r[0]] if var_ else ""), not var_, Color("d4a017"))
	await get_tree().process_frame
	if acik and sekme == "gorev":
		_kay.scroll_vertical = maxi(0, Durum.gorev - 1) * 130
