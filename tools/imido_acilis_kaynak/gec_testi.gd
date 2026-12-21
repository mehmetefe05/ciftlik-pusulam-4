extends SceneTree
# Dokununca geçme ve kendiliğinden bitme testi
var sahne
var bitis := -1.0
var t := 0.0
var asama := 0
func _initialize():
	sahne = load("res://imido_acilis/acilis.tscn").instantiate()
	sahne.sonraki_sahne = ""
	sahne.ses_acik = false
	root.add_child(sahne)
	sahne.bitti.connect(func(): bitis = t)
func _process(d):
	t += d
	if asama == 0 and t > 0.6:
		var e := InputEventScreenTouch.new(); e.pressed = true; e.position = Vector2(400, 300)
		Input.parse_input_event(e); asama = 1
	if asama == 1 and t > 1.5:
		print("GECME: bitti sinyali ", bitis, " sn")
		if bitis < 0 or bitis > 1.0:
			print("HATA: dokunuş geçmedi"); quit(1); return false
		sahne.queue_free()
		sahne = load("res://imido_acilis/acilis.tscn").instantiate()
		sahne.sonraki_sahne = ""; sahne.ses_acik = false
		bitis = -1.0; t = 0.0
		root.add_child(sahne)
		sahne.bitti.connect(func(): bitis = t)
		asama = 2
	if asama == 2 and t > 4.0:
		print("KENDILIGINDEN: bitti sinyali ", bitis, " sn")
		if bitis < 3.0 or bitis > 3.8:
			print("HATA: süre beklenmedik"); quit(1); return false
		print("TAMAM"); quit(0)
	return false
