class_name OtoPilot
extends RefCounted
## Aracı yol noktalarından geçirerek kendisi sürer (performans testi ve otomatik test için).
## Kare sürelerini de kaydeder.

signal bitti

## Kasabada bir tur: ana cadde -> meydan -> pazar yolu -> sanayi -> batı sokak -> ana cadde
const TUR := [
	Vector2(-60, 2.5), Vector2(-20, 3.5), Vector2(-12, 11.5), Vector2(0, 13.5), Vector2(12, 11.5), Vector2(22, 2.5),
	Vector2(110, 2.5), Vector2(117.5, 12), Vector2(117.5, 100), Vector2(110, 107.5), Vector2(-140, 107.5),
	Vector2(-147.5, 100), Vector2(-147.5, 10), Vector2(-140, 2.5),
]

var arac: AracSurus
var noktalar: Array
var i := 0
var sure := 60.0
var gecen := 0.0
var kareler: PackedFloat32Array = []
var dongu := true
var bitis_yaricap := 6.0
var hedefe_vardi := false


func _init(a: AracSurus, n: Array, s: float, tekrar := true) -> void:
	arac = a
	noktalar = n
	sure = s
	dongu = tekrar


func adim(dt: float) -> void:
	if gecen >= sure or hedefe_vardi:
		return
	gecen += dt
	kareler.append(dt)
	var p := Vector2(arac.global_position.x, arac.global_position.z)
	var h: Vector2 = noktalar[i]
	if p.distance_to(h) < bitis_yaricap:
		i += 1
		if i >= noktalar.size():
			if dongu:
				i = 0
			else:
				hedefe_vardi = true
				arac.gaz = 0.0
				arac.fren = 1.0
				arac.direksiyon_girdi = 0.0
				bitti.emit()
				return
		h = noktalar[i]
	var d := h - p
	var istenen := atan2(-d.x, -d.y)
	var fark := wrapf(istenen - arac.yon, -PI, PI)
	arac.direksiyon_girdi = clampf(-fark * 2.2, -1.0, 1.0)
	var keskin := absf(fark) > 0.5
	var hedef_hiz := 7.0 if keskin else (16.0 if d.length() > 25.0 else 10.0)
	arac.gaz = 1.0 if arac.hiz < hedef_hiz else 0.0
	arac.fren = 1.0 if arac.hiz > hedef_hiz + 3.0 else 0.0
	if gecen >= sure:
		arac.gaz = 0.0
		arac.direksiyon_girdi = 0.0
		bitti.emit()


func sonuc() -> Dictionary:
	if kareler.is_empty():
		return {"ort": 0, "min": 0, "ms": 0.0}
	var toplam := 0.0
	var en_kotu := 0.0
	for k in kareler:
		toplam += k
		en_kotu = maxf(en_kotu, k)
	# en kötü %1'lik dilim
	var sirali := kareler.duplicate()
	sirali.sort()
	var yuzde1: float = sirali[int(sirali.size() * 0.99)]
	var ort := toplam / kareler.size()
	return {"ort": int(round(1.0 / ort)), "min": int(round(1.0 / maxf(yuzde1, 0.0001))), "ms": ort * 1000.0}
