extends Node
## Kalıcı oyun durumu ve kayıt (user://kayit2.json).

const YOL := "user://kayit2.json"
var yol := YOL
var gun := 1
var para := 60000
var yildiz := 0
var itibar := 40
var yuvalar: Array = []      # {urun, adet} ; urun boş olabilir
var depo := {}               # urun -> adet
var yolda := {}              # yarın sabah gelecek siparişler
var urunler: Array = []      # satışta olan çeşitler
var gel := {}                # alınan geliştirmeler
var personel := {}           # ad -> seviye
var kasiyer_acik := true
var defter := {}             # kişi -> {borc, gun, guven}
var gorev := 0
var en_ciro := 0
var gece := false
var hikaye := false
var muzik := true
var efekt := true
var gorulen := {}            # ilk karşılaşma ipuçları
var kayit_var := false


func _ready() -> void:
	sifirla()
	yukle()


func sifirla() -> void:
	gun = 1
	para = 60000
	yildiz = 0
	itibar = 40
	gorulen = {}
	depo = {}
	yolda = {}
	gel = {}
	personel = {}
	kasiyer_acik = true
	defter = {}
	gorev = 0
	en_ciro = 0
	gece = false
	hikaye = false
	urunler = Veri.BASLANGIC.duplicate()
	yuvalar = []
	for i in Veri.GOZ:
		yuvalar.append({"urun": "", "adet": 0})
	for u: String in urunler:
		yerlestir(u)
		depo[u] = {"makarna": 9, "cay": 6, "seker": 8, "biskuvi": 10, "ekmek": 14}[u]
	# dededen kalan birkaç parça mal
	yuvalar[yuva_bul("makarna")]["adet"] = 2
	yuvalar[yuva_bul("cay")]["adet"] = 3
	kayit_var = false


const ALAN := ["gun", "para", "yildiz", "itibar", "yuvalar", "depo", "yolda", "urunler", "gel", "personel", "kasiyer_acik", "defter", "gorev", "en_ciro", "gece", "hikaye", "muzik", "efekt", "gorulen"]


func kaydet() -> void:
	var d := {"v": 2}
	for a: String in ALAN:
		d[a] = get(a)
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
	if not d is Dictionary or int(d.get("v", 0)) != 2:
		return false
	for a: String in ALAN:
		if not d.has(a):
			continue
		var simdi: Variant = get(a)
		match typeof(simdi):
			TYPE_INT:
				set(a, int(d[a]))
			TYPE_BOOL:
				set(a, bool(d[a]))
			TYPE_DICTIONARY:
				var t := {}
				for k: String in d[a]:
					var v: Variant = d[a][k]
					t[k] = int(v) if v is float and a in ["depo", "yolda", "personel"] else v
				set(a, t)
	urunler = (d["urunler"] as Array).filter(func(u: Variant) -> bool: return Veri.URUN.has(u))
	for i in mini((d["yuvalar"] as Array).size(), yuvalar.size()):
		var y: Dictionary = d["yuvalar"][i]
		yuvalar[i] = {"urun": str(y["urun"]) if Veri.URUN.has(y["urun"]) else "", "adet": int(y["adet"])}
	kayit_var = true
	return true


func var_mi(g: String) -> bool:
	return gel.has(g)


func seviye(p: String) -> int:
	return int(personel.get(p, 0))


func birim_acik(ad: String) -> bool:
	return ad in ["raf1", "ekmek"] or gel.has(ad)


func on_z() -> float:
	return -8.6 if gel.has("genislet") else -6.0


func yuva_bul(u: String) -> int:
	for i in yuvalar.size():
		if yuvalar[i]["urun"] == u:
			return i
	return -1


func rafta(u: String) -> int:
	var i := yuva_bul(u)
	return int(yuvalar[i]["adet"]) if i >= 0 else 0


## Ürüne uygun boş göz; yoksa -1
func bos_goz(u: String) -> int:
	var i := 0
	for b: Dictionary in Veri.BIRIM:
		if b["yer"] == Veri.URUN[u]["yer"] and birim_acik(b["ad"]):
			for k in int(b["n"]):
				if yuvalar[i + k]["urun"] == "":
					return i + k
		i += int(b["n"])
	return -1


func yerlestir(u: String) -> bool:
	if yuva_bul(u) >= 0:
		return true
	var i := bos_goz(u)
	if i < 0:
		return false
	yuvalar[i] = {"urun": u, "adet": 0}
	return true


## Sabah elde olması iyi olan toplam
func hedef(u: String) -> int:
	var kap := Veri.kapasite(u)
	return int(kap * 1.25) if Veri.URUN[u]["yer"] != "ekmek" else int(kap * 1.3)


func toplam(u: String) -> int:
	return rafta(u) + int(depo.get(u, 0)) + int(yolda.get(u, 0))


## Eksiğe göre önerilen koli sayısı. aksam: rafta kalan ekmek bayatlar, sayılmaz
func oneri(u: String, aksam: bool) -> int:
	var eld := toplam(u)
	if Veri.URUN[u]["yer"] == "ekmek" and aksam:
		eld = int(yolda.get(u, 0))
	return maxi(0, int(ceil(float(hedef(u) - eld - 1) / Veri.koli(u))))


func mal_degeri() -> int:
	var t := 0
	for u: String in urunler:
		t += toplam(u) * int(Veri.URUN[u]["alis"])
	return t


func dekor() -> int:
	var n := 0
	for d: String in Veri.DEKOR:
		if gel.has(d):
			n += 1
	return n


func borc_toplam() -> int:
	var t := 0
	for k: String in defter:
		t += int(defter[k]["borc"])
	return t


func gorev_bitti(id: String) -> bool:
	if id.begins_with("cesit"):
		return urunler.size() >= int(id.trim_prefix("cesit"))
	if id.begins_with("sat"):
		return en_ciro >= int(id.trim_prefix("sat")) * 100
	if Veri.PERSONEL.has(id):
		return personel.has(id)
	if Veri.GELISTIRME.has(id):
		return gel.has(id)
	if id == "gun1":
		return gun > 1 or gece
	return gorulen.has(id)
