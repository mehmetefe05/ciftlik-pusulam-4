extends Node
## Kalıcı oyun durumu ve kayıt (user://kayit.json).

const YOL := "user://kayit.json"
var yol := YOL
var gun := 1
var para := 150000
var yildiz := 0
var itibar := 50
var yuvalar: Array = []      # {yer, urun, adet}
var depo := {}               # urun -> adet
var muzik := true
var efekt := true
var gorulen := {}            # ilk karşılaşma ipuçları
var kayit_var := false


func _ready() -> void:
	sifirla()
	yukle()


func sifirla() -> void:
	gun = 1
	para = 150000
	yildiz = 0
	itibar = 50
	gorulen = {}
	yuvalar = []
	depo = {}
	for u: String in Veri.DUZEN:
		yuvalar.append({"yer": Veri.URUN[u]["yer"], "urun": u, "adet": 0})
	# babadan kalan mal: birkaç göz dolu, gerisi koliyle geldi
	for i in yuvalar.size():
		var u: String = yuvalar[i]["urun"]
		var kap := Veri.kapasite(u)
		if i % 2 == 0 and Veri.URUN[u]["yer"] != "ekmek":
			yuvalar[i]["adet"] = int(ceil(kap * .7))
			depo[u] = hedef(u) - int(yuvalar[i]["adet"])
		else:
			depo[u] = hedef(u)
	kayit_var = false


func kaydet() -> void:
	var d := {"v": 1, "gun": gun, "para": para, "yildiz": yildiz, "itibar": itibar, "yuvalar": yuvalar, "depo": depo, "muzik": muzik, "efekt": efekt, "gorulen": gorulen}
	var f := FileAccess.open(yol + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(yol + ".tmp", yol)
	kayit_var = true


func yukle() -> bool:
	if not FileAccess.file_exists(yol):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
	if not d is Dictionary or not d.has("yuvalar"):
		return false
	gun = int(d["gun"])
	para = int(d["para"])
	yildiz = int(d["yildiz"])
	itibar = int(d.get("itibar", 50))
	muzik = bool(d.get("muzik", true))
	efekt = bool(d.get("efekt", true))
	gorulen = d.get("gorulen", {})
	var y: Array = d["yuvalar"]
	for i in mini(y.size(), yuvalar.size()):
		if Veri.URUN.has(y[i]["urun"]):
			yuvalar[i] = {"yer": str(y[i]["yer"]), "urun": str(y[i]["urun"]), "adet": int(y[i]["adet"])}
	depo = {}
	for k: String in d["depo"]:
		if Veri.URUN.has(k):
			depo[k] = int(d["depo"][k])
	kayit_var = true
	return true


func yuva_bul(u: String) -> int:
	for i in yuvalar.size():
		if yuvalar[i]["urun"] == u:
			return i
	return -1


## Sabah elde olması istenen toplam (raf + depo)
func hedef(u: String) -> int:
	var kap := Veri.kapasite(u)
	return kap * 2 if Veri.URUN[u]["yer"] != "ekmek" else int(kap * 1.5)


## Toptancı, raf + depo hedefin altına düşen ürünü tamamlar. Dönen: ödenen tutar.
func toptanci() -> int:
	var gider := 0
	for u: String in Veri.DUZEN:
		var eksik := hedef(u) - int(depo.get(u, 0)) - int(yuvalar[yuva_bul(u)]["adet"])
		var alis: int = Veri.URUN[u]["alis"]
		while eksik > 0 and para - gider >= alis:
			depo[u] = int(depo.get(u, 0)) + 1
			gider += alis
			eksik -= 1
	para -= gider
	return gider
