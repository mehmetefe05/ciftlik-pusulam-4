class_name Raf
extends Node3D
## Raf ve dolap sahneleri: koliyi aç, ürünü gözüne sürükle.

const KOLI_N := 6
var main: Node
var koli := {}   # görünüm -> [{kok, u, acik, kapak, ic}]
var tut := {}
var parlak: MeshInstance3D
var _pm: StandardMaterial3D


func kur(mn: Node) -> void:
	main = mn
	for v: String in Dukkan.raflar():
		koli[v] = []
	for v: String in koli:
		for i in KOLI_N:
			var k := Node3D.new()
			k.position = Vector3(-1.07 + i * .428, .565, 0)
			main.dukkan.araba[v].add_child(k)
			koli[v].append({"kok": k, "u": "", "acik": false})
	_pm = StandardMaterial3D.new()
	_pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pm.albedo_color = Color(1, .85, .25, .38)
	_pm.no_depth_test = false
	parlak = Gorsel.yuzey(Vector2.ONE, Vector3.ZERO, _pm, self)
	parlak.visible = false
	yenile()


func gorunum(u: String) -> String:
	var i := Durum.yuva_bul(u)
	return Veri.birim(i)["gor"] if i >= 0 else ""


func eksik(u: String) -> int:
	return Veri.kapasite(u) - Durum.rafta(u) if Durum.yuva_bul(u) >= 0 else 0


## Yalnızca yeri olan ürünlerin kolileri arabaya dizilir, en boş göz önce
func yenile() -> void:
	for v: String in koli:
		var duran := []
		for k: Dictionary in koli[v]:
			if k["u"] != "" and (int(Durum.depo.get(k["u"], 0)) <= 0 or eksik(k["u"]) <= 0 or gorunum(k["u"]) != v):
				_kaldir(k)
			if k["u"] != "":
				duran.append(k["u"])
		var aday := []
		for u: String in Durum.urunler:
			if gorunum(u) == v and not duran.has(u) and int(Durum.depo.get(u, 0)) > 0 and eksik(u) > 0:
				aday.append(u)
		aday.sort_custom(func(a: String, b: String) -> bool: return float(eksik(a)) / Veri.kapasite(a) > float(eksik(b)) / Veri.kapasite(b))
		for k: Dictionary in koli[v]:
			if k["u"] == "" and not aday.is_empty():
				_koy(k, aday.pop_front())


func bekleyen_hepsi() -> Dictionary:
	# tüm reyonların boş göz sayısı tek geçişte
	var d := {}
	for i in Durum.yuvalar.size():
		var y: Dictionary = Durum.yuvalar[i]
		if y["urun"] != "" and int(y["adet"]) == 0:
			var g: String = Veri.birim(i)["gor"]
			d[g] = int(d.get(g, 0)) + 1
	return d


func bekleyen(v: String) -> int:
	var n := 0
	for i in Durum.yuvalar.size():
		if Durum.yuvalar[i]["urun"] != "" and Veri.birim(i)["gor"] == v and int(Durum.yuvalar[i]["adet"]) == 0:
			n += 1
	return n


func _kaldir(k: Dictionary) -> void:
	k["u"] = ""
	for c in (k["kok"] as Node).get_children():
		c.queue_free()


func _koy(k: Dictionary, u: String) -> void:
	_kaldir(k)
	k["u"] = u
	k["acik"] = false
	var kok: Node3D = k["kok"]
	var kutu := Gorsel.esya("koli")
	kok.add_child(kutu)
	var et := _etiket(u, kok)
	if Veri.URUN[u]["yer"] == "ekmek":
		et.visible = false
	var kap := Node3D.new()
	Gorsel.kutu(Vector3(.39, .012, .31), Vector3(0, .222, 0), Gorsel.duz(Gorsel.RENK["cuval"], .8), kap)
	Gorsel.kutu(Vector3(.395, .003, .05), Vector3(0, .229, 0), Gorsel.duz(Color("d9b98a"), .25), kap)
	kok.add_child(kap)
	k["kapak"] = kap
	var ic := Node3D.new()
	ic.visible = false
	kok.add_child(ic)
	var b: Vector3 = Veri.URUN[u]["b"]
	var s := minf(1.0, minf(.17 / b.x, .26 / b.z)) if b.x > .17 else 1.0
	for q in 2:
		var g := Gorsel.urun(u)
		g.scale = Vector3.ONE * s
		g.position = Vector3(-.09 + q * .18, maxf(.02, .30 - b.y * s), 0)
		g.rotation.y = -.1 + q * .2
		ic.add_child(g)
	k["ic"] = ic
	if Veri.URUN[u]["yer"] == "ekmek":
		# fırından açık kasayla gelir
		k["acik"] = true
		kap.visible = false
		ic.visible = true
	kok.scale = Vector3.ONE * .01
	create_tween().tween_property(kok, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kolinin önünde ürünün ön yüzü
func _etiket(u: String, kok: Node3D) -> MeshInstance3D:
	var b: Vector3 = Veri.URUN[u]["b"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(Dil.doku("urun/" + u))
	m.roughness = .6
	var o := b.x / b.y
	if m.albedo_texture.get_width() > 600:
		var v: Vector2 = {"gazoz": Vector2(.48, .40), "su": Vector2(.45, .35), "deterjan": Vector2(.22, .56), "kola": Vector2(.38, .34), "yag": Vector2(.44, .40), "kolonya": Vector2(.46, .40)}.get(u, Vector2(.16, .72))
		m.uv1_scale = Vector3(.34, v.y, 1)
		m.uv1_offset = Vector3(.33, v.x, 0)
		o = 1.5
	elif o > 1.0:
		m.uv1_scale = Vector3(1, 1.0 / o, 1)
	else:
		m.uv1_scale = Vector3(minf(.6875, o), 1, 1)
	var s := Vector2(.17, .17 / o) if o > 1.0 else Vector2(.165 * o, .165)
	return Gorsel.yuzey(s, Vector3(0, .112, .156), m, kok)


func koli_ac(k: Dictionary) -> void:
	k["acik"] = true
	Ses.cal("koli")
	var kap: Node3D = k["kapak"]
	var tw := kap.create_tween().set_parallel()
	tw.tween_property(kap, "position", Vector3(0, .35, -.25), .25)
	tw.tween_property(kap, "rotation:x", -1.4, .25)
	tw.tween_property(kap, "scale", Vector3.ONE * .05, .25).set_delay(.12)
	tw.chain().tween_callback(kap.hide)
	(k["ic"] as Node3D).visible = true


func koli_bul(p: Vector2) -> Dictionary:
	var v: String = main.dukkan.gorunum
	if not koli.has(v):
		return {}
	var c: Camera3D = main.dukkan.cam
	for k: Dictionary in koli[v]:
		if k["u"] == "":
			continue
		var kok: Node3D = k["kok"]
		var a := c.unproject_position(kok.to_global(Vector3(-.24, .0, .16)))
		var b := c.unproject_position(kok.to_global(Vector3(.24, .34, .0)))
		if Rect2(minf(a.x, b.x), minf(a.y, b.y), absf(a.x - b.x), absf(a.y - b.y)).grow(14).has_point(p):
			return k
	return {}


## Parmağın gösterdiği raf gözü (öndeki eşyalar engellemez: raf düzlemiyle kesişim)
func yuva_bul(p: Vector2) -> int:
	var v: String = main.dukkan.gorunum
	var en := -1
	var enk := 1e9
	for i in Durum.yuvalar.size():
		var bb := Veri.birim(i)
		if bb["gor"] != v or not Durum.birim_acik(bb["ad"]):
			continue
		var t: Transform3D = main.dukkan.yuva_yeri(i)
		var h := t.affine_inverse() * (main.dukkan as Dukkan).duzlem(p, Plane(t.basis.z, t.origin))
		var b: Vector2 = main.dukkan.yuva_boyut(i)
		var dx := maxf(0, absf(h.x) - b.x / 2)
		var dy := maxf(0, maxf(-.07 - h.y, h.y - b.y))
		var d := dx + dy
		if d < .06 and d < enk:
			enk = d
			en = i
	return en


func dokun(p: Vector2) -> void:
	var k := koli_bul(p)
	if not k.is_empty():
		if not k["acik"]:
			koli_ac(k)
			main.koli_acildi()
		_tut_bas(k["u"], p, -1)
		return
	var bos: String = main.dukkan.bos_birim(p)
	if bos != "":
		main.tablet.ac("gelistir")
		return
	var y := yuva_bul(p)
	if y >= 0 and Durum.yuvalar[y]["urun"] != "" and int(Durum.yuvalar[y]["adet"]) > 0:
		_tut_bas(Durum.yuvalar[y]["urun"], p, y)


func _tut_bas(u: String, p: Vector2, yuva: int) -> void:
	var g := Node3D.new()
	var b: Vector3 = Veri.URUN[u]["b"]
	for i in (3 if yuva < 0 else 1):
		var x := Gorsel.urun(u)
		x.position = Vector3((i - 1) * b.x * .55 if yuva < 0 else 0.0, -b.y / 2 + (.03 if i == 1 else 0.0), .04 if i == 1 else 0.0)
		x.rotation.z = -(i - 1) * .12 if yuva < 0 else 0.0
		g.add_child(x)
	g.rotation.y = (main.dukkan.araba[main.dukkan.gorunum] as Node3D).rotation.y
	add_child(g)
	tut = {"n": g, "u": u, "yuva": yuva, "bas": p}
	Ses.cal("al")
	surukle(p)


func surukle(p: Vector2) -> void:
	if not tut.has("n"):
		return
	var dz: Plane = main.dukkan.dizme_duzlem(main.dukkan.gorunum)
	(tut["n"] as Node3D).position = (main.dukkan as Dukkan).duzlem(p, dz)
	var y := yuva_bul(p)
	var ok: bool = y >= 0 and uygun(tut["u"], y) and not (tut["yuva"] == y)
	parlak.visible = true
	var hedef := y if ok else Durum.yuva_bul(tut["u"])
	_pm.albedo_color = Color(.35, 1, .45, .42) if ok and y == Durum.yuva_bul(tut["u"]) else (Color(.4, .8, 1, .42) if ok else Color(1, .85, .25, .30))
	var t: Transform3D = main.dukkan.yuva_yeri(hedef)
	var b: Vector2 = main.dukkan.yuva_boyut(hedef)
	parlak.transform = Transform3D(t.basis.scaled(Vector3(1, 1, 1)), t.origin + t.basis.z * .02 + Vector3(0, b.y / 2, 0))
	parlak.scale = Vector3(b.x, b.y, 1)


func uygun(u: String, y: int) -> bool:
	return Veri.birim(y)["yer"] == Veri.URUN[u]["yer"]


func birakildi(p: Vector2) -> void:
	if not tut.has("n"):
		return
	var e := tut
	tut = {}
	parlak.visible = false
	var y := yuva_bul(p)
	var u: String = e["u"]
	var kendi := Durum.yuva_bul(u)
	(e["n"] as Node).queue_free()
	# koliye dokunup bırakmak da kendi gözüne koyar (kolay yol)
	if int(e["yuva"]) < 0 and p.distance_to(e["bas"]) < 30:
		return
	if y < 0 or not uygun(u, y) or y == int(e["yuva"]):
		return
	if y != kendi:
		# gözleri değiştir: dükkânı kendi düzenine göre kur
		var t: Dictionary = Durum.yuvalar[y]
		Durum.yuvalar[y] = Durum.yuvalar[kendi]
		Durum.yuvalar[kendi] = t
		Durum.yb_sifirla()
		main.dukkan.yuva_kur(y)
		main.dukkan.yuva_kur(kendi)
		main.dukkan.etiket_yaz()
	if int(e["yuva"]) < 0:
		doldur(u)
	else:
		Ses.cal("birak")


func doldur(u: String, sessiz: bool = false) -> int:
	var i := Durum.yuva_bul(u)
	if i < 0:
		return 0
	var n := mini(6, mini(eksik(u), int(Durum.depo.get(u, 0))))
	if n <= 0:
		return 0
	Durum.yuvalar[i]["adet"] = int(Durum.yuvalar[i]["adet"]) + n
	Durum.depo[u] = int(Durum.depo[u]) - n
	main.dukkan.yuva_say(i, true)
	if sessiz:
		main.raf_doldu("")
		yenile()
		return n
	Ses.cal("birak", .9)
	get_tree().create_timer(.09).timeout.connect(func() -> void: Ses.cal("birak", 1.1))
	main.arayuz.ucan(Dil.t("+%d %s") % [n, Veri.URUN[u]["ad"]], Color("bfffb0"), main.dukkan.yuva_yeri(i).origin + Vector3(0, .3, 0))
	main.raf_doldu(u)
	yenile()
	return n
