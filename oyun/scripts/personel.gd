class_name Personel
extends Musteri
## Çalışan: çırak rafları doldurur, kasiyer kasada durur, kurye acil siparişi getirir.

var gorevi := ""
var _is := {}
var _adim := ""
var _sayac := 0.0
var _kutu: Node3D

## Depo kapısı sağ duvarda, tezgâhın arkasında; kasiyer okuyucunun yanında
const DEPO := Vector3(3.45, 0, 1.3)


func _serit_x() -> float:
	for k: Array in Dukkan.KASA_SERIT:
		if "kasiyer" + str(k[0]).substr(4) == gorevi:
			return float(k[1])
	return 0.0


static func depo() -> Vector3:
	return Vector3(-9.2, 0, 1.4) if Durum.mekan == "market" else DEPO + Vector3(Dukkan.SAG, 0, 0)
const KOSE := Vector3(2.85, 0, -.95)
const KASA_YANI := Vector3(1.02, 0, .98)
const KASA2_YANI := Vector3(-3.0, 0, .98)
const TABURE := Vector3(1.3, 0, -.78)
static var OZEL := {"dede": {"ad": "Halil Dede", "model": "dede"}, "zabita": {"ad": "Zabıta Memuru", "model": "zabita"}, "kurye": {"ad": "Kurye", "model": "kurye"}}
var oturur := 0.0
var _konus := 12.0


func ise_basla(g: String, r: RandomNumberGenerator) -> void:
	gorevi = g
	var p: Dictionary = Veri.PERSONEL.get(g, OZEL.get(g, OZEL["kurye"]))
	kur({"model": p["model"], "glb": p.get("glb", p["model"]), "adlar": [p["ad"]], "sabir": 1.0, "hiz": 1.0, "olcek": 1.02, "is": true}, r)
	_kutu = Node3D.new()
	var k := Gorsel.esya("koli")
	_kutu.add_child(k)
	_kutu.position = Vector3(0, .84, .30)
	_kutu.scale = Vector3.ONE * .8
	_kutu.visible = false
	add_child(_kutu)
	match g:
		"cirak", "cirak2", "cirak3", "cirak4":
			position = depo() + Vector3(0, 0, -.7 * ["cirak", "cirak2", "cirak3", "cirak4"].find(g))
		"tedarikci":
			position = Vector3(3.15 + Dukkan.sag(), 0, 1.95)
		"kasiyer":
			position = KASA2_YANI if Durum.var_mi("ekkasa") else KASA_YANI
		"kasiyer2":
			position = KASA_YANI
		"kasiyer3", "kasiyer4", "kasiyer5", "kasiyer6":
			position = Vector3(_serit_x(), 0, .98)
		"dede":
			git([kapi(), Vector3(2.6, 0, -2.2), TABURE])
		"zabita":
			git([kapi(), Vector3(.2, 0, -3.3)])
		"kurye":
			_tut(true)
			git([kapi(), Vector3(.6, 0, -3.0)])


func _tut(a: bool) -> void:
	_kutu.visible = a


func hizi() -> float:
	# markette çıraklar koşar adım: koridorlar uzun
	var m := 1.35 if Durum.mekan == "market" and gorevi.begins_with("cirak") else 1.0
	return (1.15 + .22 * Durum.seviye(gorevi)) * m


func ilerle(delta: float) -> void:
	sure += delta
	var yuruyor := false
	if not _yol.is_empty():
		var d := _yol[0] - position
		d.y = 0
		var adim := hizi() * 1.35 * delta
		if d.length() <= adim:
			position = _yol.pop_front()
		else:
			position += d.normalized() * adim
			_bak = d.normalized()
			yuruyor = true
	else:
		_sayac -= delta
		match gorevi:
			"cirak", "cirak2", "cirak3", "cirak4":
				_cirak()
			"kasiyer", "kasiyer2", "kasiyer3", "kasiyer4", "kasiyer5", "kasiyer6":
				_bak = Vector3(-.25, 0, -1).normalized()
			"tedarikci":
				_bak = Vector3(-1, 0, -.3).normalized()
			"dede":
				_bak = Vector3(-.9, 0, .45).normalized()
				oturur = move_toward(oturur, 1.0, delta * 2)
				_konus -= delta
				if _konus <= 0.0 and main.hal in ["acik", "kapaniyor"]:
					_konus = randf_range(18, 30)
					main.arayuz.soyle(self, Diyalog.sec("dede", Diyalog.DEDE))
			"zabita":
				if not _is.has("selam"):
					_is["selam"] = true
					main.arayuz.soyle(self, Dil.t(Diyalog.ZABITA_SELAM))
				if _sayac < -6.0 and not _is.has("karar"):
					_is["karar"] = true
					main.olay.zabita_karar()
					_sayac = 0.0
				elif _is.has("karar") and _sayac < -4.0 and not _is.has("cik"):
					_is["cik"] = true
					git([kapi(), dis(), sokak()])
				elif _is.has("cik"):
					main.calisan_gitti(self)
					return
				else:
					_bak = Vector3(sin(sure * .8), 0, -cos(sure * .8)).normalized()
			"kurye":
				if _kutu.visible:
					_tut(false)
					main.acil_geldi()
					var ky: Array[Vector3] = [Vector3(2.3, 0, Durum.on_z() + 1.4), kapi(), dis(), sokak()]
					if Durum.mekan == "market":
						ky = [kapi(), dis(), sokak()]
					git(ky)
				else:
					main.musteri_gitti(self)
					return
	_poz(delta, yuruyor, hizi())
	if oturur > 0.0:
		var o := oturur
		_don("bacak_L", Vector3(-1.45 * o, 0, -.08 * o))
		_don("bacak_R", Vector3(-1.45 * o, 0, .08 * o))
		_don("baldir_L", Vector3(1.5 * o, 0, 0))
		_don("baldir_R", Vector3(1.5 * o, 0, 0))
		_isk.set_bone_pose_position(_kem["kalca"], _isk.get_bone_rest(_kem["kalca"]).origin + Vector3(0, -.33 * o, -.02 * o))
		_don("kol_L", Vector3(-.5 * o, 0, -.1))
		_don("onkol_L", Vector3(-.9 * o, 0, -.2))
		_don("kol_R", Vector3(-.5 * o, 0, .1))
		_don("onkol_R", Vector3(-.9 * o, 0, .2))
	if gorevi.begins_with("kasiyer") or gorevi == "tedarikci":
		_don("kol_L", Vector3(-.45 - .5 * _uzan, 0, -.1))
		_don("onkol_L", Vector3(-.95, 0, -.2))
		_don("kol_R", Vector3(-.45 - .8 * _uzan, 0, .1))
		_don("onkol_R", Vector3(-.95 * (1 - .6 * _uzan), 0, .2))


func _tasir() -> bool:
	return _kutu.visible


func _uzanir(yuruyor: bool) -> bool:
	if gorevi == "kasiyer":
		return (main.kasa2.kol if Durum.var_mi("ekkasa") else main.kasa.oto_kol) > 0.0
	if gorevi == "kasiyer2":
		return main.kasa.oto_kol > 0.0
	if gorevi.begins_with("kasiyer"):
		for o: OtoKasa in main.oto_kasalar:
			if o.per == gorevi:
				return o.kol > 0.0
	return gorevi in ["cirak", "cirak2", "cirak3", "cirak4"] and _adim == "koy" and not yuruyor


## Çırak: en boş gözü bul, koliyi al, götür, yerleştir
func _cirak() -> void:
	match _adim:
		"":
			if _sayac > 0.0:
				return
			var en := ""
			var enk := .34
			# öteki çırağın taşıdığı ürüne ikinci kez gidilmez
			var baska := ""
			for p: String in main.calisan:
				var o: Personel = main.calisan[p]
				if o != self and o.gorevi in ["cirak", "cirak2", "cirak3", "cirak4"] and o._is.has("u"):
					baska += "|" + str(o._is["u"]) + "|"
			for u: String in Durum.urunler:
				var i := Durum.yuva_bul(u)
				if i < 0 or int(Durum.depo.get(u, 0)) <= 0 or ("|" + u + "|") in baska:
					continue
				var o := float(main.raf.eksik(u)) / Veri.kapasite(u)
				if o > enk:
					enk = o
					en = u
			if en == "":
				_sayac = .8
				_bak = Vector3(0, 0, -1)
				return
			_is = {"u": en}
			_adim = "yuru"
			_tut(true)
			var t: Transform3D = main.dukkan.yuva_yeri(Durum.yuva_bul(en))
			var p := t.origin + t.basis.z * .62
			p.y = 0
			if Durum.mekan != "market":
				p.x = clampf(p.x, -2.85, 2.65 + Dukkan.sag())
			if Durum.mekan == "market":
				git([Vector3(-9.0, 0, -1.4), p])
			else:
				git([KOSE, Vector3(clampf(p.x * .5, -1.8, 1.8), 0, clampf(p.z + .4, Durum.on_z() + 1.0, -1.6)), p])
		"yuru":
			_adim = "koy"
			_sayac = (1.5 - .22 * Durum.seviye(gorevi)) * (.6 if Durum.mekan == "market" else 1.0)
			var t: Transform3D = main.dukkan.yuva_yeri(maxi(0, Durum.yuva_bul(_is["u"])))
			_bak = -t.basis.z
		"koy":
			if _sayac > 0.0:
				return
			main.raf.doldur(_is["u"], true)
			_tut(false)
			_adim = "don"
			var dy: Array[Vector3] = [Vector3(.2, 0, -2.4), KOSE, depo()]
			if Durum.mekan == "market":
				dy = [Vector3(-9.0, 0, -1.4), depo()]
			git(dy)
		"don":
			_adim = ""
			_sayac = (2.6 - .42 * Durum.seviye(gorevi)) * (.5 if Durum.mekan == "market" else 1.0)
			_is = {}
