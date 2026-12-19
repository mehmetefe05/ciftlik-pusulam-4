extends Node
## Oyuncu ayarları: kontrol tipi, grafik kalitesi, FPS göstergesi. user:// içinde saklanır.

signal degisti

const DOSYA := "user://ayarlar.cfg"

## "oklar": sol/sağ ok + pedallar, "direksiyon": döndürülen direksiyon + pedallar
var kontrol := "oklar"
## 0 düşük, 1 orta, 2 yüksek
var kalite := 1
var fps_goster := false
var ses_acik := true


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(DOSYA) == OK:
		kontrol = c.get_value("oyun", "kontrol", kontrol)
		kalite = c.get_value("oyun", "kalite", kalite)
		fps_goster = c.get_value("oyun", "fps", fps_goster)
		ses_acik = c.get_value("oyun", "ses", ses_acik)
	elif OS.has_feature("mobile"):
		# ilk açılışta zayıf cihazlarda düşük kalite ile başla
		kalite = 0 if OS.get_processor_count() <= 4 else 1


func kaydet() -> void:
	var c := ConfigFile.new()
	c.set_value("oyun", "kontrol", kontrol)
	c.set_value("oyun", "kalite", kalite)
	c.set_value("oyun", "fps", fps_goster)
	c.set_value("oyun", "ses", ses_acik)
	c.save(DOSYA)
	degisti.emit()
