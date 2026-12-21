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
var pay := 60                # mahalle payı (zincire karşı, yüzde)
var fiyat_un := 50           # fiyat ünü: mahallede fiyatların nasıl konuşuluyor (0 pahalı, 100 ucuz)
var fiyat := {}              # urun -> yüzde (100 = liste fiyatı)
var zam := 100               # toptancı fiyat endeksi
var rozet := {}
var sayac := {}
var unvan := ""
var olay := {}               # senaryo kayıtları (dede_tamam, final...)
var hikaye_bitti := false
var grafik := 2 if PC.aktif() else 1  # 0 pil dostu, 1 dengeli, 2 akıcı (PC'de varsayılan yüksek)
var esya := {}               # dedenin eşyaları
var kozmetik := {}           # alınan görünümler
var gorunum := {}            # kategori -> seçili
var subeler := {}            # id -> {raf, kisi, dekor, son, mudur, yelpaze, fiyat}
var holding := {}
var gun_kilidi := true       # geliştirmelerin günü gelmeden açılmaması (testler kapatabilir)            # Halil Holding: zincir, depo, kamyon, pay, MegaMart…
var en_ciro := 0
var gece := false
var hikaye := false
var muzik := true
var efekt := true
var gorulen := {}            # ilk karşılaşma ipuçları
var kayit_var := false
var mekan := "bakkal"         # bakkal ya da market (Halil Market)


func _ready() -> void:
	Dil.basla()
	sifirla()
	yukle()


func sifirla() -> void:
	mekan = "bakkal"
	un_kar = 0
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
	pay = 60
	fiyat_un = AlimAyar.UN_BASLANGIC
	fiyat = {}
	zam = 100
	rozet = {}
	sayac = {}
	unvan = ""
	olay = {"barkod_gecis": true}   # yeni oyunda okuyucu hediye edilmez, 3. gün alınır
	hikaye_bitti = false
	esya = {}
	kozmetik = {}
	gorunum = {}
	subeler = {}
	holding = {}
	gece = false
	hikaye = false
	urunler = Veri.BASLANGIC.duplicate()
	yuvalar = []
	yb_sifirla()
	for i in Veri.goz():
		yuvalar.append({"urun": "", "adet": 0})
	for u: String in urunler:
		yerlestir(u)
		depo[u] = {"makarna": 9, "cay": 6, "seker": 8, "biskuvi": 10, "ekmek": 14}[u]
	# dededen kalan birkaç parça mal
	yuvalar[yuva_bul("makarna")]["adet"] = 2
	yuvalar[yuva_bul("cay")]["adet"] = 3
	kayit_var = false


const ALAN := ["gun", "para", "yildiz", "itibar", "yuvalar", "depo", "yolda", "urunler", "gel", "personel", "kasiyer_acik", "defter", "gorev", "en_ciro", "gece", "hikaye", "muzik", "efekt", "gorulen", "pay", "fiyat", "zam", "rozet", "sayac", "unvan", "olay", "hikaye_bitti", "grafik", "esya", "kozmetik", "gorunum", "subeler", "mekan", "un_kar", "holding", "fiyat_un"]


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
	# eski kayıtta fiyat ünü yok: ortadan başlar
	fiyat_un = AlimAyar.UN_BASLANGIC
	for a: String in ALAN:
		if not d.has(a):
			continue
		var simdi: Variant = get(a)
		match typeof(simdi):
			TYPE_INT:
				set(a, int(d[a]))
			TYPE_BOOL:
				set(a, bool(d[a]))
			TYPE_STRING:
				set(a, str(d[a]))
			TYPE_DICTIONARY:
				var t := {}
				for k: String in d[a]:
					var v: Variant = d[a][k]
					t[k] = int(v) if v is float and a in ["depo", "yolda", "personel", "fiyat", "sayac"] else v
				set(a, t)
	urunler = (d["urunler"] as Array).filter(func(u: Variant) -> bool: return Veri.URUN.has(u))
	yuvalar = []
	yb_sifirla()
	for i in Veri.goz():
		yuvalar.append({"urun": "", "adet": 0})
	var eski_y: Array = d["yuvalar"]
	if mekan == "market" and eski_y.size() == yuvalar.size() - 12:
		# sağ duvar rafları eklenmeden önceki kayıt: 12 boş göz araya girer
		var ix := Veri.birim_bas("m_raf15")
		eski_y = eski_y.duplicate()
		for k in 12:
			eski_y.insert(ix, {"urun": "", "adet": 0})
		d["yuvalar"] = eski_y
	for i in mini((d["yuvalar"] as Array).size(), yuvalar.size()):
		var y: Dictionary = d["yuvalar"][i]
		yuvalar[i] = {"urun": str(y["urun"]) if Veri.URUN.has(y["urun"]) else "", "adet": int(y["adet"])}
	yb_sifirla()
	if not olay.has("barkod_gecis"):
		olay["barkod_gecis"] = true
		if gun >= 2 and not gel.has("barkod"):
			gel["barkod"] = true
	if mekan == "market" and not olay.has("kat_diz"):
		kategoriye_diz()
	kayit_var = true
	return true


func fiyat_yuzde(u: String) -> int:
	return int(fiyat.get(u, 100))


func satis(u: String) -> int:
	return int(round(float(Veri.URUN[u]["satis"]) * zam / 100.0 * fiyat_yuzde(u) / 100.0 / 25.0)) * 25


func alis(u: String) -> int:
	# merkez depo ve kendi marka toptan alışı ucuzlatır
	var f := int(Veri.URUN[u]["alis"]) * zam / 100
	if not holding.is_empty():
		f = int(f * (1.0 - Holding.indirim()))
	return f


## Ucuz ürün daha çok satılır
func fiyat_etki(u: String) -> float:
	return pow(100.0 / fiyat_yuzde(u), 2.2)


func fiyat_endeksi() -> float:
	if urunler.is_empty():
		return 100.0
	var t := 0.0
	for u: String in urunler:
		t += fiyat_yuzde(u)
	return t / urunler.size()


func say(k: String, n: int = 1) -> void:
	sayac[k] = int(sayac.get(k, 0)) + n


func zincir() -> String:
	if hikaye_bitti or gun > Veri.FINAL_GUN or mekan == "market":
		return "kapali"
	return "insaat" if gun < 3 else "acik"


func var_mi(g: String) -> bool:
	return gel.has(g)


## Şart sağlandı mı? Markette bakkala ait yapılar (ikinci raf, genişletme…) aranmaz
const BAKKAL_YAPI := ["raf2", "raf3", "raf4", "dolap1", "dolap2", "genislet"]


func sart_tamam(s: String) -> bool:
	if s == "" or gel.has(s) or personel.has(s):
		return true
	return mekan == "market" and s in BAKKAL_YAPI


## Halil Market'in ünü: biriken kârla yükselir; daha çok müşteri, daha dolu sepet
const UN_ESIK := [500000, 1500000, 4000000, 8000000, 15000000, 30000000]
var un_kar := 0


func un() -> int:
	var n := 0
	for e: int in UN_ESIK:
		if un_kar >= e:
			n += 1
	return n


func seviye(p: String) -> int:
	return int(personel.get(p, 0))


## Bakkal ya da market: göz listesi boşaltılıp yeni yerin boyuna getirilir
func mekan_ayarla(m: String) -> void:
	mekan = m
	yuvalar = []
	yb_sifirla()
	for i in Veri.goz():
		yuvalar.append({"urun": "", "adet": 0})


func birim_acik(ad: String) -> bool:
	if mekan == "market":
		for b: Dictionary in Veri.BIRIM_M:
			if b["ad"] == ad:
				return b.get("acik", false) or gel.has(b.get("gel", ad))
		return false
	return ad in ["raf1", "ekmek"] or gel.has(ad)


func sec(k: String) -> String:
	return str(gorunum.get(k, {"duvar": "krem", "fayans": "fayans", "zemin": "zemin", "isik": "sicak"}[k]))


func on_z() -> float:
	if mekan == "market":
		return -15.0
	return -8.6 if gel.has("genislet") else -6.0


# ürün -> göz önbelleği: her karede yüzlerce kez soruluyor. İsabet doğrulanır;
# ıska olursa tablo karede en fazla bir kez baştan kurulur.
var _yb := {}
var _yb_kare := -1


## Göz düzeni elle değiştiğinde önbellek tazelensin
func yb_sifirla() -> void:
	_yb_kare = -1
	_yb.clear()


func yuva_bul(u: String) -> int:
	var i: int = _yb.get(u, -1)
	if i >= 0 and i < yuvalar.size() and yuvalar[i]["urun"] == u:
		return i
	var k := Engine.get_process_frames()
	if k != _yb_kare or i >= 0:
		_yb_kare = k
		_yb.clear()
		for j in yuvalar.size():
			var x: String = yuvalar[j]["urun"]
			if x != "" and not _yb.has(x):
				_yb[x] = j
		return _yb.get(u, -1)
	return -1


func rafta(u: String) -> int:
	var i := yuva_bul(u)
	return int(yuvalar[i]["adet"]) if i >= 0 else 0


## Ürüne uygun boş göz; yoksa -1
func bos_goz(u: String) -> int:
	if mekan == "market":
		return _bos_goz_market(u)
	var i := 0
	for b: Dictionary in Veri.birimler():
		if b["yer"] == Veri.URUN[u]["yer"] and birim_acik(b["ad"]):
			for k in int(b["n"]):
				if yuvalar[i + k]["urun"] == "":
					return i + k
		i += int(b["n"])
	return -1


## Markette ürün önce kendi tabelasının rafına gider. Orası doluysa başka rafa geçer,
## ama o rafın kendi ürünlerine ayrılan gözleri boş bırakılır.
func _bos_goz_market(u: String) -> int:
	var yer: String = Veri.URUN[u]["yer"]
	var tb := Veri.tercih(u)
	var bl: Array = []
	var i := 0
	for b: Dictionary in Veri.birimler():
		if b["yer"] == yer and birim_acik(b["ad"]):
			bl.append([b, i])
		i += int(b["n"])
	for x: Array in bl:
		if x[0]["ad"] == tb:
			var j := _ilk_bos(x[1], int(x[0]["n"]))
			if j >= 0:
				return j
	for gec in 2:
		for xi in range(bl.size() - 1, -1, -1):
			var x: Array = bl[xi]
			var bas: int = x[1]
			var n := int(x[0]["n"])
			var bos := 0
			for k in n:
				if yuvalar[bas + k]["urun"] == "":
					bos += 1
			var ayrilan := 0
			if gec == 0:
				for p: String in Veri.RAF_TERCIH.get(x[0]["ad"], []):
					if p != u and yuva_bul(p) < 0:
						ayrilan += 1
			if bos > ayrilan:
				var j := _ilk_bos(bas, n)
				if j >= 0:
					return j
	return -1


func _ilk_bos(bas: int, n: int) -> int:
	for k in n:
		if yuvalar[bas + k]["urun"] == "":
			return bas + k
	return -1


## Eski kayıtlarda ürünler sırayla dizilmişti: tabelalarına göre yeniden yerleştir
func kategoriye_diz() -> void:
	var eski := {}
	for y: Dictionary in yuvalar:
		if y["urun"] != "":
			eski[y["urun"]] = int(y["adet"])
	for k in yuvalar.size():
		yuvalar[k] = {"urun": "", "adet": 0}
	yb_sifirla()
	# önce kendi rafı olanlar, sonra ötekiler
	var l := urunler.duplicate()
	l.sort_custom(func(a: String, b: String) -> bool: return (Veri.tercih(a) != "") and (Veri.tercih(b) == ""))
	for u: String in l:
		var n := int(eski.get(u, 0))
		var j := bos_goz(u)
		if j >= 0:
			yuvalar[j] = {"urun": u, "adet": mini(n, Veri.kapasite(u))}
			yb_sifirla()
			n -= mini(n, Veri.kapasite(u))
		if n > 0:
			depo[u] = int(depo.get(u, 0)) + n
	olay["kat_diz"] = true


func yerlestir(u: String) -> bool:
	if yuva_bul(u) >= 0:
		return true
	var i := bos_goz(u)
	if i < 0:
		return false
	yuvalar[i] = {"urun": u, "adet": 0}
	yb_sifirla()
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
	if Veri.PERSONEL.has(id) or id == "kasiyer2":
		return personel.has(id)
	if Veri.GELISTIRME.has(id):
		return gel.has(id)
	if id == "gun10":
		return gun >= 10
	if id == "usta":
		return unvan != ""
	if id == "gun1":
		return gun > 1 or gece
	return gorulen.has(id)
