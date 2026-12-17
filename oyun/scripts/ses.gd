extends Node
## Ses efektleri ve müzik.

var _c := {}
var _muzik: AudioStreamPlayer


func _ready() -> void:
	for n: String in ["bip", "birak", "al", "koli", "poset", "kagit", "madeni", "cekmece", "tus", "pos_tamam", "mutlu", "kepenk", "kapi", "hata"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://ses/%s.wav" % n)
		p.volume_db = -5.0
		p.max_polyphony = 3
		add_child(p)
		_c[n] = p
	_muzik = AudioStreamPlayer.new()
	var m := (load("res://ses/muzik.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	m.loop_mode = AudioStreamWAV.LOOP_FORWARD
	m.loop_end = int(m.get_length() * m.mix_rate)
	_muzik.stream = m
	_muzik.volume_db = -15.0
	add_child(_muzik)
	ayar()


func ayar() -> void:
	if Durum.muzik and not _muzik.playing:
		_muzik.play()
	elif not Durum.muzik:
		_muzik.stop()


func cal(n: String, perde: float = 1.0) -> void:
	if Durum.efekt and _c.has(n):
		_c[n].pitch_scale = perde
		_c[n].play()
