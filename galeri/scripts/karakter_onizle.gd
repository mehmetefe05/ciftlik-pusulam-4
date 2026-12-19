extends Node3D
## Geliştirme aracı: karakterin oturma/ayakta duruşunu önden ve yandan gösterir.

func _ready() -> void:
	var gi_tmp := GaleriIs.new(null)
	var isik := DirectionalLight3D.new()
	isik.rotation = Vector3(-0.8, 0.6, 0)
	add_child(isik)
	var ort := WorldEnvironment.new()
	ort.environment = Environment.new()
	ort.environment.background_mode = Environment.BG_COLOR
	ort.environment.background_color = Color(0.5, 0.6, 0.7)
	ort.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	ort.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(ort)
	for i in 2:
		var k := gi_tmp.karakter("character-male-b")
		add_child(k)
		k.position = Vector3(-0.8 + i * 1.6, 0, 0)
		var ap := GaleriIs._anim_bul(k)
		ap.play("sit" if i == 0 else "idle")
	var zemin := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6, 6)
	zemin.mesh = pm
	add_child(zemin)
	var kutu := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.46, 0.51, 0.46)
	kutu.mesh = bm
	kutu.position = Vector3(-0.8, 0.255, 0)
	add_child(kutu)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(1.8, 1.4, 3.2)
	kam.look_at(Vector3(0, 0.7, 0))
	kam.current = true
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/ek/karakter.png")
	get_tree().quit()
