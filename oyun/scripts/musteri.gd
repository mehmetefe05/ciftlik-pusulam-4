class_name Musteri
extends Node3D
## Bir müşteri: yürür, raftan alır, sıraya girer, öder, çıkar. Animasyon iskeletten canlı hesaplanır.

const KASA_YER := Vector3(-.05, 0, -1.02)
const SIRA := [Vector3(-1.05, 0, -1.55), Vector3(-1.95, 0, -2.0), Vector3(-1.5, 0, -3.0), Vector3(-.6, 0, -3.5)]
## Arabalı sırada araba boyu kadar ara
const SIRA_A := [Vector3(-1.25, 0, -1.75), Vector3(-2.25, 0, -2.55), Vector3(-1.75, 0, -3.8), Vector3(-.55, 0, -4.3)]


static func sira_yeri(i: int) -> Vector3:
	var a := Durum.var_mi("araba")
	var l: Array = SIRA_A if a else SIRA
	return l[mini(i, 3)] + Vector3(.25 * maxi(0, i - 3), 0, -(1.2 if a else .8) * maxi(0, i - 3))

var tip: Dictionary
var ad := ""
var hergunku := false
var telefonla := false
var veresiye := false
var ozel := ""
var kilo := {}               # manav ürünü -> alınan kilo
## Fiyata bakarak karar (alim_karari.gd): bütçe -1 ise karar vermez (hikâye müşterisi, özel sipariş)
var butce := -1
var harcanan := 0
var vazgecti := 0
var _onayli := {}            # ikame olarak seçilen ürün: rafa varınca yeniden tartılmaz
var son_pahali := ""
var ozel_soz := ""
var liste: Array[String] = []
var sepet: Array[String] = []
var yokluk := 0
var hal := "gez"       # gez, al, sira, kasa, cik
var sabir := 1.0
var sabir_sure := 60.0
var poset_ister := false
var kartla := false
var sure := 0.0
var kizgin := false
var main: Node
var boy := 1.55
var _yol: Array[Vector3] = []
var _isk: Skeleton3D
var _kem := {}
var _faz := 0.0
var _yuru := 0.0
var _uzan := 0.0
var _bekle := 0.0
var _hedef := -1
var _bak := Vector3(0, 0, 1)
var _sepet_n: Node3D
var _tasi := 0.0
var mat: StandardMaterial3D


func kur(t: Dictionary, r: RandomNumberGenerator) -> void:
	tip = t
	var s := (load("res://models/karakter/%s.glb" % t.get("glb", t["model"])) as PackedScene).instantiate()
	add_child(s)
	scale = Vector3.ONE * float(t["olcek"])
	boy = 1.58 * float(t["olcek"])
	_isk = s.find_children("*", "Skeleton3D", true, false)[0]
	for i in _isk.get_bone_count():
		_kem[_isk.get_bone_name(i)] = i
	var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	# iskeletli modelin sınır kutusu bayatlayınca karakter birden kaybolmasın
	m.extra_cull_margin = 1.6
	mat = StandardMaterial3D.new()
	mat.albedo_texture = _palet(t["model"], r)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .62
	mat.metallic_specular = .35
	m.material_override = mat
	var g := Gorsel.golge(.34)
	g.position.y = .012
	add_child(g)
	_sepet_n = Node3D.new()
	_sepet_n.add_child(Gorsel.esya("sepet"))
	_sepet_n.position = Vector3(0, .86, .31)
	_sepet_n.visible = false
	add_child(_sepet_n)
	position = dis()
	sabir_sure = 58.0 * float(t["sabir"]) * (1.2 if Durum.var_mi("klima") else 1.0)
	if Durum.var_mi("araba") and not t.has("is"):
		_araba_kur()
	ad = t["adlar"][r.randi() % t["adlar"].size()]


## Market arabası: sepetin yerine önde itilen araba
var araba := false
const ARABA_HIZ := 1.25


## Markete girince kapının yanındaki arabalardan birini alır, kasada bırakır
var arabali := false
var _araba_n: Node3D
var _park_bekle := false


static func araba_model() -> Node3D:
	# tel sepetli market arabası (tools/blender_dukkan.py market_araba)
	var a := Node3D.new()
	a.add_child(Gorsel.esya("market_araba"))
	return a


func _araba_kur() -> void:
	araba = true


func _araba_al() -> void:
	_park_bekle = false
	if not main.dukkan.park_al():
		return
	arabali = true
	_araba_n = araba_model()
	_araba_n.position = Vector3(0, 0, .46)
	_araba_n.visible = not _soluk
	add_child(_araba_n)
	_sepet_n.position = Vector3(0, .52, .50)
	_sepet_n.scale = Vector3.ONE * 1.2
	_sepet_n.get_child(0).visible = false


## Çıkarken elinde alışveriş: poşet ya da bez torba
var torba := ""
var _torba_n: Node3D
## Torbanın sapı sağ elin içinde (karakter +z'ye bakar, sağ eli -x'te; el ucu ~(-.235, .61, .04)).
## Geniş yüzü yürüme yönüne paralel: bacağa girmez
const TORBA_EL := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-.235, .585, .04))
var _torba_t0 := Transform3D.IDENTITY   # eldeki torbanın duruş yeri (sallanma buna göre)
var _isk_kok := Basis.IDENTITY           # karakterin yönü iskelet uzayında
var _torba_sal := 0.0


func torba_al(poset: bool) -> void:
	if sepet.is_empty() or torba != "":
		return
	torba = "poset" if poset else "bez"
	var t := Node3D.new()
	t.name = "torba"
	_torba_n = t
	if poset:
		var b := Gorsel.duz(Color(.96, .96, .94), .6)
		Gorsel.kutu(Vector3(.24, .26, .12), Vector3(0, -.13, 0), b, t)
		Gorsel.kutu(Vector3(.25, .02, .125), Vector3(0, -.13, 0), Gorsel.duz(Color("b3261e"), .5), t)
		for s: int in [-1, 1]:
			Gorsel.kutu(Vector3(.012, .08, .012), Vector3(s * .06, .03, 0), b, t)
	else:
		var b := Gorsel.duz(Color(.80, .70, .52), .95)
		Gorsel.kutu(Vector3(.26, .28, .09), Vector3(0, -.15, 0), b, t)
		Gorsel.kutu(Vector3(.015, .17, .015), Vector3(0, .02, 0), Gorsel.duz(Color(.55, .42, .28), .9), t)
	_torba_yer()


## Arabalıysa torba arabanın içinde, değilse elinde
func _torba_yer() -> void:
	if _torba_n == null:
		return
	if _torba_n.get_parent():
		_torba_n.get_parent().remove_child(_torba_n)
	if arabali:
		_torba_n.position = Vector3(0, .82, .05)
		_araba_n.add_child(_torba_n)
	elif _isk and _kem.has("onkol_R") and is_inside_tree():
		# poşet ön kol kemiğine bağlı: el nereye giderse poşet de oraya
		var ba := _isk.get_node_or_null("torba_el") as BoneAttachment3D
		if ba == null:
			ba = BoneAttachment3D.new()
			ba.name = "torba_el"
			_isk.add_child(ba)
			ba.bone_name = "onkol_R"
		var hedef := _isk.global_transform.affine_inverse() * global_transform * TORBA_EL
		var tr := _isk.get_bone_global_rest(_kem["onkol_R"]).affine_inverse() * hedef
		_torba_n.transform = tr
		_torba_t0 = tr
		_isk_kok = hedef.basis.orthonormalized() * TORBA_EL.basis.inverse()
		ba.add_child(_torba_n)
	else:
		_torba_n.transform = TORBA_EL
		add_child(_torba_n)


## Kasada araba yana çekilir; çıkarken girişteki yerine bırakılır
func araba_yana(yan: bool) -> void:
	if not arabali:
		return
	_araba_n.position = Vector3(.66, 0, .05) if yan else Vector3(0, 0, .46)
	_araba_n.rotation.y = 0.0


func araba_birak() -> void:
	if not arabali:
		return
	arabali = false
	# araba bırakılınca torba arabadan ele geçer (eskiden gövdeye sabitlenip havada kalıyordu)
	if _torba_n and _torba_n.get_parent() == _araba_n:
		_torba_yer()
	_araba_n.queue_free()
	_araba_n = null
	main.dukkan.park_degis(-1)
	_sepet_n.position = Vector3(0, .86, .31)
	_sepet_n.scale = Vector3.ONE
	_sepet_n.get_child(0).visible = true


func _palet(md: String, r: RandomNumberGenerator) -> ImageTexture:
	var im := Image.create(16, 1, false, Image.FORMAT_RGB8)
	var p: Array = Renkler.P[md]
	for i in 16:
		im.set_pixel(i, 0, Color(p[i]) if i < p.size() else Color.WHITE)
	# aynı kişi her gün başka renk giyinebilsin (tanıdık yüz değişmez)
	if r.randf() < (.6 if not tip.has("saat") else .2) and not tip.has("is"):
		var c := Color(p[2])
		c.h = fposmod(c.h + r.randf_range(.12, .8), 1.0)
		im.set_pixel(2, 0, c)
		im.set_pixel(10, 0, c.darkened(.3))
	# müdavim olmayanların saç, alt giysi ve aksesuar rengi de değişir
	if not tip.has("saat") and not tip.has("is") and md != "nine":
		if r.randf() < .5:
			var sc := Color(["2b1c14", "4a2a18", "7a4a24", "1a1614", "a8622a", "5c5650"][r.randi() % 6])
			im.set_pixel(1, 0, sc)
			im.set_pixel(11, 0, sc.darkened(.2))
		if r.randf() < .5:
			var al := Color(p[3])
			al.h = fposmod(al.h + r.randf(), 1.0)
			im.set_pixel(3, 0, al)
		if r.randf() < .6:
			var ak := Color(p[8])
			ak.h = fposmod(ak.h + r.randf(), 1.0)
			im.set_pixel(8, 0, ak)
	return ImageTexture.create_from_image(im)


static func kapi() -> Vector3:
	if Durum.mekan == "market":
		return Vector3(8.2, 0, 1.5)   # giriş kasaların yanında (vitrin tarafı)
	return Vector3(2.45, 0, Durum.on_z() + .5)


static func dis() -> Vector3:
	if Durum.mekan == "market":
		return Vector3(8.2, 0, 3.8)
	return Vector3(2.45, 0, Durum.on_z() - 1.2)


static func sokak() -> Vector3:
	if Durum.mekan == "market":
		return Vector3(-14 if randf() < .5 else 15, 0, 4.4)
	return Vector3(-6 if randf() < .5 else 8, 0, Durum.on_z() - 1.4)


func git(yol: Array[Vector3]) -> void:
	if Dukkan.market():
		# markette raf adalarının etrafından dolanır
		var l: Array[Vector3] = []
		var a := position
		for p: Vector3 in yol:
			l.append_array(Dukkan.rota(a, p))
			a = p
		yol = l
	_yol = yol


## Çarpışma: gövde ve (varsa) araba noktaları başkalarınınkine çok yaklaşmasın
var _takili := 0.0
var _gec := 0.0


func noktalar(yon: Vector3 = Vector3.INF) -> Array:
	var l := [position]
	if arabali:
		var f := yon if yon != Vector3.INF else Vector3(sin(rotation.y), 0, cos(rotation.y))
		l.append(position + f * .72)
	return l


func _engel(yon: Vector3, adim: float) -> bool:
	if main == null or _gec > 0.0:
		return false
	var ben := noktalar(yon)
	var sonra := []
	for p: Vector3 in ben:
		sonra.append(p + yon * adim * 4.0)
	for liste: Array in [main.musteriler, main.calisan.values()]:
		if _engel_ic(liste, ben, sonra):
			return true
	return false


## Takılınca yol açmayı dener: önündeki öncelikçe düşükse ve duruyorsa o kenara çekilir;
## değilse raf önündeki başka durma yerini seçer ya da bir adım geri çekilir
func _yol_ac(dn: Vector3) -> void:
	var on := _onundeki(dn)
	if on != null and on.oncelik() > oncelik() and not on.vardi():
		# önündeki önceliklidir (çıkan müşteri, kolili çırak): kenara çekilip geçmesini bekler
		var sag := Vector3(-dn.z, 0, dn.x)
		for k: float in [1.0, -1.0]:
			var q := position + sag * k * .55
			if (Dukkan.market() and not Dukkan._kesiyor(position, q)) or (not Dukkan.market() and q.x > -2.95 and q.x < 2.95 + Dukkan.SAG and q.z > Durum.on_z() - 1.6):
				_yol.push_front(q)
				return
	if on != null and not ("gorevi" in on) and on.oncelik() < oncelik() and on.vardi() and on.hal == "gez":
		var sag := Vector3(-dn.z, 0, dn.x)
		for k: float in [1.0, -1.0]:
			var q := on.position + sag * k * .45
			if (Dukkan.market() and not Dukkan._kesiyor(on.position, q)) or (not Dukkan.market() and q.x > -2.9 and q.x < 2.9 + Dukkan.SAG and q.z < -.2 and q.z > Durum.on_z() + .3):
				var y: Array[Vector3] = [q]
				on._yol = y
				return
	if hal == "gez" and _yol.size() == 1 and _hedef >= 0:
		var t: Transform3D = main.dukkan.yuva_yeri(_hedef)
		var eski := durak
		durak = Vector3.INF
		var q := _durak_sec(_yol[0], t.basis.x)
		if q.distance_to(eski) > .3:
			_yol[0] = q
			return
	var geri := position - dn * .35
	if (Dukkan.market() and not Dukkan._kesiyor(position, geri)) or (not Dukkan.market() and geri.x > -2.95 and geri.x < 2.95 + Dukkan.SAG and geri.z < -.2 and geri.z > Durum.on_z() + .3):
		_yol.push_front(geri)


func _onundeki(dn: Vector3) -> Musteri:
	var en: Musteri = null
	var enk := 1.0
	for liste: Array in [main.musteriler, main.calisan.values()]:
		for o in liste:
			if o == self or not is_instance_valid(o):
				continue
			var f := (o as Node3D).position - position
			f.y = 0
			var u := f.length()
			if u < enk and f.normalized().dot(dn) > .5:
				enk = u
				en = o as Musteri
	return en


func _engel_ic(kisiler: Array, ben: Array, sonra: Array) -> bool:
	for o in kisiler:
		if o == self or not is_instance_valid(o):
			continue
		if (o as Node3D).position.distance_squared_to(position) > 6.25:
			continue
		var on: Array = (o as Musteri).noktalar()
		for i in ben.size():
			var b: Vector3 = sonra[i]
			for c: Vector3 in on:
				var r := .5 if i == 0 else .42
				if b.distance_to(c) < r and b.distance_to(c) < (ben[i] as Vector3).distance_to(c) - .001:
					return true
	return false


func vardi() -> bool:
	return _yol.is_empty()


## Raf önünde durma yeri: gözün önünde yan yana birkaç yer var, başkasının
## durduğu ya da gittiği yer seçilmez (aynı noktaya yığılmasınlar)
var durak := Vector3.INF


func _durak_sec(p: Vector3, yan: Vector3) -> Vector3:
	yan.y = 0
	yan = yan.normalized() if yan.length() > .01 else Vector3.RIGHT
	var en := p
	var en_bos := -1.0
	for off: float in [0.0, .42, -.42, .84, -.84]:
		var q := p + yan * off
		if not Dukkan.market():
			q.x = clampf(q.x, -2.85, 2.65 + Dukkan.sag())
		var bos := 9.0
		for o in main.musteriler:
			if o == self or not is_instance_valid(o):
				continue
			var m := o as Musteri
			bos = minf(bos, q.distance_to(m.durak) if m.durak != Vector3.INF else 9.0)
			if m.hal == "gez" and m.vardi():
				bos = minf(bos, q.distance_to(m.position))
		if bos >= .6:
			durak = q
			return q
		if bos > en_bos:
			en_bos = bos
			en = q
	durak = en
	return en


## Yolda kimin önceliği var: koli taşıyan çalışan, sonra kasadan çıkan müşteri
func oncelik() -> int:
	if "gorevi" in self and _tasir():
		return 3
	return 2 if hal == "cik" else 1


## Önü uzun süre kapalı kalınca: önce kenara çekilme ve başka durma yeri,
## en son çare olarak (yalnız ekranda değilken) içinden geçme
var _cozum := 0
var _serbest := 0.0


func kafa() -> Vector3:
	return global_position + Vector3(0, boy + .10, 0)


func basla() -> void:
	# araba kalmadıysa park yerine boşuna yürümez, sepetle girer
	if araba and main.dukkan.park_bos(main.musteriler) > 0:
		_park_bekle = true
		git([kapi(), Dukkan.park_yeri()])
	else:
		git([kapi()])
	hal = "gez"
	_siradaki()


func _siradaki() -> void:
	if liste.is_empty():
		_sepet_n.visible = not sepet.is_empty()
		if sepet.is_empty():
			kizgin = true
			if vazgecti > 0 and son_pahali != "":
				# her şeyi pahalı buldu: kızgın kaçmaz, söylenerek çıkar
				main.pahali_cikti(self)
				return
			main.musteri_kacti(self, Diyalog.sec("bulamadim", Diyalog.BULAMADIM, self), true)
			return
		hal = "sira"
		main.siraya_gir(self)
		return
	var u: String = liste[0]
	_hedef = Durum.yuva_bul(u)
	if _hedef < 0:
		liste.pop_front()
		_siradaki()
		return
	var t: Transform3D = main.dukkan.yuva_yeri(_hedef)
	var p := t.origin + t.basis.z * .62
	if Veri.birim(_hedef)["yer"] == "manav":
		# iki basamaklı tezgâhın önünde durur
		var on: bool = Veri.birim(_hedef)["ad"] == "manav2"
		p = t.origin + t.basis.z * (.65 if on else 1.18)
	p.y = 0
	p = _durak_sec(p, t.basis.x)
	if Dukkan.market():
		_yol.append_array(Dukkan.rota(_yol.back() if not _yol.is_empty() else position, p))
		return
	if _yol.is_empty() and absf(position.x - p.x) > 2.5:
		_yol.append(Vector3(0, 0, clampf((position.z + p.z) / 2, Durum.on_z() + 1.0, -2.6)))
	_yol.append(p)


func _al() -> void:
	var u: String = liste.pop_front()
	var yi := Durum.yuva_bul(u)
	if yi < 0:
		return
	var y: Dictionary = Durum.yuvalar[yi]
	if int(y["adet"]) > 0:
		var adet := 1
		if butce >= 0 and not _onayli.has(u):
			# fiyata bakar: alır, benzerine geçer ya da vazgeçer
			var kr := AlimKarari.karar(tip, u, main.rng, butce - harcanan)
			match str(kr["ne"]):
				"vazgec":
					vazgecti += 1
					son_pahali = u
					main.fiyat_vazgec(self, u, str(kr["neden"]))
					return
				"ikame":
					_onayli[kr["u"]] = true
					liste.push_front(str(kr["u"]))
					main.ikame_oldu(self, u, str(kr["u"]))
					return
				_:
					adet = mini(int(kr["adet"]), int(y["adet"]))
		var k := 1
		if Gorsel.kg(u):
			k = mini(int(y["adet"]), randi_range(1, 3))
			kilo[u] = k
		harcanan += Durum.satis(u) * (k if Gorsel.kg(u) else adet)
		y["adet"] = int(y["adet"]) - k
		sepet.append(u)
		if adet > 1 and not Gorsel.kg(u):
			# ucuz bulduğu üründen bir tane daha
			y["adet"] = int(y["adet"]) - 1
			sepet.append(u)
			main.raftan_alindi(u)
		main.dukkan.yuva_say(Durum.yuva_bul(u))
		_sepet_n.visible = true
		var eklenen := 2 if adet > 1 and not Gorsel.kg(u) else 1
		for q in eklenen:
			var si := sepet.size() - eklenen + q
			var g := Gorsel.urun(u)
			g.position = Vector3(-.09 + .09 * (si % 3), .02, -.04 + .07 * (si / 3))
			g.scale = Vector3.ONE * .62
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_sepet_n.add_child(g)
		main.raftan_alindi(u)
	else:
		yokluk += 1
		main.urun_yok(self, u)


func sepeti_bosalt() -> void:
	_sepet_n.visible = false
	araba_yana(true)


func cik(mutlu: bool) -> void:
	araba_yana(false)
	hal = "cik"
	kizgin = not mutlu
	var y: Array[Vector3] = [Vector3(.9, 0, -2.2), Vector3(2.3, 0, Durum.on_z() + 1.6)]
	if Durum.mekan == "market":
		# kasalardan sağa, girişin yanındaki kapıdan çıkar
		y = [Vector3(position.x, 0, -1.6), Vector3(7.3, 0, -1.6)]
	if arabali:
		y.append(Dukkan.park_yeri())
	y.append_array([kapi(), dis(), sokak()])
	git(y)


func ilerle(delta: float) -> void:
	sure += delta
	var hiz := 1.45 * float(tip["hiz"]) * (ARABA_HIZ if arabali else 1.0)
	var yuruyor := false
	if not _yol.is_empty():
		var d := _yol[0] - position
		d.y = 0
		var adim := hiz * delta
		# önü kapalıysa bekle; uzun sürerse yana kay, en sonunda geç (kilitlenmesin)
		_gec = maxf(0.0, _gec - delta)
		var engel := _engel(d.normalized(), adim) if d.length() > adim else false
		if engel:
			_takili += delta
			if _takili >= 2.2:
				_takili = 0.0
				_cozum += 1
				if _cozum >= 10 or (_cozum >= 3 and not ekranda()):
					# hiçbir yol açılmadı: kimse görmüyorsa (ya da çok uzun sürdüyse) geçer
					_gec = 1.2
					_cozum = 0
				else:
					_yol_ac(d.normalized())
			if d.length() < (.55 if hal == "gez" else .8) and _yol.size() == 1 and hal in ["gez", "sira"]:
				# hedefin dibindeyken komşu doluysa olduğu yerde durur
				_yol.clear()
				_takili = 0.0
				_poz(delta, false, hiz)
				return
			# durmaz: herkes yürüdüğü yönün sağına kayarak yol verir
			var dn := d.normalized()
			var sag := Vector3(-dn.z, 0, dn.x)
			for k: float in [.7, 1.6, 3.5]:
				var yn := (dn + sag * k).normalized()
				if not _engel(yn, adim):
					var q := position + yn * adim * .9
					if (Dukkan.market() and not Dukkan._kesiyor(position, q)) or (not Dukkan.market() and q.x > -2.95 and q.x < 2.95 + Dukkan.SAG):
						position = q
						if Dukkan.market() and Dukkan._kesiyor(position, _yol[0]):
							# yana kayınca yol bir rafa çarpıyorsa yeniden dolan
							var r := Dukkan.rota(position, _yol[0])
							_yol.pop_front()
							for ri in range(r.size() - 1, -1, -1):
								_yol.push_front(r[ri])
						_bak = yn
						_poz(delta, true, hiz)
						return
			_bak = dn
			_poz(delta, false, hiz)
			return
		elif _takili > 0.0:
			_takili = maxf(0.0, _takili - delta * 2.0)
		# bir süre rahat yürüyünce takılma sayacı sıfırlanır (kısa geri adımlar sayılmaz)
		if engel:
			_serbest = 0.0
		else:
			_serbest += delta
			if _serbest > 3.0:
				_cozum = 0
		if d.length() <= adim:
			position = Vector3(_yol[0].x, 0, _yol[0].z)
			_yol.pop_front()
			if position.distance_to(Dukkan.park_yeri()) < .05:
				if _park_bekle:
					_araba_al()
				elif hal == "cik" and arabali:
					araba_birak()
		else:
			position += d.normalized() * adim
			_bak = d.normalized()
			yuruyor = true
	elif hal == "gez":
		var t: Transform3D = main.dukkan.yuva_yeri(_hedef)
		_bak = -t.basis.z
		_bekle += delta
		if _bekle > (.55 if arabali else .95):
			_bekle = 0
			_uzan = 0.0
			_al()
			durak = Vector3.INF
			if hal == "gez":
				_siradaki()
	elif hal in ["sira", "kasa"]:
		_bak = Vector3(.0, 0, 1) if hal == "kasa" else (KASA_YER - position + Vector3(0, 0, .3)).normalized()
	elif hal == "cik":
		main.musteri_gitti(self)
		return
	_poz(delta, yuruyor, hiz)


# kemik dinlenme dönüşleri önbellekte: her karede yeniden hesaplanmaz
var _don_c := {}


func _don(k: String, e: Vector3) -> void:
	var c: Array = _don_c.get(k, [])
	if c.is_empty():
		var i: int = _kem[k]
		var g := _isk.get_bone_global_rest(i).basis.orthonormalized()
		var yer := _isk.get_bone_rest(i).basis.orthonormalized()
		c = [i, yer * g.inverse(), g]
		_don_c[k] = c
	_isk.set_bone_pose_rotation(c[0], ((c[1] as Basis) * Basis.from_euler(e) * (c[2] as Basis)).get_rotation_quaternion())


# kamera görüş alanı düzlemleri karede bir kez alınır
static var _fr_kare := -1
static var _fr: Array[Plane] = []


func ekranda() -> bool:
	if main == null or main.dukkan == null or main.dukkan.cam == null:
		return true
	var k := Engine.get_process_frames()
	if k != _fr_kare:
		_fr_kare = k
		_fr = main.dukkan.cam.get_frustum()
	var m := global_position + Vector3(0, .85 * scale.y, 0)
	for pl: Plane in _fr:
		if pl.distance_to(m) > 1.1:
			return false
	return true


func _tasir() -> bool:
	return _sepet_n.visible or arabali


func _uzanir(yuruyor: bool) -> bool:
	return hal == "gez" and not yuruyor and _bekle > .1 and _bekle < (.5 if arabali else .9)


func _poz(delta: float, yuruyor: bool, hiz: float) -> void:
	_yuru = move_toward(_yuru, 1.0 if yuruyor else 0.0, delta * 5)
	_faz += delta * hiz * 4.6 / float(tip["olcek"])
	_tasi = move_toward(_tasi, 1.0 if _tasir() else 0.0, delta * 4)
	var uz_h := 1.0 if _uzanir(yuruyor) else 0.0
	_uzan = move_toward(_uzan, uz_h, delta * 4)
	rotation.y = lerp_angle(rotation.y, atan2(_bak.x, _bak.z), clampf(delta * 8, 0, 1))
	# ekranda olmayanın kemikleri oynatılmaz (işlemciyi ve ısınmayı azaltır)
	if not ekranda():
		return
	var s := sin(_faz) * _yuru
	var nefes := sin(sure * 1.8) * .018
	var etek := .55 if tip["model"] in ["fatma", "zeynep", "nine"] else 1.0
	_don("bacak_L", Vector3(-s * .42 * etek, 0, 0))
	_don("bacak_R", Vector3(s * .42 * etek, 0, 0))
	_don("baldir_L", Vector3(maxf(0, -cos(_faz)) * .75 * _yuru * etek, 0, 0))
	_don("baldir_R", Vector3(maxf(0, cos(_faz)) * .75 * _yuru * etek, 0, 0))
	_isk.set_bone_pose_position(_kem["kalca"], _isk.get_bone_rest(_kem["kalca"]).origin + Vector3(0, absf(cos(_faz)) * .022 * _yuru, 0))
	_don("govde", Vector3(nefes + (.10 if kizgin else 0.0), s * .10, 0))
	_don("kafa", Vector3(-nefes + (.12 if _tasi > .5 and hal == "gez" else 0.0), -s * .08 + sin(sure * .7) * .12 * (1 - _yuru), sin(sure * 1.1) * .03))
	var kol := s * .5 * (1 - _tasi)
	var torba_el := _torba_n != null and _torba_n.get_parent() != null and _torba_n.get_parent() != _araba_n
	var t := _tasi
	_don("kol_L", Vector3(kol - .55 * t, 0, -.02 - .10 * t))
	_don("onkol_L", Vector3(-.18 * (1 - t) - 1.0 * t, 0, -.25 * t))
	# torba elde: kol yürürken biraz daha az sallanır, torba da kolun ucunda sarkaç gibi gidip gelir
	_don("kol_R", Vector3((-kol * .6 if torba_el else -kol) - .55 * t - 1.0 * _uzan, 0, .02 + .10 * t + (.08 if torba_el else 0.0)))
	_don("onkol_R", Vector3(-.18 * (1 - t) - 1.0 * t * (1 - _uzan), 0, .25 * t))
	if torba_el and _torba_n.get_parent() is BoneAttachment3D:
		# torba elle birlikte gider (kemiğe bağlı); kolun açısının bir kısmını biraz geriden izler,
		# kalanında yerçekimiyle dik sarkar: kolla aynı anda sallanır
		var kol_aci := -kol * .6 - .55 * t - 1.0 * _uzan
		_torba_sal = lerpf(_torba_sal, kol_aci * .45, clampf(delta * 8.0, 0, 1))
		var bp := _isk.get_bone_global_pose(_kem["onkol_R"])
		var dik := _isk_kok * Basis.from_euler(Vector3(_torba_sal, 0, 0)) * TORBA_EL.basis
		_torba_n.transform = Transform3D(bp.basis.orthonormalized().inverse() * dik, _torba_t0.origin)


## Raf ekranında önümüzdeki müşteri saydamlaşır (dokunmayı ve görüşü kapatmaz)
var _soluk := false


func soluk(acik: bool) -> void:
	_soluk = acik
	# raf ekranlarında araba görüşü kapatmasın
	if _araba_n:
		_araba_n.visible = not acik
	# piksel titreştirme (dither) Mali'de renkleri bozuyordu: düz saydamlık
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if acik else BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.albedo_color.a = .38 if acik else 1.0
