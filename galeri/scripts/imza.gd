class_name ImzaAlani
extends Control
## Parmakla imza alanı: çizgiler çizilir, yeterince uzun bir imza atılınca "imzalandi" olur.

signal degisti

const GEREKEN := 260.0  # piksel cinsinden toplam çizgi uzunluğu

var cizgiler: Array[PackedVector2Array] = []
var uzunluk := 0.0
var _parmak := -1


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
func otomatik_imza() -> void:
	var c := PackedVector2Array()
	var w := maxf(size.x, 400.0)
	var h := maxf(size.y, 160.0)
	for i in 60:
		var t := i / 59.0
		c.append(Vector2(w * (0.15 + 0.7 * t), h * (0.55 + 0.22 * sin(t * 18.0) * (1.0 - t * 0.5))))
	cizgiler.append(c)
	uzunluk = 0.0
	for i in range(1, c.size()):
		uzunluk += c[i - 1].distance_to(c[i])
	queue_redraw()
	degisti.emit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.98, 0.97, 0.93))
	draw_line(Vector2(30, size.y - 50), Vector2(size.x - 30, size.y - 50), Color(0.6, 0.6, 0.62), 2.0)
	draw_string(Arayuz.font(), Vector2(34, size.y - 18), "Buraya parmağınla imza at", HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
		Color(0.55, 0.55, 0.58))
	for c in cizgiler:
		if c.size() > 1:
			draw_polyline(c, Color(0.08, 0.16, 0.45), 4.0, true)
