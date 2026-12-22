class_name Kasa
extends Node3D
## Kasa sahnesi: bant, barkod okutma, poşet, para üstü çekmecesi ve POS.

const Y := Veri.TEZGAH_Y
const CEK_Y := .83
const CEK_KAPALI := -.02
const CEK_ACIK := .56
const TABLA := Vector3(.10, Y, .16)
const POSETLIK := Vector3(1.28, .93, -.30)
const KP := Vector3(.06, Y - .004, .10)        # büyük POS
const KP_O := 1.55
const YUVA_X := .275                          # kart yuvası
const KART_EV := Vector3(.47, Y + .03, -.33)
const TERAZI := Vector3(.50, Y, .44)          # dedenin terazisi (manav)
const TORBA := Vector3(.78, Y - .01, -.02)

var main: Node
var m: Musteri
var hal := "bos"                 # bos, okut, defter, nakit, kart, oto
var kart_h := ""                 # cek, temas, telefon, sifre, onay
var kart: Node3D
var kart_bas := -1.0
var temas := 0.0
var pos_b: Node3D
var pos_k: Node3D
var pos_vp: SubViewport
var pos_1: Label
var pos_2: Label
var pos_zemin: ColorRect
var oto_t := 0.0
var oto_kol := 0.0
var tablet_n: Node3D
var terazi_n: Node3D
var terazi_l: Label3D
var esya: Array[Dictionary] = [] # {n, u, okundu, ev, torbada}
var toplam := 0
var poset := false
var poset_n: Node3D
var verilen := 0
var ustu := 0
var tabla: Array[Dictionary] = [] # {n, v}
var hata := false
var tut := {}                    # sürüklenen eşya ya da para
var parmak := 0
var _on := Vector2.ZERO
var _bas := Vector2.ZERO
var cekmece: Node3D
var cek_acik := false
var posetlik_n: Node3D
var poset_uyari: Label3D
var _uyari_t := 0.0
var _oto_ok := 1.0          # kapalıyken de görünür: tezgâhta çekmece yüzü durur
var tabak: Node3D
var ekran_vp: SubViewport
var ekran_l: Label
var ekran_t: Label
var lazer: StandardMaterial3D
var ekran_bg: ColorRect
var _karanlik := false
var bant: StandardMaterial3D
var musteri_para: Array[Node3D] = []
var _bant_hiz := 0.0
var rng := RandomNumberGenerator.new()
var elle := {}                   # elektrik yokken fiyatı elle girilecek eşya
const ELLE_YER := Vector3(.10, Y + .003, .14)


func kur(mn: Node) -> void:
	main = mn
	var yk := Gorsel.esya("yazarkasa")
	yk.position = Vector3(1.66, .93, -.02)
	yk.rotation_degrees.y = -14
	add_child(yk)
	ekran_vp = SubViewport.new()
	ekran_vp.size = Vector2i(400, 240)
	ekran_vp.disable_3d = true
	ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(ekran_vp)
	var bg := ColorRect.new()
	bg.color = Color("0d2b22")
	bg.size = Vector2(400, 240)
	ekran_vp.add_child(bg)
	ekran_bg = bg
	ekran_t = _yazi(bg, Rect2(14, 14, 372, 60), 34, Color("7fd6ae"))
	ekran_l = _yazi(bg, Rect2(14, 80, 372, 140), 74, Color("b8ffd9"))
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_texture = ekran_vp.get_texture()
	Gorsel.yuzey(Vector2(.385, .231), Vector3(0, .39, -.103), em, yk)
	var pos := Gorsel.esya("pos")
	pos.position = Vector3(1.28, .93, .30)
	pos.rotation_degrees.y = 12
	pos.scale = Vector3.ONE * 1.35
	add_child(pos)
	pos_k = pos
	_pos_kur()
	terazi_n = Node3D.new()
	terazi_n.position = TERAZI
	var trm := Gorsel.duz(Color(.55, .14, .1), .4)
	Gorsel.kutu(Vector3(.30, .05, .24), Vector3(0, .025, 0), trm, terazi_n)
	Gorsel.kutu(Vector3(.32, .012, .26), Vector3(0, .056, 0), Gorsel.duz(Color(.82, .82, .84), .2, .8), terazi_n)
	Gorsel.kutu(Vector3(.14, .07, .02), Vector3(0, .07, .135), Gorsel.duz(Color(.12, .14, .12), .3), terazi_n)
	terazi_l = Label3D.new()
	terazi_l.text = Dil.t("0,000 kg")
	terazi_l.font = Arayuz.font(800)
	terazi_l.font_size = 40
	terazi_l.pixel_size = .0011
	terazi_l.modulate = Color(.55, 1, .6)
	terazi_l.shaded = false
	terazi_l.position = Vector3(0, .07, .152)   # ekranın biraz önünde: derinlik çakışması yazıyı kesmesin
	terazi_l.rotation_degrees.x = -20
	terazi_n.add_child(terazi_l)
	add_child(terazi_n)
	tablet_n = Node3D.new()
	tablet_n.position = Vector3(1.52, .99, .44)
	tablet_n.rotation_degrees = Vector3(24, -8, 0)
	tablet_n.add_child(Gorsel.esya("tablet"))
	var tm := Gorsel.isiksiz("", Color("f4ead2"))
	Gorsel.yuzey(Vector2(.31, .21), Vector3(0, .0195, 0), tm, tablet_n, Vector3(-90, 0, 0))
	for i in 3:
		Gorsel.yuzey(Vector2(.07, .07), Vector3(-.09 + i * .09, .0205, -.03), Gorsel.isiksiz("", [Color("2c8a55"), Color("c98a12"), Color("b3261e")][i]), tablet_n, Vector3(-90, 0, 0))
	Gorsel.yuzey(Vector2(.25, .05), Vector3(0, .0205, .06), Gorsel.isiksiz("", Color("6b4a34")), tablet_n, Vector3(-90, 0, 0))
	add_child(tablet_n)
	var pl := Gorsel.esya("posetlik")
	pl.position = POSETLIK
	pl.scale = Vector3.ONE * 1.35
	add_child(pl)
	posetlik_n = pl
	# poşet isteyen müşteri gelince poşetliğin üstünde hemen beliren uyarı
	poset_uyari = Label3D.new()
	poset_uyari.text = Dil.t("POŞET!")
	poset_uyari.font = Arayuz.font(900)
	poset_uyari.font_size = 72
	poset_uyari.pixel_size = .0016
	poset_uyari.modulate = Color("ffe27a")
	poset_uyari.outline_modulate = Color("b3261e")
	poset_uyari.outline_size = 22
	poset_uyari.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	poset_uyari.no_depth_test = true
	poset_uyari.shaded = false
	poset_uyari.position = POSETLIK + Vector3(0, .30, 0)
	poset_uyari.visible = false
	add_child(poset_uyari)
	var im := StandardMaterial3D.new()
	im.albedo_texture = load(Dil.doku("ik_poset"))
	im.albedo_color = Color("c62a1f")
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Gorsel.yuzey(Vector2(.10, .10), Vector3(0, .115, .034), im, pl)
	# bant
	bant = StandardMaterial3D.new()
	# başta düz tezgâh; "Kayan bant" alınınca motorlu bant olur
	_bant_ayarla()
	Gorsel.yuzey(Vector2(1.55, .62), Vector3(-1.165, Y + .002, -.02), bant, self, Vector3(-90, 0, 0))
	# okuyucu camı (barkod okuyucu alınana kadar yerinde düz tezgâh)
	_cam_mat = Gorsel.duz(Color(.05, .06, .08), .08)
	_cam_n = Gorsel.yuzey(Vector2(.46, .60), Vector3(0, Y - .003, -.02), _cam_mat, self, Vector3(-90, 0, 0))
	lazer = StandardMaterial3D.new()
	lazer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lazer.albedo_color = Color(1, .12, .08)
	for i in 3:
		var k := Gorsel.kutu(Vector3(.36, .002, .010), Vector3(0, Y, -.02), lazer, self)
		k.rotation_degrees.y = -35 + i * 35
		_lazer_n.append(k)
	_okuyucu_ayarla()
	# tezgâh süsleri
	var v := Gorsel.kutu(Vector3(.24, .03, .30), Vector3(2.0, .945, .12), Gorsel.duz(Color("1f3d2d"), .7), self)
	v.rotation_degrees.y = 14
	Gorsel.yuzey(Vector2(.238, .298), Vector3(0, .0165, 0), Gorsel.resim("veresiye", .7), v, Vector3(-90, 0, 0))
	var c := Gorsel.esya("cay_bardagi")
	c.position = Vector3(1.86, .93, .36)
	c.scale = Vector3.ONE * 1.3
	add_child(c)
	# çekmece
	cekmece = Node3D.new()
	cekmece.position = Vector3(0, CEK_Y, CEK_KAPALI)
	cekmece.add_child(Gorsel.esya("cekmece") if Dil.kod == "tr" else _cekmece_govde())
	add_child(cekmece)
	rng.seed = 11
	for i in Veri.PARALAR.size():
		var d: int = Veri.PARALAR[i]
		var h := hucre(i)
		for k in (7 if i < Dil.kagit_sayisi() else 9):
			var p := Gorsel.para(d)
			if i < Dil.kagit_sayisi():
				p.position = h + Vector3(rng.randf_range(-.004, .004), -.095 + k * .007, rng.randf_range(-.02, .02) + .02)
				p.rotation.y = rng.randf_range(-.05, .05)
				p.scale = Vector3(.97, 1, 1.35)
			else:
				p.position = h + Vector3(rng.randf_range(-.17, .17) * _goz_en() / .62, -.11 + k * .006, rng.randf_range(-.05, .05))
				p.rotation = Vector3(rng.randf_range(-.15, .15), rng.randf_range(-.6, .6), rng.randf_range(-.15, .15))
				p.scale = Vector3.ONE * 1.15
			cekmece.add_child(p)
	cek_acik = false
	# para üstü tablası
	tabak = Node3D.new()
	tabak.position = TABLA
	Gorsel.kutu(Vector3(.80, .012, .40), Vector3(0, .006, 0), Gorsel.resim("ahsap", .55), tabak)
	Gorsel.kutu(Vector3(.74, .004, .34), Vector3(0, .013, 0), Gorsel.duz(Color("1f5a43"), .9), tabak)
	tabak.visible = false
	add_child(tabak)
	ekran_yaz()


func _pos_kur() -> void:
	pos_b = Node3D.new()
	pos_b.add_child(Gorsel.esya("pos2"))
	pos_b.scale = Vector3.ONE * KP_O
	pos_b.visible = false
	add_child(pos_b)
	pos_vp = SubViewport.new()
	pos_vp.size = Vector2i(440, 320)
	pos_vp.disable_3d = true
	pos_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(pos_vp)
	pos_zemin = ColorRect.new()
	pos_zemin.size = Vector2(440, 320)
	pos_vp.add_child(pos_zemin)
	pos_1 = _yazi(pos_zemin, Rect2(10, 24, 420, 120), 78, Color("12301c"))
	pos_2 = _yazi(pos_zemin, Rect2(10, 160, 420, 130), 50, Color("12301c"))
	for l: Label in [pos_1, pos_2]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_texture = pos_vp.get_texture()
	Gorsel.yuzey(Vector2(.168, .122), Vector3(0, .0765, -.12), em, pos_b, Vector3(-90, 0, 0))


func pos_yaz(a: String, b: String, c: Color = Color("bfe3b4")) -> void:
	pos_1.text = a
	pos_2.text = b
	pos_zemin.color = c
	pos_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _yazi(u: Control, r: Rect2, b: int, c: Color) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Arayuz.font(800))
	l.add_theme_font_size_override("font_size", b)
	l.add_theme_color_override("font_color", c)
	u.add_child(l)
	return l


var _bantli := false
var _bant_calisti := false
var _cam_n: Node3D
var _cam_mat: Material
var _lazer_n: Array[Node3D] = []
var _okuyuculu := true


func okuyuculu() -> bool:
	return Durum.var_mi("barkod") or Durum.mekan == "market"


func _okuyucu_ayarla() -> void:
	_okuyuculu = okuyuculu()
	for k in _lazer_n:
		k.visible = _okuyuculu
	if _cam_n is MeshInstance3D:
		(_cam_n as MeshInstance3D).material_override = _cam_mat if _okuyuculu else bant


func _bant_ayarla() -> void:
	_bantli = Durum.var_mi("okuyucu")
	if _bantli:
		bant.albedo_texture = _bant_doku()
		bant.roughness = .75
		bant.uv1_scale = Vector3(8, 1, 1)
	else:
		bant.albedo_texture = _masa_doku()
		bant.roughness = .55
		bant.uv1_scale = Vector3(1, 1, 1)
		bant.uv1_offset = Vector3.ZERO


func _masa_doku() -> ImageTexture:
	# açık renk laminat tezgâh: hafif ahşap damarlı
	var im := Image.create(256, 96, false, Image.FORMAT_RGB8)
	var g := FastNoiseLite.new()
	g.frequency = .02
	for x in 256:
		for y in 96:
			var n := g.get_noise_2d(x * .25, y * 3.0)
			var c := Color(.80, .70, .55).darkened(.06 + n * .06)
			im.set_pixel(x, y, c)
	for x in 256:
		im.set_pixel(x, 0, Color(.55, .46, .35))
		im.set_pixel(x, 95, Color(.55, .46, .35))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _bant_doku() -> ImageTexture:
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	im.fill(Color(.15, .155, .17))
	for x in 64:
		for y in 64:
			if x % 64 < 3:
				im.set_pixel(x, y, Color(.24, .25, .27))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func ekran_yaz(ust_yazi: String = "") -> void:
	# elektrik yokken müşteri ekranı söner
	_karanlik = main.olay != null and main.olay.elektrik_yok()
	ekran_bg.color = Color(.015, .02, .02) if _karanlik else Color("0d2b22")
	ekran_t.visible = not _karanlik
	ekran_l.visible = not _karanlik
	ekran_t.text = ust_yazi if ust_yazi != "" else (Dil.t("TOPLAM") if hal != "bos" else Dil.t("HOŞ GELDİNİZ"))
	ekran_l.text = Veri.tl(toplam)
	ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func hucre(i: int) -> Vector3:
	var nk := Dil.kagit_sayisi()
	if i < nk:
		return Vector3(-.93 + (i + .5) * 1.86 / nk, 0, .15)
	return Vector3(-.93 + (i - nk + .5) * _goz_en(), 0, .41)


## Madeni para gözünün genişliği
func _goz_en() -> float:
	return 1.86 / maxi(1, Veri.PARALAR.size() - Dil.kagit_sayisi())


## Çekmece gövdesi: göz sayısı para birimine göre (Türkçede hazır model)
func _cekmece_govde() -> Node3D:
	var n := Node3D.new()
	var w := .94
	var d := .52
	var koyu := Gorsel.duz(Gorsel.RENK["koyu"], .5)
	var metal := Gorsel.duz(Gorsel.RENK["metal"], .3, .5)
	Gorsel.kutu(Vector3(w * 2, .02, d), Vector3(0, -.12, d / 2), koyu, n)
	Gorsel.kutu(Vector3(w * 2 + .06, .185, .03), Vector3(0, -.0575, d + .015), Gorsel.resim("ahsap", .6), n)
	Gorsel.kutu(Vector3(.28, .02, .02), Vector3(0, -.04, d + .04), metal, n)
	for x: float in [-w + .0075, w - .0075]:
		Gorsel.kutu(Vector3(.015, .15, d), Vector3(x, -.055, d / 2), koyu, n)
	var nk := Dil.kagit_sayisi()
	for i in nk + 1:
		Gorsel.kutu(Vector3(.012, .11, .30), Vector3(-.93 + i * 1.86 / nk, -.065, .15), metal, n)
	Gorsel.kutu(Vector3(w * 2, .11, .012), Vector3(0, -.065, .301), metal, n)
	var nm := Veri.PARALAR.size() - nk
	for i in range(1, nm):
		Gorsel.kutu(Vector3(.012, .10, d - .30), Vector3(-.93 + i * 1.86 / nm, -.07, .30 + (d - .30) / 2), metal, n)
	return n


func _process(delta: float) -> void:
	pos_k.visible = Durum.var_mi("pos") and not pos_b.visible
	terazi_n.visible = Durum.var_mi("manav")
	oto_kol = maxf(0.0, oto_kol - delta)
	if main.kasiyer_aktif():
		_oto(delta * main.hiz)
	elif hal == "oto":
		# kasiyer ödemeyi almadan kasayı bıraktı (mola ya da oyuncu devraldı): ödeme oyuncunun
		hal = "okut"
	if hal == "kart" and kart_h == "temas":
		var yakin: bool = kart != null and Vector2(kart.position.x - KP.x, kart.position.z - (KP.z - .19)).length() < .21 and tut.has("n")
		if yakin:
			temas += delta
			pos_yaz(Veri.tl(toplam), "● ".repeat(clampi(int(temas / .12) + 1, 1, 4)), Color("ffe79a"))
			if temas > .45:
				_kart_onay()
		elif temas > 0.0:
			temas = 0.0
			pos_yaz(Veri.tl(toplam), Dil.t("Kartı yaklaştır"))
	# otomatik etiket okuyucu paketlileri, otomatik tartı sebze meyveyi sırayla kendisi okutur
	var oto_e := Durum.var_mi("otookuyucu")
	var oto_t := Durum.var_mi("ototarti")
	if (oto_e or oto_t) and hal == "okut" and not main.kasiyer_aktif() and elle.is_empty() and not tut.has("n") and not main.olay.elektrik_yok():
		_oto_ok -= delta
		if _oto_ok <= 0.0:
			_oto_ok = 1.1
			for e in esya:
				# tartıya giderken hareketi kesildiyse (oyuncu tuttu ya da bant çekti) işaret bayatlar: yeniden denenir
				if e.get("tartida", false) and not e["okundu"] and not (e.has("tw") and e["tw"] and (e["tw"] as Tween).is_valid()):
					e["tartida"] = false
				if e["okundu"] or e.get("tartida", false):
					continue
				var kg := Gorsel.kg(e["u"])
				if kg and oto_t:
					_oto_tart(e)
					break
				if not kg and oto_e:
					_okut(e)
					_torbaya(e)
					break
	if main.olay.elektrik_yok() != _karanlik:
		ekran_yaz()
		if not _karanlik:
			lazer.albedo_color = Color(1, .12, .08)
	if main.olay.elektrik_yok():
		lazer.albedo_color = Color(.04, .02, .02)
	elif not elle.is_empty() and (Durum.var_mi("barkod") or Durum.mekan == "market"):
		# elektrik geldi (ya da jeneratör alındı): bekleyen ürün okunur
		# (okuyucu hiç yoksa fiyatı oyuncu yazar, panel kendiliğinden kapanmaz)
		var e := elle
		elle = {}
		main.arayuz.elle_kapat()
		if not e["okundu"] and is_instance_valid(e["n"]):
			_okut(e)
			_torbaya(e)
	if _bantli != Durum.var_mi("okuyucu"):
		_bant_ayarla()
	if _okuyuculu != okuyuculu():
		_okuyucu_ayarla()
	# poşet uyarısı: kasiyer yokken, poşet isteyen müşteri için poşet verilene kadar zıplar
	var uy: bool = m != null and hal in ["okut", "nakit", "kart", "defter"] and m.poset_ister and not poset and not main.kasiyer_aktif()
	if uy != poset_uyari.visible:
		poset_uyari.visible = uy
		posetlik_n.scale = Vector3.ONE * 1.35
	if uy:
		_uyari_t += delta
		var z := absf(sin(_uyari_t * 6.0))
		poset_uyari.position = POSETLIK + Vector3(0, .28 + .05 * z, 0)
		posetlik_n.scale = Vector3.ONE * (1.35 + .12 * z)
	# elektrik gelince duran bant kaldığı yerden ürünleri yaklaştırır
	var calisir := bant_calisir()
	if calisir != _bant_calisti:
		_bant_calisti = calisir
		if calisir and hal == "okut":
			_bant_ilerlet()
	if _bant_hiz > 0.0 and _bantli:
		if calisir:
			bant.uv1_offset.x -= delta * _bant_hiz
		_bant_hiz = maxf(0, _bant_hiz - delta * 1.6)
	if tut.has("n") and tut["tur"] == "esya":
		var n: Node3D = tut["n"]
		var agir: bool = Veri.URUN[tut["u"]].get("agir", false)
		# ağır ürün tek parmakla yavaş gelir, iki parmakla kolay kalkar
		var k := 22.0 if not agir or parmak >= 2 else 5.0
		var onceki := n.position
		n.position = n.position.lerp(tut["h"], clampf(delta * k, 0, 1))
		n.rotation.z = lerpf(n.rotation.z, clampf((onceki.x - n.position.x) * 4.0, -.35, .35), clampf(delta * 12, 0, 1))
		if not tut["okundu"] and Gorsel.kg(tut["u"]):
			if Vector2(n.position.x - TERAZI.x, n.position.z - TERAZI.z).length() < .16:
				_okut(tut)
		elif not tut["okundu"] and n.position.x > -.14 and absf(n.position.z) < .75:
			_tara(tut)


# ---------- müşteri geldi
func baslat(mu: Musteri) -> void:
	m = mu
	hal = "okut"
	toplam = 0
	poset = false
	hata = false
	esya.clear()
	m.sepeti_bosalt()
	var n := m.sepet.size()
	var calisir := bant_calisir()
	if calisir:
		_bant_hiz = 1.6
	for i in n:
		var u: String = m.sepet[i]
		var g := Gorsel.urun(u)
		var ev := Vector3(-.50 - .33 * i, Y + .003, -.03) if n <= 4 else Vector3(-.50 - .34 * (i / 2) - .06 * (i % 2), Y + .003, .12 if i % 2 == 0 else -.20)
		var tw := create_tween()
		if calisir or not _bantli:
			g.position = ev + Vector3(-1.5, 0, 0)
			tw.tween_property(g, "position", ev, .75 + i * .05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			# elektrik yok: bant durmuş, müşteri ürünleri bandın ucuna kendisi bırakır
			ev.x = maxf(ev.x - .30, -1.90)
			g.position = ev + Vector3(0, .35, -.25)
			tw.tween_property(g, "position", ev, .35 + i * .08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		g.rotation.y = rng.randf_range(-.12, .12)
		add_child(g)
		var e := {"n": g, "u": u, "okundu": false, "ev": ev, "tur": "esya", "h": ev, "i": i, "tw": tw}
		if Gorsel.kg(u):
			# tartıda görünen ağırlık: alınan kilonun biraz altı
			var kg := snappedf(float(m.kilo.get(u, 1)) - rng.randf_range(0, .3), .005)
			e["kg"] = kg
			# fiyat ekranda görünen ağırlıkla hesaplanır
			e["fiyat"] = int(round(kg * Durum.satis(u) / 25.0)) * 25
		esya.append(e)
	ekran_yaz()


func kalan() -> int:
	var k := 0
	for e in esya:
		if not e["okundu"]:
			k += 1
	return k


func _okut(e: Dictionary) -> void:
	e["okundu"] = true
	var f: int = e.get("fiyat", Durum.satis(e["u"]))
	toplam += f
	if e.has("kg"):
		terazi_l.text = Dil.t("%.3f kg") % e["kg"]
		terazi_l.text = terazi_l.text.replace(".", Dil.kesir_isareti())
	bip_cal(e)
	if not main.olay.elektrik_yok():
		lazer.albedo_color = Color(2.2, 1.2, .9)
		create_tween().tween_property(lazer, "albedo_color", Color(1, .12, .08), .25)
	main.arayuz.ucan(Veri.tl(f), Color("ffe27a"), e["n"].global_position + Vector3(0, .35, 0))
	ekran_yaz()
	main.okutuldu(e["u"])
	_bant_ilerlet()


## Okutma sesi: barkod bip'i yalnız okuyucu varken ve elektrik varken çalar.
## Elle girilen fiyatta tuş sesleri zaten çaldı; elektronik tartı kendi kısa
## sesini çıkarır, elektrik kesikken hiçbir cihaz ses vermez.
var son_ses := ""


func bip_cal(e: Dictionary) -> void:
	son_ses = ""
	if main.olay.elektrik_yok() or e.get("elle", false):
		return
	if Gorsel.kg(e["u"]):
		son_ses = "tarti"
		Ses.cal("tus", 1.6)
	elif okuyuculu():
		son_ses = "bip"
		Ses.cal("bip")


## Otomatik tartı: ürünü tartıya taşır, tartar, sonra torbaya koyar
func _oto_tart(e: Dictionary) -> void:
	e["tartida"] = true
	_git(e, TERAZI + Vector3(0, .065, 0), .35)
	var tw: Tween = e["tw"]
	tw.chain().tween_interval(.25)
	tw.chain().tween_callback(func() -> void:
		if e["okundu"] or not is_instance_valid(e["n"]) or not esya.has(e):
			return
		_okut(e)
		_torbaya(e))


## El tipi okuyucu çalışıyor mu (elektrik kesikken okuyucu da susar)
func el_tipi() -> bool:
	return Durum.var_mi("eltipi") and not main.olay.elektrik_yok() and elle.is_empty() and hal == "okut"


## El tipi okuyucu: dokunulan paketli ürün okuyucunun üstünden geçip okunur
func _el_okut(e: Dictionary) -> void:
	e["tartida"] = true
	_git(e, Vector3(-.02, Y + .07, -.02), .22)
	var tw: Tween = e["tw"]
	tw.chain().tween_interval(.08)
	tw.chain().tween_callback(func() -> void:
		e["tartida"] = false
		if e["okundu"] or not is_instance_valid(e["n"]) or not esya.has(e) or hal != "okut":
			return
		_okut(e)
		_torbaya(e))


## Bant motorlu: elektrik varken kalan ürünleri okuyucuya yaklaştırır
func bant_calisir() -> bool:
	return _bantli and not main.olay.elektrik_yok()


func _bant_ilerlet() -> void:
	# kayan bant yoksa (Kayan bant alınmadı) ya da elektrik kesikse tezgâhtaki ürünler yerinde kalır
	if not bant_calisir():
		return
	_bant_hiz = .7
	# bant ilerler
	var i := 0
	var mot := 0.0
	for o in esya:
		# tartıya giden ürün bantta değil: yerine geri çekilmez (yoksa tartılmadan kalıyordu)
		if not o["okundu"] and not o.get("tartida", false):
			o["ev"].x = (-.50 - .33 * i if esya.size() <= 4 else -.50 - .34 * (i / 2) - .06 * (i % 2)) + mot
			if o != tut:
				_git(o, o["ev"])
			i += 1


func _git(e: Dictionary, p: Vector3, sure: float = .3) -> void:
	if e.has("tw") and e["tw"]:
		e["tw"].kill()
	var tw := create_tween().set_parallel()
	tw.tween_property(e["n"], "position", p, sure).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(e["n"], "rotation:z", 0.0, .2)
	e["tw"] = tw


func _torbaya(e: Dictionary) -> void:
	e["torbada"] = true
	var k := 0
	for o in esya:
		if o != e and o.get("torbada", false):
			k += 1
	var p := TORBA + (Vector3(-.10 + .10 * (k % 3), .012, -.05 + .09 * ((k / 3) % 2)) if poset else Vector3(-.26 + .24 * (k % 3), .0, -.18 + .24 * ((k / 3) % 2)))
	if e.has("tw") and e["tw"]:
		e["tw"].kill()
	var n: Node3D = e["n"]
	var a := n.position
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: n.position = a.lerp(p, t) + Vector3(0, sin(t * PI) * .22, 0), 0.0, 1.0, .3)
	tw.parallel().tween_property(n, "rotation", Vector3.ZERO, .3)
	if poset:
		tw.parallel().tween_property(n, "scale", Vector3.ONE * .72, .3)
	tw.tween_callback(func() -> void: Ses.cal("birak"))
	e["tw"] = tw


func poset_ekle() -> void:
	if hal != "okut" or poset:
		return
	poset = true
	toplam += Veri.POSET_UCRETI
	Ses.cal("poset")
	ekran_yaz(Dil.t("POŞET +0,25"))
	poset_n = Gorsel.esya("poset")
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(.97, .97, .98, .72)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.roughness = .35
	(poset_n as MeshInstance3D).set_surface_override_material(0, s)
	poset_n.position = POSETLIK + Vector3(0, .1, 0)
	poset_n.scale = Vector3(.3, .3, .3)
	add_child(poset_n)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(poset_n, "position", TORBA, .35)
	tw.tween_property(poset_n, "scale", Vector3(1.45, 1.15, 1.45), .35)
	var k := esya.filter(func(e: Dictionary) -> bool: return e.get("torbada", false))
	for e: Dictionary in k:
		e["torbada"] = false
	for e: Dictionary in k:
		_torbaya(e)
	main.arayuz.ucan(Dil.t("+0,25 TL poşet"), Color("ffe27a"), POSETLIK + Vector3(0, .4, 0))


# ---------- ödeme
func odeme_al() -> void:
	if hal != "okut" or kalan() > 0 or m == null:
		return
	if m.poset_ister and not poset:
		hata = true
		main.arayuz.soyle(m, Diyalog.sec("pos_unut", Diyalog.POSET_UNUT, m), true)
		main.zarar(Veri.POSET_UCRETI, Dil.t("Poşet unutuldu"))
	elif poset and not m.poset_ister:
		hata = true
		toplam -= Veri.POSET_UCRETI
		main.arayuz.soyle(m, Diyalog.sec("pos_fazla", Diyalog.POSET_FAZLA, m), true)
	if m.veresiye:
		hal = "defter"
		ekran_yaz()
		main.arayuz.soyle(m, Diyalog.sec("veresiye", Diyalog.VERESIYE, m), false, true)
		main.arayuz.defter_sor(m, toplam)
		return
	_odeme_sec()


## Veresiye cevabı: kabul edersen deftere yazılır
func defter_cevap(yaz: bool) -> void:
	if hal != "defter":
		return
	main.arayuz.defter_kapat()
	if yaz:
		main.deftere_yaz(m, toplam)
		main.arayuz.soyle(m, Diyalog.sec("ver_ok", Diyalog.VERESIYE_OK))
		_bitir(0, true)
		return
	Durum.itibar = maxi(0, Durum.itibar - 1)
	main.arayuz.balon[m]["kalici"] = ""
	main.arayuz.soyle(m, Diyalog.sec("ver_ret", Diyalog.VERESIYE_RET))
	m.kartla = false
	_odeme_sec()


func _odeme_sec() -> void:
	if m.kartla and Durum.var_mi("pos") and not main.olay.elektrik_yok():
		_kart_basla()
		return
	if m.kartla:
		main.arayuz.soyle(m, Diyalog.sec("kart_yok", Diyalog.KART_YOK, m))
		m.kartla = false
	hal = "nakit"
	verilen = Veri.verilecek(toplam, rng.randf())
	if m.tip.get("cocuk", false) and toplam < 5000:
		verilen = int(ceil(toplam / 100.0)) * 100
	ustu = verilen - toplam
	ekran_yaz()
	Ses.cal("kagit")
	var l := Veri.bozdur(verilen)
	for i in l.size():
		var p := Gorsel.para(l[i])
		p.position = Vector3(-.05, 1.15, -.75)
		p.scale = Vector3.ONE * 1.15
		add_child(p)
		musteri_para.append(p)
		var tw := create_tween()
		tw.tween_property(p, "position", Vector3(-.72 + (i % 3) * .07, Y + .006 + i * .004, -.02 + .07 * (i % 4)), .35).set_trans(Tween.TRANS_CUBIC)
		p.rotation.y = rng.randf_range(-.25, .25)
	if ustu == 0:
		main.arayuz.soyle(m, Dil.t("Tam para, üstü yok."))
		await get_tree().create_timer(1.0).timeout
		if hal == "nakit" and ustu == 0:
			_bitir(0)
		return
	cek_acik = true
	tabak.visible = true
	Ses.cal("cekmece")
	create_tween().tween_property(cekmece, "position:z", CEK_ACIK, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if main.dukkan.gorunum == "kasa":
		main.dukkan.gec("odeme")
	main.arayuz.nakit_ac(toplam, verilen, ustu)


func tabla_toplam() -> int:
	var t := 0
	for p in tabla:
		t += int(p["v"])
	return t


func _tabla_yer(i: int, v: int) -> Vector3:
	var b := 0
	var c := 0
	for k in i:
		if int(tabla[k]["v"]) >= 500:
			b += 1
		else:
			c += 1
	if Dil.kagit_mi(v):
		return TABLA + Vector3(-.20 + .085 * (b % 4), .016 + b * .003, -.07 + .12 * ((b / 4) % 2))
	return TABLA + Vector3(.24 + .085 * (c % 2), .016 + (c / 6) * .011, -.11 + .10 * ((c / 2) % 3))


func para_koy(v: int, nereden: Vector3) -> void:
	if hal != "nakit" or tabla.size() >= 24:
		return
	var p := Gorsel.para(v)
	p.position = nereden
	p.scale = Vector3.ONE * 1.1
	add_child(p)
	var d := {"n": p, "v": v}
	var h := _tabla_yer(tabla.size(), v)
	tabla.append(d)
	create_tween().tween_property(p, "position", h, .2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Ses.cal("kagit" if Dil.kagit_mi(v) else "madeni", rng.randf_range(.93, 1.08))
	main.arayuz.nakit_yaz(tabla_toplam(), ustu)


func para_al(i: int) -> void:
	var d: Dictionary = tabla[i]
	tabla.remove_at(i)
	var n: Node3D = d["n"]
	var h := cekmece.position + hucre(Veri.PARALAR.find(d["v"]))
	var tw := create_tween()
	tw.tween_property(n, "position", h, .18)
	tw.tween_callback(n.queue_free)
	Ses.cal("al")
	for k in tabla.size():
		create_tween().tween_property(tabla[k]["n"], "position", _tabla_yer(k, tabla[k]["v"]), .15)
	main.arayuz.nakit_yaz(tabla_toplam(), ustu)


func ustu_ver() -> void:
	if hal != "nakit":
		return
	var t := tabla_toplam()
	if t < ustu:
		hata = true
		Ses.cal("hata")
		m.sabir = maxf(.05, m.sabir - .10)
		main.arayuz.soyle(m, Dil.t("Eksik verdin, %s daha olacak.") % Veri.tl(ustu - t) if Durum.var_mi("ustu") else Diyalog.sec("eksik", Diyalog.EKSIK, m), true)
		return
	if t > ustu and rng.randf() < .55:
		# dürüst müşteri fazlayı geri verir
		hata = true
		main.arayuz.soyle(m, Diyalog.sec("fazla", Diyalog.FAZLA_DURUST, m))
		_bitir(0)
		return
	_bitir(t - ustu)


## kayip: fazla verilen para üstü ya da POS'a eksik yazılan tutar
func _bitir(kayip: int, veresiye: bool = false) -> void:
	if kayip > 0:
		hata = true
	var mu := m
	var net := toplam - kayip
	hal = "bos"
	m = null
	main.arayuz.odeme_kapat()
	_kart_topla()
	for p in musteri_para:
		var tw := create_tween()
		tw.tween_property(p, "position", Vector3(0, CEK_Y - .05, .7) if cek_acik else Vector3(.9, Y, .5), .25)
		tw.tween_callback(p.queue_free)
	musteri_para.clear()
	for d in tabla:
		var tw := create_tween()
		tw.tween_property(d["n"], "position", Vector3(-.05, 1.1, -.85), .28)
		tw.tween_callback((d["n"] as Node).queue_free)
	tabla.clear()
	tabak.visible = false
	if cek_acik:
		var tw := create_tween()
		tw.tween_property(cekmece, "position:z", CEK_KAPALI, .3)
		tw.tween_callback(func() -> void: cek_acik = false)
	# eşyalar müşteriyle gider
	for e in esya:
		if e.has("tw") and e["tw"]:
			e["tw"].kill()
		var tw := create_tween().set_parallel()
		tw.tween_property(e["n"], "position", Vector3(.1, 1.05, -.95), .35)
		tw.tween_property(e["n"], "scale", Vector3.ONE * .2, .35)
		tw.chain().tween_callback((e["n"] as Node).queue_free)
	esya.clear()
	if poset_n:
		var pn := poset_n
		poset_n = null
		var tw := create_tween().set_parallel()
		tw.tween_property(pn, "position", Vector3(.1, 1.0, -.95), .35)
		tw.tween_property(pn, "scale", Vector3.ONE * .3, .35)
		tw.chain().tween_callback(pn.queue_free)
	if main.dukkan.gorunum in ["odeme", "kart"]:
		main.dukkan.gec("kasa")
	main.satis_bitti(mu, net, kayip, hata, veresiye)
	toplam = 0
	ekran_yaz()


# ---------- kartla ödeme
func _kart_yap(telefon: bool) -> Node3D:
	var n := Node3D.new()
	if telefon:
		Gorsel.kutu(Vector3(.115, .014, .225), Vector3.ZERO, Gorsel.duz(Color("1b1c22"), .25), n)
		Gorsel.yuzey(Vector2(.10, .205), Vector3(0, .0078, 0), Gorsel.isiksiz("", Color("3aa7e0")), n, Vector3(-90, 0, 0))
	else:
		var t := "kart_%d" % (rng.randi() % 4)
		Gorsel.kutu(Vector3(.30, .005, .19), Vector3.ZERO, Gorsel.duz(Color("e8e8ee"), .4), n)
		Gorsel.yuzey(Vector2(.298, .188), Vector3(0, .0032, 0), Gorsel.resim(t, .35), n, Vector3(-90, 0, 0))
	return n


func _kart_basla() -> void:
	hal = "kart"
	temas = 0.0
	kart_bas = -1.0
	var tmz := Durum.var_mi("temassiz")
	kart_h = "telefon" if tmz and m.telefonla else ("temas" if tmz and rng.randf() < .6 else "cek")
	pos_b.visible = true
	pos_b.position = Vector3(1.28, Y, .30)
	create_tween().tween_property(pos_b, "position", KP, .35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	kart = _kart_yap(kart_h == "telefon")
	kart.position = Vector3(-.05, 1.15, -.80)
	add_child(kart)
	if main.dukkan.gorunum == "kasa":
		main.dukkan.gec("kart")
	pos_yaz(Veri.tl(toplam), {"cek": Dil.t("Kartı çek"), "temas": Dil.t("Kartı yaklaştır"), "telefon": Dil.t("Telefon bekleniyor")}[kart_h])
	var tw := create_tween()
	if kart_h == "telefon":
		var km := m
		tw.tween_interval(.5)
		tw.tween_property(kart, "position", KP + Vector3(0, .24, -.20), .6).set_trans(Tween.TRANS_CUBIC)
		tw.tween_interval(.35)
		tw.tween_callback(func() -> void:
			if hal == "kart" and m == km:
				_kart_onay())
	else:
		tw.tween_property(kart, "position", KART_EV, .45).set_trans(Tween.TRANS_CUBIC)


func _kart_eve() -> void:
	kart_bas = -1.0
	if kart:
		var tw := create_tween().set_parallel()
		tw.tween_property(kart, "position", KART_EV, .22)
		tw.tween_property(kart, "rotation", Vector3.ZERO, .22)


## Parmak kartı sürüklerken: yuvaya yaklaşınca dikleşip raya oturur
func _kart_surukle(h: Vector3) -> void:
	if kart_h == "temas":
		kart.position = Vector3(clampf(h.x, -.8, 1.0), Y + .24, clampf(h.z, -.6, .6))
		return
	if absf(h.x - YUVA_X) < .24:
		var z := clampf(h.z, -.46, .50)
		kart.position = Vector3(YUVA_X, Y + .135, z)
		kart.rotation = Vector3(0, PI / 2, PI / 2)
		kart.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		if kart_bas < 0.0 and z < -.10:
			kart_bas = Time.get_ticks_msec() / 1000.0
			Ses.cal("al")
		elif kart_bas > 0.0 and z > .26:
			var s := Time.get_ticks_msec() / 1000.0 - kart_bas
			kart_bas = -1.0
			tut = {}
			if s > 2.2:
				pos_yaz(Dil.t("Okunmadı"), Dil.t("Biraz hızlı çek"), Color("f2b8a8"))
				Ses.cal("hata")
				_kart_eve()
			else:
				Ses.cal("kagit")
				_sifre()
	else:
		kart.rotation = Vector3.ZERO
		kart.position = Vector3(clampf(h.x, -.8, 1.0), Y + .16, clampf(h.z, -.6, .6))
		kart_bas = -1.0


func _sifre() -> void:
	kart_h = "sifre"
	var km := m
	var tw := create_tween().set_parallel()
	tw.tween_property(kart, "position", KART_EV, .3)
	tw.tween_property(kart, "quaternion", Quaternion.IDENTITY, .3)
	pos_yaz(Dil.t("Şifre"), "– – – –", Color("cfe0f2"))
	for i in 4:
		await get_tree().create_timer(rng.randf_range(.2, .34)).timeout
		if hal != "kart" or m != km:
			return
		Ses.cal("tus", 1.0 + i * .04)
		pos_yaz(Dil.t("Şifre"), "● ".repeat(i + 1).strip_edges() + " –".repeat(3 - i), Color("cfe0f2"))
	await get_tree().create_timer(.3).timeout
	if hal == "kart" and m == km:
		_kart_onay()


func _kart_onay() -> void:
	if kart_h == "onay":
		return
	kart_h = "onay"
	tut = {}
	var km := m
	pos_yaz(Dil.t("Onaylandı"), Dil.t("Teşekkürler"), Color("9be39a"))
	Ses.cal("pos_tamam")
	if kart:
		create_tween().tween_property(kart, "position", Vector3(-.05, 1.15, -.85), .4).set_delay(.15)
	await get_tree().create_timer(.6).timeout
	if hal == "kart" and m == km:
		_bitir(0)


func _kart_topla() -> void:
	kart_h = ""
	if kart:
		kart.queue_free()
		kart = null
	pos_b.visible = false


# ---------- elektrik kesintisi: barkod okumaz, fiyat elle girilir
func _tara(e: Dictionary) -> void:
	if e["okundu"]:
		return
	var barkodlu := Durum.var_mi("barkod") or Durum.mekan == "market"
	if (not main.olay.elektrik_yok() and barkodlu) or Gorsel.kg(e["u"]):
		if elle.is_empty():
			_okut(e)
		return
	if not elle.is_empty():
		return
	elle = e
	if main.olay.elektrik_yok():
		Ses.cal("hata", 1.3)
	main.arayuz.elle_ac(e["u"], Durum.satis(e["u"]), not barkodlu and not main.olay.elektrik_yok())


## Tuş takımından gelen fiyat (kuruş)
func elle_gir(k: int) -> void:
	if elle.is_empty() or m == null:
		return
	var e := elle
	var g := Durum.satis(e["u"])
	if k > g:
		hata = true
		main.arayuz.soyle(m, Dil.t("Etikette %s yazıyor, fazla yazdın!") % Veri.tl(g), true)
		main.arayuz.elle_temizle()
		return
	if k < g:
		hata = true
		main.arayuz.ucan(Dil.t("%s eksik!") % Veri.tl(g - k), Arayuz.KIRMIZI, (e["n"] as Node3D).global_position + Vector3(0, .45, 0))
	elle = {}
	main.arayuz.elle_kapat()
	e["fiyat"] = k
	e["elle"] = true
	_okut(e)
	_torbaya(e)


# ---------- kasiyer (otomasyon)
func _oto(d: float) -> void:
	if hal not in ["okut", "oto"] or tut.has("n") or m == null:
		return
	oto_t -= d
	if oto_t > 0.0:
		return
	var s := Durum.seviye(main.ana_kasiyer())
	# elektrik yokken barkodlar elle girilir: kasiyer iki kat yavaş
	var ara := (2.3 - .36 * s) * (2.0 if main.olay.elektrik_yok() else 1.0)
	if hal == "oto":
		Ses.cal("cekmece", 1.1)
		_bitir(0)
		oto_t = ara
		return
	for e in esya:
		if not e["okundu"]:
			oto_kol = .45
			_okut(e)
			_torbaya(e)
			oto_t = ara
			return
	if m.poset_ister and not poset:
		poset_ekle()
		oto_t = ara
		return
	m.veresiye = false
	hal = "oto"
	oto_kol = .6
	oto_t = ara * 1.4


## Müşteri sabrı bitince kasadan ayrılır: ürünler rafa döner
func birak() -> void:
	elle = {}
	main.arayuz.elle_kapat()
	for e in esya:
		if e.has("tw") and e["tw"]:
			e["tw"].kill()
		(e["n"] as Node).queue_free()
	esya.clear()
	if poset_n:
		poset_n.queue_free()
		poset_n = null
	for p in musteri_para:
		p.queue_free()
	musteri_para.clear()
	for d in tabla:
		(d["n"] as Node).queue_free()
	tabla.clear()
	tabak.visible = false
	cek_acik = false
	cekmece.position.z = CEK_KAPALI
	main.arayuz.odeme_kapat()
	_kart_topla()
	if main.dukkan.gorunum in ["odeme", "kart"]:
		main.dukkan.gec("kasa")
	tut = {}
	hal = "bos"
	m = null
	toplam = 0
	ekran_yaz()


# ---------- dokunma
func _yakin_esya(p: Vector2) -> Dictionary:
	var en := {}
	var enk := 1e9
	for e in esya:
		if e["okundu"] and e.get("torbada", false):
			continue
		var b: Vector3 = Veri.URUN[e["u"]]["b"]
		var o: Vector3 = (e["n"] as Node3D).global_position
		var c: Camera3D = main.dukkan.cam
		var mrk := c.unproject_position(o + Vector3(0, b.y * .5, 0))
		var r := maxf(c.unproject_position(o + Vector3(0, b.y, 0)).distance_to(c.unproject_position(o)), c.unproject_position(o + Vector3(b.x, 0, 0)).distance_to(c.unproject_position(o))) * .5 + 46.0
		var d := mrk.distance_to(p)
		if d < r and d < enk:
			enk = d
			en = e
	return en


func dokun(p: Vector2) -> void:
	_bas = p
	_on = p
	var dk: Dukkan = main.dukkan
	if hal in ["okut", "bos", "oto"] and dk.cam.unproject_position(tablet_n.position).distance_to(p) < 100:
		main.tablet.ac("")
		return
	if hal == "okut":
		var e := _yakin_esya(p)
		if not e.is_empty():
			if e.has("tw") and e["tw"]:
				e["tw"].kill()
			# otomatik tartıya giderken tutulan ürün oyuncunun elinde: tartı işi bırakılır
			e["tartida"] = false
			tut = e
			e["fark"] = dk.duzlem(p, Plane(Vector3.UP, Y + .14)) - (e["n"] as Node3D).position
			e["fark"].y = 0
			e["h"] = (e["n"] as Node3D).position + Vector3(0, .12, 0)
			Ses.cal("al")
			return
		var c := dk.cam.unproject_position(POSETLIK + Vector3(0, .15, 0))
		if c.distance_to(p) < 105:
			poset_ekle()
	elif hal == "kart":
		if kart and kart_h in ["cek", "temas"] and dk.cam.unproject_position(kart.position).distance_to(p) < 200:
			tut = {"n": kart, "tur": "kart"}
			tut["fark"] = dk.duzlem(p, Plane(Vector3.UP, Y + .14)) - kart.position
			Ses.cal("al")
	elif hal == "nakit":
		var t := dk.duzlem(p, Plane(Vector3.UP, Y + .02))
		for i in range(tabla.size() - 1, -1, -1):
			var n: Node3D = tabla[i]["n"]
			var b := Vector2(.17, .09) if Dil.kagit_mi(int(tabla[i]["v"])) else Vector2(.055, .055)
			if absf(t.x - n.position.x) < b.x and absf(t.z - n.position.z) < b.y:
				para_al(i)
				return
		var q := dk.duzlem(p, Plane(Vector3.UP, CEK_Y - .05)) - cekmece.position
		for i in Veri.PARALAR.size():
			var h := hucre(i)
			var b := Vector2(.93 / Dil.kagit_sayisi(), .16) if i < Dil.kagit_sayisi() else Vector2(_goz_en() / 2, .12)
			if absf(q.x - h.x) <= b.x and absf(q.z - h.z) <= b.y:
				var g := Gorsel.para(Veri.PARALAR[i])
				g.position = cekmece.position + h + Vector3(0, .05, 0)
				g.scale = Vector3.ONE * 1.15
				add_child(g)
				tut = {"n": g, "tur": "para", "v": Veri.PARALAR[i]}
				return


func surukle(p: Vector2) -> void:
	_on = p
	if not tut.has("n"):
		return
	var dk: Dukkan = main.dukkan
	if tut["tur"] == "esya":
		var h := dk.duzlem(p, Plane(Vector3.UP, Y + .14)) - (tut["fark"] as Vector3)
		tut["h"] = Vector3(clampf(h.x, -2.0, 1.5), Y + .13, clampf(h.z, -.55, .55))
	elif tut["tur"] == "kart":
		_kart_surukle(dk.duzlem(p, Plane(Vector3.UP, Y + .14)) - (tut["fark"] as Vector3) * Vector3(1, 0, 1))
	else:
		(tut["n"] as Node3D).position = dk.duzlem(p, Plane(Vector3.UP, Y + .10))


## Parmak okuyucuya (ekranda sağa) doğru yeterince kaydı mı
func _fiske(p: Vector2) -> bool:
	var c: Camera3D = main.dukkan.cam
	var yon := (c.unproject_position(Vector3(1, Y, 0)) - c.unproject_position(Vector3(0, Y, 0))).normalized()
	return (p - _bas).dot(yon) > 90.0


func birakildi(p: Vector2) -> void:
	if not tut.has("n"):
		return
	var e := tut
	tut = {}
	if e["tur"] == "kart":
		if hal == "kart" and kart_h in ["cek", "temas"]:
			temas = 0.0
			if kart_h == "cek" and kart_bas > 0.0:
				pos_yaz(Veri.tl(toplam), Dil.t("Aşağıya kadar çek"))
			_kart_eve()
		return
	if e["tur"] == "para":
		var n: Node3D = e["n"]
		var dk: Dukkan = main.dukkan
		var t := dk.duzlem(p, Plane(Vector3.UP, Y + .02)) - TABLA
		# çekmeceye dokunmak ya da tablaya sürüklemek: ikisi de koyar
		if p.distance_to(_bas) < 40 or (absf(t.x) < .75 and t.z < .32):
			para_koy(e["v"], n.position)
		n.queue_free()
		return
	# el tipi okuyucu: paketli ürüne bir kez dokunmak yeter, ürün okuyucudan kendisi geçer
	if not e["okundu"] and not Gorsel.kg(e["u"]) and p.distance_to(_bas) < 40 and el_tipi():
		_el_okut(e)
		return
	# ürün dokunarak değil kaydırarak okunur: okuyucunun üstüne taşındıysa
	# ya da parmak okuyucuya doğru hızlıca kaydırıldıysa (fiske) okut
	if not e["okundu"] and Gorsel.kg(e["u"]):
		pass
	elif not e["okundu"] and ((e["h"] as Vector3).x > -.10 or _fiske(p)):
		_tara(e)
	if e["okundu"]:
		_torbaya(e)
	elif elle == e:
		_git(e, ELLE_YER)
	else:
		_git(e, e["ev"])
		Ses.cal("birak")
