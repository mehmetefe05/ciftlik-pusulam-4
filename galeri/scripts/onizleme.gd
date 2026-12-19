extends Node3D
## Geliştirme için: araç modellerini stüdyo zemininde gösterip ekran görüntüsü alır.
## godot -- onizle   (EKRAN_KLASOR ortam değişkenine png yazar)

const ARACLAR := [
	["pikap", Color(0.56, 0.66, 0.6), 0.15, 0.05],
	["klio", Color(0.82, 0.1, 0.1), 0.0, 0.0],
	["gulf", Color(0.15, 0.3, 0.6), 0.1, 0.0],
	["korolla", Color(0.88, 0.88, 0.86), 0.0, 0.0],
	["sahan", Color(0.85, 0.72, 0.4), 0.3, 0.1],
	["dobla", Color(0.95, 0.95, 0.95), 0.1, 0.0],
	["toros", Color(0.75, 0.25, 0.15), 0.2, 0.05],
	["anadal", Color(0.35, 0.5, 0.35), 0.2, 0.05],
	["vosvos", Color(0.3, 0.6, 0.75), 0.1, 0.0],
	["pasat", Color(0.3, 0.32, 0.36), 0.0, 0.0],
	["bavyera", Color(0.1, 0.1, 0.12), 0.0, 0.0],
	["mersedez", Color(0.7, 0.72, 0.75), 0.0, 0.0],
	["oudi", Color(0.15, 0.2, 0.35), 0.0, 0.0],
	["suv", Color(0.45, 0.47, 0.5), 0.0, 0.0],
	["rober", Color(0.12, 0.2, 0.15), 0.0, 0.0],
	["porshe", Color(0.9, 0.75, 0.1), 0.0, 0.0],
]


func _ready() -> void:
	var o := Ortam.new()
	add_child(o)
	o.saat_ayarla(10.5)
	var zemin := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	zemin.mesh = pm
	zemin.material_override = Malzeme.asfalt
	add_child(zemin)
	var x := -8.0
	var secili: Array = ARACLAR
	var tek := OS.get_environment("ARAC")
	if tek != "":
		secili = ARACLAR.filter(func(a): return a[0] == tek)
		if secili.is_empty():
			secili = [[tek, Color(0.32, 0.46, 0.68), 0.0, 0.0]]
	for a in secili:
		var m := AracModel.yap(a[0], a[1], a[2], a[3])
		add_child(m)
		m.position = Vector3(x, 0, 0)
		m.rotation_degrees.y = 35
		x += 4.0
	var kam := Camera3D.new()
	add_child(kam)
	kam.fov = 50
	await get_tree().process_frame
	var klasor := OS.get_environment("EKRAN_KLASOR")
	if klasor == "":
		klasor = "/tmp"
	var goruntuler := [
		["onizle_genel", Vector3(0, 4.5, 13), Vector3(0, 0.6, 0)],
		["onizle_yakin", Vector3(x - 4 + 3.8, 1.6, 4.2), Vector3(x - 4.0, 0.7, 0)],
		["onizle_arka", Vector3(x - 4 - 3.5, 1.7, -4.0), Vector3(x - 4.0, 0.7, 0)],
	]
	if secili.size() == 1:
		get_child(get_child_count() - 2).rotation_degrees.y = 0
		var c := Vector3(-8, 0, 0)
		goruntuler = [
			["onizle_genel", c + Vector3(-3.9, 1.45, -4.7), c + Vector3(0, 0.62, -0.2)],
			["onizle_yakin", c + Vector3(-6.2, 0.95, 0.0), c + Vector3(0, 0.62, 0)],
			["onizle_arka", c + Vector3(3.7, 1.7, 4.6), c + Vector3(0, 0.62, 0.2)],
			["onizle_far", c + Vector3(-1.9, 0.95, -3.4), c + Vector3(-0.55, 0.6, -1.9)],
		]
	for g in goruntuler:
		kam.position = g[1]
		kam.look_at(g[2])
		for i in 4:
			await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png(klasor.path_join(g[0] + ".png"))
		print("EKRAN ", g[0])
	get_tree().quit()
