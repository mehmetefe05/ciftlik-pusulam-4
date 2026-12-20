class_name OtoKasa
extends Node3D
## Ek kasa (Kasa 2): Elif'in kendi başına çalıştığı küçük tezgâh. Oyuncu müdahale etmez.

const SERVIS := Vector3(-3.0, 0, -1.02)
const SIRA := [Vector3(-2.72, 0, -1.72), Vector3(-2.6, 0, -2.5)]
const SIRA_A := [Vector3(-2.6, 0, -2.1), Vector3(-2.3, 0, -3.35)]
const MASA_Y := .935

var main: Node
var sira: Array[Musteri] = []
var m: Musteri
var esya: Array[Node3D] = []
var hal := "bos"           # bos, gel, okut, ode
var t := 0.0
var toplam := 0
var kol := 0.0
## Markette ek şeritler: aynı kasa, başka x; gel ve kasiyeri ayrı
var ox := 0.0
var gel := ""
var per := ""


func aktif() -> bool:
	if gel != "":
		return Durum.var_mi(gel) and Durum.personel.has(per)
	return Durum.var_mi("ekkasa") and Durum.personel.has("kasiyer")


func servis() -> Vector3:
	return SERVIS + Vector3(ox, 0, 0)


func boy() -> int:
	return sira.size() + (1 if m else 0)


func ekle(mu: Musteri) -> void:
	sira.append(mu)
	_diz()


func _diz() -> void:
	for i in sira.size():
		var a := Durum.var_mi("araba")
		var y: Array[Vector3] = [(SIRA_A if a else SIRA)[mini(i, 1)] + Vector3(ox, 0, -(1.2 if a else .5) * maxi(0, i - 1))]
		sira[i].git(y)


func isle(d: float) -> void:
	kol = maxf(0.0, kol - d)
	for mu: Musteri in sira.duplicate():
		main.arayuz._balon(mu)
		mu.sabir -= d / mu.sabir_sure
		if mu.sabir <= 0:
			sira.erase(mu)
			_diz()
			main.musteri_kacti(mu)
	if hal == "bos":
		if not sira.is_empty() and aktif():
			m = sira.pop_front()
			m.hal = "kasa"
			var y: Array[Vector3] = [servis()]
			m.git(y)
			_diz()
			hal = "gel"
		return
	if not is_instance_valid(m):
		_temizle()
		return
	if hal == "gel":
		if m.vardi():
			m.sepeti_bosalt()
			main.arayuz.soyle(m, Diyalog.selam(m, main.saat()))
			toplam = 0
			for i in m.sepet.size():
				var g := Gorsel.urun(m.sepet[i])
				g.position = Vector3(-3.5 + ox + (i % 4) * .17, MASA_Y, -.15 + (i / 4) * .18)
				g.scale = Vector3.ONE * .85
				add_child(g)
				esya.append(g)
			hal = "okut"
			t = 1.0
		return
	t -= d
	if t > 0.0:
		return
	var ara := (2.3 - .36 * Durum.seviye(per if per != "" else "kasiyer")) * (2.0 if main.olay.elektrik_yok() else 1.0)
	if hal == "okut":
		for i in esya.size():
			var g := esya[i]
			if g.has_meta("okundu"):
				continue
			g.set_meta("okundu", true)
			var u: String = m.sepet[i]
			toplam += int(round(Durum.satis(u) * float(m.kilo.get(u, 1)) * (.92 if Gorsel.kg(u) else 1.0) / 25.0)) * 25 if Gorsel.kg(u) else Durum.satis(u)
			kol = .45
			if not main.olay.elektrik_yok():
				Ses.cal("bip", 1.1)
			else:
				Ses.cal("tus", 1.1)
			create_tween().tween_property(g, "position", Vector3(-2.75 + ox + (i % 3) * .08, MASA_Y, .2 + (i / 3) * .06), .25)
			t = ara
			return
		hal = "ode"
		t = ara * 1.3
		return
	if hal == "ode":
		Ses.cal("cekmece", 1.15)
		var mu := m
		_temizle()
		main.satis_bitti(mu, toplam, 0, false, false, true)


func _temizle() -> void:
	for g in esya:
		g.queue_free()
	esya.clear()
	m = null
	hal = "bos"


## Gün sonu ya da müşteri kaçınca
func sifirla() -> void:
	_temizle()
	sira.clear()
