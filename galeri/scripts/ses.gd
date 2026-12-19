extends Node
## Sesler: motor (hıza göre perde), çarpma, arayüz tıkı, kapı.

var _motor: AudioStreamPlayer
var _kisa: Array[AudioStreamPlayer] = []
var _sesler := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for ad in ["carpma", "tik", "kapi", "makine_tr", "makine_bip", "para_kagit", "para_deste"]:
		_sesler[ad] = load("res://ses/%s.wav" % ad)
	_motor = AudioStreamPlayer.new()
	var m: AudioStreamWAV = load("res://ses/motor.wav")
	m.loop_mode = AudioStreamWAV.LOOP_FORWARD
	m.loop_end = m.get_length() * m.mix_rate
	_motor.stream = m
	_motor.volume_db = -14.0
	add_child(_motor)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_kisa.append(p)
	Ayar.degisti.connect(_ayar)
	_ayar()


func _ayar() -> void:
	AudioServer.set_bus_mute(0, not Ayar.ses_acik)


func cal(ad: String, ses_db := 0.0, perde := 1.0) -> void:
	if not _sesler.has(ad):
		return
	for p in _kisa:
		if not p.playing:
			p.stream = _sesler[ad]
			p.volume_db = ses_db
			p.pitch_scale = perde
			p.play()
			return


func motor_calis(acik: bool) -> void:
	if acik and not _motor.playing:
		_motor.play()
	elif not acik and _motor.playing:
		_motor.stop()


## oran: 0 rölanti .. 1 en yüksek devir, gaz: 0..1
func motor_ayarla(oran: float, gaz: float) -> void:
	_motor.pitch_scale = lerpf(0.75, 2.1, clampf(oran, 0.0, 1.0)) + gaz * 0.08
	_motor.volume_db = lerpf(-17.0, -9.0, clampf(oran * 0.7 + gaz * 0.4, 0.0, 1.0))


## Kasaba ortam sesi (kuş cıvıltısı) oyuncunun isteğiyle kaldırıldı.
func ortam_calis(_acik: bool) -> void:
	pass
