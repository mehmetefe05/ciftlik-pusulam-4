class_name ImzaAlani
extends Control
## Parmakla imza alanı: çizgiler çizilir, yeterince uzun bir imza atılınca "imzalandi" olur.

signal degisti

const GEREKEN := 260.0  # piksel cinsinden toplam çizgi uzunluğu

var cizgiler: Array[PackedVector2Array] = []
var uzunluk := 0.0
var _parmak := -1
var kagit := false     # sözleşme kâğıdı üstünde: zemin şeffaf, altında çizgi
var kase := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(0, 220)


func temizle() -> void:
	cizgiler.clear()
	uzunluk = 0.0
	queue_redraw()
	degisti.emit()


func tamam() -> bool:
	return uzunluk >= GEREKEN


func _gui_input(e: InputEvent) -> void:
	# dokunmatikte fare olayları, masaüstünde dokunma olayları taklittir (aygıt -1): ikisini birden işleme
	if e.device == -1:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed and _parmak < 0:
			_parmak = t.index
			cizgiler.append(PackedVector2Array([t.position]))
		elif not t.pressed and t.index == _parmak:
			_parmak = -1
			degisti.emit()
		accept_event()
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _parmak:
			_ekle(d.position)
		accept_event()
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		if m.pressed:
			_parmak = 99
			cizgiler.append(PackedVector2Array([m.position]))
		else:
			_parmak = -1
			degisti.emit()
	elif e is InputEventMouseMotion and _parmak == 99:
		_ekle((e as InputEventMouseMotion).position)


func _ekle(p: Vector2) -> void:
	if cizgiler.is_empty():
		return
	var c := cizgiler[cizgiler.size() - 1]
	p = p.clamp(Vector2.ZERO, size)
	if c.size() > 0:
		uzunluk += c[c.size() - 1].distance_to(p)
	c.append(p)
	cizgiler[cizgiler.size() - 1] = c
	queue_redraw()
	if uzunluk >= GEREKEN:
		degisti.emit()


## Test ve tanıtım için: kodla bir imza çizer.
func otomatik_imza(tohum := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var c := PackedVector2Array()
	var w := maxf(size.x, 300.0)
	var h := maxf(size.y, 120.0)
	var f1 := r.randf_range(12.0, 22.0)
	var f2 := r.randf_range(3.0, 7.0)
	for i in 70:
		var t := i / 69.0
		c.append(Vector2(w * (0.12 + 0.72 * t) + sin(t * f1) * w * 0.03,
			h * (0.5 + 0.2 * sin(t * f1) * (1.0 - t * 0.6) + 0.08 * sin(t * f2))))
	cizgiler.append(c)
	# altına bir çizgi atılır
	cizgiler.append(PackedVector2Array([Vector2(w * 0.2, h * 0.78), Vector2(w * 0.7, h * 0.74)]))
	uzunluk = 0.0
	for k in cizgiler:
		for i in range(1, k.size()):
			uzunluk += k[i - 1].distance_to(k[i])
	queue_redraw()
	degisti.emit()


func _draw() -> void:
	if kagit:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.94, 0.95, 1.0, 0.5) if mouse_filter == Control.MOUSE_FILTER_STOP else Color(0, 0, 0, 0))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.62, 0.7), false, 1.5)
		draw_string(Arayuz.font(), Vector2(8, size.y - 8), "İmza", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.52, 0.58))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.98, 0.97, 0.93))
		draw_line(Vector2(30, size.y - 50), Vector2(size.x - 30, size.y - 50), Color(0.6, 0.6, 0.62), 2.0)
		draw_string(Arayuz.font(), Vector2(34, size.y - 18), "Buraya parmağınla imza at", HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
			Color(0.55, 0.55, 0.58))
	if kase:
		var m := Vector2(size.x * 0.72, size.y * 0.48)
		var r := minf(size.y * 0.36, 52.0)
		var kr := Color(0.12, 0.25, 0.65, 0.75)
		draw_arc(m, r, 0, TAU, 40, kr, 3.0)
		draw_arc(m, r * 0.78, 0, TAU, 40, kr, 2.0)
		draw_string(Arayuz.font(), m + Vector2(-r * 0.62, -2), "OTO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.34), kr)
		draw_string(Arayuz.font(), m + Vector2(-r * 0.72, r * 0.36), "GALERİ", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.3), kr)
	for c in cizgiler:
		if c.size() > 1:
			draw_polyline(c, Color(0.08, 0.16, 0.45), 4.0, true)
