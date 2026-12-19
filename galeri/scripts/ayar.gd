extends Node
## Oyuncu ayarları: kontrol tipi, grafik kalitesi, FPS göstergesi. user:// içinde saklanır.

signal degisti

const DOSYA := "user://ayarlar.cfg"
## Ayar dosyası sürümü: 2'de grafik kalitesi ekran kartına göre bir kez yeniden seçilir.
const SURUM := 2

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
		if int(c.get_value("oyun", "surum", 1)) < SURUM and OS.has_feature("mobile"):
			kalite = onerilen_kalite()
			kaydet()
	elif OS.has_feature("mobile"):
		kalite = onerilen_kalite()


## Tablet ve telefonda ekran kartına göre başlangıç kalitesi. Giriş ve orta seviye
## kartlarda (PowerVR, küçük Mali ve Adreno) gölgesiz, düşük çözünürlüklü ve 30 FPS sabit
## çalışmak takılmayı en çok azaltır.
func onerilen_kalite() -> int:
	var ad := RenderingServer.get_video_adapter_name().to_lower()
	for zayif in ["powervr", "mali-t", "mali-g31", "mali-g51", "mali-g52", "mali-g57", "mali-g68", "adreno (tm) 3",
			"adreno (tm) 4", "adreno (tm) 5", "adreno (tm) 610", "adreno (tm) 612", "adreno (tm) 613", "adreno (tm) 618"]:
		if ad.contains(zayif):
			return 0
	if OS.get_processor_count() <= 4:
		return 0
	return 1


func kaydet() -> void:
	var c := ConfigFile.new()
	c.set_value("oyun", "kontrol", kontrol)
	c.set_value("oyun", "kalite", kalite)
	c.set_value("oyun", "fps", fps_goster)
	c.set_value("oyun", "ses", ses_acik)
	c.set_value("oyun", "surum", SURUM)
	c.save(DOSYA)
	degisti.emit()
