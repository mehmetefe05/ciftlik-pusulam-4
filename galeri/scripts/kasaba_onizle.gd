extends Node3D
## Geliştirme: kasabayı birkaç açıdan çeker.  godot -- kasaba_onizle

func _ready() -> void:
	var o := Ortam.new()
	add_child(o)
	o.saat_ayarla(10.0)
	var k := Kasaba.new()
	add_child(k)
	var kam := Camera3D.new()
	kam.far = 1500
	add_child(kam)
	var klasor := OS.get_environment("EKRAN_KLASOR")
	if klasor == "":
		klasor = "/tmp"
	var acilar := [
		["kus", Vector3(-60, 260, 260), Vector3(0, 0, 0)],
		["galeri", Vector3(-180, 9, -12), Vector3(-196, 1, 24)],
		["cadde", Vector3(-60, 3, -2), Vector3(40, 2, 0)],
		["meydan", Vector3(30, 12, 40), Vector3(0, 1, 0)],
		["benzin", Vector3(-195, 6, -5), Vector3(-214, 2, -26)],
		["villa", Vector3(150, 25, -130), Vector3(186, 10, -214)],
	]
	for a in acilar:
		kam.position = a[1]
		kam.look_at(a[2])
		for i in 5:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(klasor.path_join("kasaba_" + a[0] + ".png"))
		print("EKRAN ", a[0])
	get_tree().quit()
