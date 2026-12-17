class_name Personel
extends Musteri
## Çalışan: çırak rafları doldurur, kasiyer kasada durur, kurye acil siparişi getirir.

var gorevi := ""
var _is := {}
var _adim := ""
var _sayac := 0.0
var _kutu: Node3D

const DEPO := Vector3(1.2, 0, -1.35)
const KASA_YANI := Vector3(2.52, 0, -.02)


func ise_basla(g: String, r: RandomNumberGenerator) -> void:
	gorevi = g
	var p: Dictionary = Veri.PERSONEL.get(g, {"ad": "Kurye", "model": "kurye"})
	kur({"model": p["model"], "adlar": [p["ad"]], "sabir": 1.0, "hiz": 1.0, "olcek": 1.02, "is": true}, r)
	_kutu = Node3D.new()
	var k := Gorsel.esya("koli")
	_kutu.add_child(k)
	_kutu.position = Vector3(0, .84, .30)
	_kutu.scale = Vector3.ONE * .8
	_kutu.visible = false
	add_child(_kutu)
	match g:
		"cirak":
			position = DEPO
		"tedarikci":
			position = Vector3(3.3, 0, -.4)
		"kasiyer":
			position = KASA_YANI
		"kurye":
			_tut(true)
			git([kapi(), Vector3(.6, 0, -3.0)])


func _tut(a: bool) -> void:
	_kutu.visible = a


func hizi() -> float:
	return 1.15 + .22 * Durum.seviye(gorevi)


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
			"cirak":
				_cirak()
			"kasiyer":
				_bak = Vector3(-1, 0, .15).normalized()
			"tedarikci":
				_bak = Vector3(-.8, 0, .6).normalized()
			"kurye":
				if _kutu.visible:
					_tut(false)
					main.acil_geldi()
					git([Vector3(2.3, 0, Durum.on_z() + 1.4), kapi(), dis(), Vector3(8, 0, Durum.on_z() - 1.4)])
				else:
					main.musteri_gitti(self)
					return
	_poz(delta, yuruyor, hizi())
	if gorevi in ["kasiyer", "tedarikci"]:
		_don("kol_L", Vector3(-.45 - .5 * _uzan, 0, -.1))
		_don("onkol_L", Vector3(-.95, 0, -.2))
		_don("kol_R", Vector3(-.45 - .8 * _uzan, 0, .1))
		_don("onkol_R", Vector3(-.95 * (1 - .6 * _uzan), 0, .2))


func _tasir() -> bool:
	return _kutu.visible


func _uzanir(yuruyor: bool) -> bool:
	if gorevi == "kasiyer":
		return main.kasa.oto_kol > 0.0
	return gorevi == "cirak" and _adim == "koy" and not yuruyor


## Çırak: en boş gözü bul, koliyi al, götür, yerleştir
func _cirak() -> void:
	match _adim:
		"":
			if _sayac > 0.0:
				return
			var en := ""
			var enk := .34
			for u: String in Durum.urunler:
				var i := Durum.yuva_bul(u)
				if i < 0 or int(Durum.depo.get(u, 0)) <= 0:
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
			p.x = clampf(p.x, -2.85, 2.65)
			git([Vector3(0, 0, clampf(p.z + .4, Durum.on_z() + 1.0, -1.6)), p])
		"yuru":
			_adim = "koy"
			_sayac = 1.5 - .22 * Durum.seviye("cirak")
			var t: Transform3D = main.dukkan.yuva_yeri(maxi(0, Durum.yuva_bul(_is["u"])))
			_bak = -t.basis.z
		"koy":
			if _sayac > 0.0:
				return
			main.raf.doldur(_is["u"], true)
			_tut(false)
			_adim = "don"
			git([Vector3(.2, 0, -2.4), DEPO])
		"don":
			_adim = ""
			_sayac = 2.6 - .42 * Durum.seviye("cirak")
