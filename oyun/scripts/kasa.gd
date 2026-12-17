class_name Kasa
extends Node3D
## Kasa sahnesi: bant, barkod okutma, poşet, para üstü çekmecesi ve POS.

const Y := Veri.TEZGAH_Y
const CEK_Y := .83
const CEK_KAPALI := -.02
const CEK_ACIK := .56
const TABLA := Vector3(.10, Y, .16)
const POSETLIK := Vector3(1.28, .93, -.30)
const TORBA := Vector3(.78, Y - .01, -.02)

var main: Node
var m: Musteri
var hal := "bos"                 # bos, okut, nakit, kart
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
var tabak: Node3D
var ekran_vp: SubViewport
var ekran_l: Label
var ekran_t: Label
var lazer: StandardMaterial3D
var bant: StandardMaterial3D
var musteri_para: Array[Node3D] = []
var _bant_hiz := 0.0
var rng := RandomNumberGenerator.new()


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
	var pl := Gorsel.esya("posetlik")
	pl.position = POSETLIK
	pl.scale = Vector3.ONE * 1.35
	add_child(pl)
	var im := StandardMaterial3D.new()
	im.albedo_texture = load("res://tex/ik_poset.png")
	im.albedo_color = Color("c62a1f")
	im.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Gorsel.yuzey(Vector2(.10, .10), Vector3(0, .115, .034), im, pl)
	# bant
	bant = StandardMaterial3D.new()
	bant.albedo_texture = _bant_doku()
	bant.roughness = .75
	bant.uv1_scale = Vector3(8, 1, 1)
	Gorsel.yuzey(Vector2(1.55, .62), Vector3(-1.165, Y + .002, -.02), bant, self, Vector3(-90, 0, 0))
	# okuyucu camı
	Gorsel.yuzey(Vector2(.46, .60), Vector3(0, Y - .003, -.02), Gorsel.duz(Color(.05, .06, .08), .08), self, Vector3(-90, 0, 0))
	lazer = StandardMaterial3D.new()
	lazer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lazer.albedo_color = Color(1, .12, .08)
	for i in 3:
		var k := Gorsel.kutu(Vector3(.36, .002, .010), Vector3(0, Y, -.02), lazer, self)
		k.rotation_degrees.y = -35 + i * 35
	# tezgâh süsleri
	var v := Gorsel.kutu(Vector3(.24, .03, .30), Vector3(1.93, .945, .40), Gorsel.duz(Color("1f3d2d"), .7), self)
	v.rotation_degrees.y = 14
	Gorsel.yuzey(Vector2(.238, .298), Vector3(0, .0165, 0), Gorsel.resim("veresiye", .7), v, Vector3(-90, 0, 0))
	var c := Gorsel.esya("cay_bardagi")
	c.position = Vector3(1.60, .93, .42)
	c.scale = Vector3.ONE * 1.3
	add_child(c)
	# çekmece
	cekmece = Node3D.new()
	cekmece.position = Vector3(0, CEK_Y, CEK_KAPALI)
	cekmece.add_child(Gorsel.esya("cekmece"))
	add_child(cekmece)
	rng.seed = 11
	for i in 9:
		var d: int = Veri.PARALAR[i]
		var h := hucre(i)
		for k in (7 if i < 6 else 9):
			var p := Gorsel.para(d)
			if i < 6:
				p.position = h + Vector3(rng.randf_range(-.004, .004), -.095 + k * .007, rng.randf_range(-.02, .02) + .02)
				p.rotation.y = rng.randf_range(-.05, .05)
				p.scale = Vector3(.97, 1, 1.35)
			else:
				p.position = h + Vector3(rng.randf_range(-.17, .17), -.11 + k * .006, rng.randf_range(-.05, .05))
				p.rotation = Vector3(rng.randf_range(-.15, .15), rng.randf_range(-.6, .6), rng.randf_range(-.15, .15))
				p.scale = Vector3.ONE * 1.15
			cekmece.add_child(p)
	cekmece.visible = false
	# para üstü tablası
	tabak = Node3D.new()
	tabak.position = TABLA
	Gorsel.kutu(Vector3(.80, .012, .40), Vector3(0, .006, 0), Gorsel.resim("ahsap", .55), tabak)
	Gorsel.kutu(Vector3(.74, .004, .34), Vector3(0, .013, 0), Gorsel.duz(Color("1f5a43"), .9), tabak)
	tabak.visible = false
	add_child(tabak)
	ekran_yaz()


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
	ekran_t.text = ust_yazi if ust_yazi != "" else ("TOPLAM" if hal != "bos" else "HOŞ GELDİNİZ")
	ekran_l.text = Veri.tl(toplam)
	ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func hucre(i: int) -> Vector3:
	if i < 6:
		return Vector3(-.93 + (i + .5) * .31, 0, .15)
	return Vector3(-.93 + (i - 6 + .5) * .62, 0, .41)


func _process(delta: float) -> void:
	if _bant_hiz > 0.0:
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
		if not tut["okundu"] and n.position.x > -.14 and absf(n.position.z) < .75:
			_okut(tut)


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
	_bant_hiz = 1.6
	for i in n:
		var u: String = m.sepet[i]
		var g := Gorsel.urun(u)
		var ev := Vector3(-.50 - .33 * i, Y + .003, -.03) if n <= 4 else Vector3(-.50 - .34 * (i / 2) - .06 * (i % 2), Y + .003, .12 if i % 2 == 0 else -.20)
		g.position = ev + Vector3(-1.5, 0, 0)
		g.rotation.y = rng.randf_range(-.12, .12)
		add_child(g)
		var tw := create_tween()
		tw.tween_property(g, "position", ev, .75 + i * .05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		esya.append({"n": g, "u": u, "okundu": false, "ev": ev, "tur": "esya", "h": ev, "i": i, "tw": tw})
	ekran_yaz()


func kalan() -> int:
	var k := 0
	for e in esya:
		if not e["okundu"]:
			k += 1
	return k


func _okut(e: Dictionary) -> void:
	e["okundu"] = true
	toplam += int(Veri.URUN[e["u"]]["satis"])
	Ses.cal("bip")
	lazer.albedo_color = Color(2.2, 1.2, .9)
	create_tween().tween_property(lazer, "albedo_color", Color(1, .12, .08), .25)
	main.arayuz.ucan(Veri.tl(Veri.URUN[e["u"]]["satis"]), Color("ffe27a"), e["n"].global_position + Vector3(0, .35, 0))
	ekran_yaz()
	main.okutuldu(e["u"])
	_bant_hiz = .7
	# bant ilerler
	var i := 0
	for o in esya:
		if not o["okundu"]:
			o["ev"].x = -.50 - .33 * i if esya.size() <= 4 else -.50 - .34 * (i / 2) - .06 * (i % 2)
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
	ekran_yaz("POŞET +0,25")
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
	main.arayuz.ucan("+0,25 TL poşet", Color("ffe27a"), POSETLIK + Vector3(0, .4, 0))


# ---------- ödeme
func odeme_al() -> void:
	if hal != "okut" or kalan() > 0:
		return
	if m.poset_ister and not poset:
		hata = true
		main.arayuz.soyle(m, "Poşet istemiştim ama… neyse, bir tane alıyorum.", true)
		main.zarar(Veri.POSET_UCRETI, "Poşet unutuldu")
	elif poset and not m.poset_ister:
		hata = true
		toplam -= Veri.POSET_UCRETI
		main.arayuz.soyle(m, "Poşet istememiştim ki!", true)
	if m.kartla:
		hal = "kart"
		ekran_yaz()
		main.arayuz.pos_ac(toplam)
		return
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
		main.arayuz.soyle(m, "Tam para veriyorum, üstü kalsın demeye gerek yok!")
		await get_tree().create_timer(1.0).timeout
		if hal == "nakit" and ustu == 0:
			_bitir(0)
		return
	cekmece.visible = true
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
	if v >= 500:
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
	Ses.cal("kagit" if v >= 500 else "madeni", rng.randf_range(.93, 1.08))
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
		m.sabir = maxf(.05, m.sabir - .12)
		main.arayuz.soyle(m, "Eksik verdin, %s daha olacak." % Veri.tl(ustu - t), true)
		return
	_bitir(t - ustu)


func pos_onay(tutar: int) -> void:
	if hal != "kart":
		return
	if tutar > toplam:
		hata = true
		Ses.cal("hata")
		m.sabir = maxf(.05, m.sabir - .12)
		main.arayuz.soyle(m, "Fazla yazdın! Toplam %s." % Veri.tl(toplam), true)
		return
	if tutar < toplam:
		hata = true
	Ses.cal("pos_tamam")
	_bitir(toplam - tutar)


## kayip: fazla verilen para üstü ya da POS'a eksik yazılan tutar
func _bitir(kayip: int) -> void:
	if kayip > 0:
		hata = true
	var mu := m
	var net := toplam - kayip
	hal = "bos"
	m = null
	main.arayuz.odeme_kapat()
	for p in musteri_para:
		var tw := create_tween()
		tw.tween_property(p, "position", Vector3(0, CEK_Y - .05, .7) if cekmece.visible else Vector3(.9, Y, .5), .25)
		tw.tween_callback(p.queue_free)
	musteri_para.clear()
	for d in tabla:
		var tw := create_tween()
		tw.tween_property(d["n"], "position", Vector3(-.05, 1.1, -.85), .28)
		tw.tween_callback((d["n"] as Node).queue_free)
	tabla.clear()
	tabak.visible = false
	if cekmece.visible:
		var tw := create_tween()
		tw.tween_property(cekmece, "position:z", CEK_KAPALI, .3)
		tw.tween_callback(func() -> void: cekmece.visible = false)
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
	if main.dukkan.gorunum == "odeme":
		main.dukkan.gec("kasa")
	main.satis_bitti(mu, net, kayip, hata)
	toplam = 0
	ekran_yaz()


## Müşteri sabrı bitince kasadan ayrılır: ürünler rafa döner
func birak() -> void:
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
	cekmece.visible = false
	cekmece.position.z = CEK_KAPALI
	main.arayuz.odeme_kapat()
	if main.dukkan.gorunum == "odeme":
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
	if hal == "okut":
		var e := _yakin_esya(p)
		if not e.is_empty():
			if e.has("tw") and e["tw"]:
				e["tw"].kill()
			tut = e
			e["fark"] = dk.duzlem(p, Plane(Vector3.UP, Y + .14)) - (e["n"] as Node3D).position
			e["fark"].y = 0
			e["h"] = (e["n"] as Node3D).position + Vector3(0, .12, 0)
			Ses.cal("al")
			return
		var c := dk.cam.unproject_position(POSETLIK + Vector3(0, .15, 0))
		if c.distance_to(p) < 105:
			poset_ekle()
	elif hal == "nakit":
		var t := dk.duzlem(p, Plane(Vector3.UP, Y + .02))
		for i in range(tabla.size() - 1, -1, -1):
			var n: Node3D = tabla[i]["n"]
			var b := Vector2(.17, .09) if int(tabla[i]["v"]) >= 500 else Vector2(.055, .055)
			if absf(t.x - n.position.x) < b.x and absf(t.z - n.position.z) < b.y:
				para_al(i)
				return
		var q := dk.duzlem(p, Plane(Vector3.UP, CEK_Y - .05)) - cekmece.position
		for i in 9:
			var h := hucre(i)
			var b := Vector2(.155, .16) if i < 6 else Vector2(.31, .12)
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
	else:
		(tut["n"] as Node3D).position = dk.duzlem(p, Plane(Vector3.UP, Y + .10))


func birakildi(p: Vector2) -> void:
	if not tut.has("n"):
		return
	var e := tut
	tut = {}
	if e["tur"] == "para":
		var n: Node3D = e["n"]
		var dk: Dukkan = main.dukkan
		var t := dk.duzlem(p, Plane(Vector3.UP, Y + .02)) - TABLA
		# çekmeceye dokunmak ya da tablaya sürüklemek: ikisi de koyar
		if p.distance_to(_bas) < 40 or (absf(t.x) < .75 and t.z < .32):
			para_koy(e["v"], n.position)
		n.queue_free()
		return
	# hızlı kaydırma: parmak okuyucuyu geçtiyse okut
	if not e["okundu"] and (e["h"] as Vector3).x > -.10:
		_okut(e)
	if e["okundu"]:
		_torbaya(e)
	else:
		_git(e, e["ev"])
		Ses.cal("birak")
