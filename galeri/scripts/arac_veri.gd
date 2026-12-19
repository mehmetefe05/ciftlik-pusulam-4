class_name AracVeri
extends RefCounted
## Araç veri sistemi: katalog (24 model), bir aracın durum puanları, kusurları ve piyasa değeri.
## Kişi tipleri (satıcı ve alıcı) ve pazarlık davranışları da burada.
## Sayılar bilerek gerçekçi değil, oyun dengesine göre.

const KATALOG := [
	# Ucuz (2.000 - 5.000)
	{"ad": "Fiyat Lineo", "sinif": "Ucuz", "model": "korolla", "taban": 5400, "yil": [1997, 2006]},
	{"ad": "Renolt Klio", "sinif": "Ucuz", "model": "klio", "taban": 6500, "yil": [1999, 2008]},
	{"ad": "Opal Korsa", "sinif": "Ucuz", "model": "klio", "taban": 6000, "yil": [1998, 2007]},
	{"ad": "Hyunday Aksent", "sinif": "Ucuz", "model": "korolla", "taban": 6800, "yil": [2000, 2009]},
	{"ad": "Fiyat Dobla", "sinif": "Ucuz", "model": "pikap", "taban": 7500, "yil": [2001, 2010]},
	# Orta (5.000 - 12.000)
	{"ad": "Volksvagen Gulf", "sinif": "Orta", "model": "gulf", "taban": 12300, "yil": [2005, 2013]},
	{"ad": "Fort Fokus", "sinif": "Orta", "model": "gulf", "taban": 11100, "yil": [2005, 2013]},
	{"ad": "Toyoda Korolla", "sinif": "Orta", "model": "korolla", "taban": 13200, "yil": [2006, 2014]},
	{"ad": "Renolt Megan", "sinif": "Orta", "model": "klio", "taban": 10500, "yil": [2006, 2014]},
	{"ad": "Dasia Dastir", "sinif": "Orta", "model": "pikap", "taban": 14200, "yil": [2010, 2017]},
	# İyi (12.000 - 30.000)
	{"ad": "Volksvagen Pasat", "sinif": "İyi", "model": "korolla", "taban": 21800, "yil": [2012, 2019]},
	{"ad": "Handa Sivik", "sinif": "İyi", "model": "korolla", "taban": 19000, "yil": [2012, 2019]},
	{"ad": "Skode Süperb", "sinif": "İyi", "model": "korolla", "taban": 24100, "yil": [2013, 2020]},
	{"ad": "Toyoda RAF4", "sinif": "İyi", "model": "pikap", "taban": 27600, "yil": [2013, 2020]},
	{"ad": "Fort Rencır", "sinif": "İyi", "model": "pikap", "taban": 25300, "yil": [2012, 2019]},
	# Lüks (30.000 - 100.000)
	{"ad": "Bavyera 5", "sinif": "Lüks", "model": "korolla", "taban": 52000, "yil": [2015, 2022]},
	{"ad": "Mersedez E", "sinif": "Lüks", "model": "korolla", "taban": 58000, "yil": [2015, 2022]},
	{"ad": "Oudi A6", "sinif": "Lüks", "model": "korolla", "taban": 50000, "yil": [2015, 2022]},
	{"ad": "Range Rober", "sinif": "Lüks", "model": "pikap", "taban": 72000, "yil": [2016, 2023]},
	{"ad": "Porshe 911", "sinif": "Lüks", "model": "gulf", "taban": 90000, "yil": [2014, 2022]},
	# Klasik
	{"ad": "Tofaz Şahan", "sinif": "Klasik", "model": "sahan", "taban": 6000, "yil": [1985, 2001]},
	{"ad": "Anadal", "sinif": "Klasik", "model": "sahan", "taban": 13000, "yil": [1972, 1984]},
	{"ad": "Renolt Torus", "sinif": "Klasik", "model": "sahan", "taban": 5200, "yil": [1980, 1997]},
	{"ad": "Volksvagen Vosvos", "sinif": "Klasik", "model": "klio", "taban": 15000, "yil": [1968, 1985]},
]

const PARCALAR := ["kaporta", "boya", "lastik", "ic", "motor"]
const PARCA_ADI := {"kaporta": "Kaporta", "boya": "Boya", "lastik": "Lastik ve jant", "ic": "İç döşeme", "motor": "Motor (kaput)"}

## ad, parça, göz kontrolünde fark edilme olasılığı, değere etkisi (oran)
const KUSURLAR := [
	["Ön tamponda çizikler var", "kaporta", 0.95, 0.03],
	["Sağ çamurlukta göçük var", "kaporta", 0.9, 0.06],
	["Arka kapıda vuruk var", "kaporta", 0.85, 0.05],
	["Bir kapı boyalı, renk tonu farklı", "boya", 0.7, 0.05],
	["Kaput değişmiş gibi", "boya", 0.55, 0.07],
	["Tavanda dolu izleri var", "boya", 0.8, 0.05],
	["Boya solmuş, cila istiyor", "boya", 0.95, 0.03],
	["Lastikler kel", "lastik", 1.0, 0.04],
	["Bir jant eğik", "lastik", 0.8, 0.03],
	["Koltuk yırtık", "ic", 0.95, 0.03],
	["Torpido çatlak", "ic", 0.85, 0.02],
	["İçeride sigara kokusu var", "ic", 0.9, 0.02],
	["Motordan yağ sızıyor", "motor", 0.6, 0.08],
	["Akü zayıf görünüyor", "motor", 0.45, 0.02],
	["Triger kayışı eskimiş", "motor", 0.5, 0.04],
	# gizli kusurlar: göz kontrolüyle görülmez
	["Motor yağ yakıyor", "gizli", 0.0, 0.14],
	["Şanzıman vuruntulu", "gizli", 0.0, 0.12],
	["Kilometre düşürülmüş", "gizli", 0.0, 0.1],
]

const RENKLER := ["c62828", "1e5aa8", "e8e8e4", "d4b36a", "2e7d32", "37474f", "8d1b1b", "f0f0f0", "202326", "9aa1a8",
	"6a4c93", "e07a1f", "3a6b5a", "b8b2a2"]

const SATICILAR := [
	{"tip": "Acil paraya ihtiyacı olan", "iste": [0.9, 1.0], "min": 0.72, "sabir": 5,
		"giris": ["Abi acil paraya ihtiyacım var, arabayı satmam lazım.", "Hemen satmam gerek, makul bir fiyat yeter."]},
	{"tip": "Uyanık satıcı", "iste": [1.15, 1.3], "min": 0.96, "sabir": 6, "gizli": 0.7,
		"giris": ["Tertemiz araba, boyasız değişensiz!", "Böyle temizi bulunmaz, ilk sahibinden."]},
	{"tip": "Dürüst emekli", "iste": [1.0, 1.08], "min": 0.9, "sabir": 4, "durust": true,
		"giris": ["Evladım, yıllarca kullandım, bakımını hep yaptırdım.", "Artık araba kullanmıyorum, iyi birine gitsin."]},
	{"tip": "Mirasçı", "iste": [0.8, 0.95], "min": 0.66, "sabir": 3,
		"giris": ["Babamdan kaldı, ben pek anlamam arabadan.", "Garajda duruyordu, elden çıkaralım dedik."]},
]

const ALICILAR := [
	{"tip": "Pazarlıkçı dayı", "ac": 0.74, "ust": 1.02, "sabir": 7, "agirlik": 3,
		"giris": ["Şuna bakıyordum, son fiyat ne olur?", "Yeğenime araba bakıyorum, pazarlık payı var mı?"]},
	{"tip": "Aceleci", "ac": 0.92, "ust": 1.12, "sabir": 2, "agirlik": 2,
		"giris": ["Hemen araba lazım, bugün alırım.", "Vaktim yok, fiyat uygunsa hemen alıyorum."]},
	{"tip": "Detaycı", "ac": 0.84, "ust": 1.0, "sabir": 5, "agirlik": 2, "detayci": true,
		"giris": ["Bir bakayım, her yerini inceleyeceğim.", "Ekspertiz yaptırmadan almam ama önce konuşalım."]},
	{"tip": "Zengin genç", "ac": 0.95, "ust": 1.25, "sabir": 4, "agirlik": 1,
		"giris": ["Abi bu araba güzelmiş, kaça veriyorsun?", "Bunu beğendim, fiyatı ne?"]},
	{"tip": "Aile", "ac": 0.85, "ust": 1.05, "sabir": 5, "agirlik": 2, "soru": true,
		"giris": ["Çocuklar için güvenli bir araba arıyoruz.", "Ailemize bir araba bakıyoruz, kusuru var mı?"]},
	{"tip": "Esnaf", "ac": 0.8, "ust": 1.0, "sabir": 5, "agirlik": 2, "bozuk": true,
		"giris": ["Dükkân için iş arabası lazım.", "Mal taşıyacağım, sağlam mı bu?"]},
	{"tip": "Sadece bakan", "ac": 0.6, "ust": 0.0, "sabir": 2, "agirlik": 1, "bakan": true,
		"giris": ["Öylesine bakıyorum, acelem yok.", "Bir fiyat alayım, düşüneceğim."]},
	{"tip": "Dolandırıcı", "ac": 0.9, "ust": 1.08, "sabir": 3, "agirlik": 1, "dolandirici": true,
		"giris": ["Abi beğendim, peşin alırım hemen.", "Nakit param hazır, hemen anlaşalım."]},
]

const ISIMLER := ["Hasan", "Ayşe", "Mehmet", "Fatma", "Ali", "Zeynep", "Mustafa", "Emine", "Hüseyin", "Hatice",
	"İbrahim", "Elif", "Osman", "Selin", "Yusuf", "Merve", "Kemal", "Sevgi", "Ramazan", "Gül"]


static func katalog_bul(ad: String) -> Dictionary:
	for k: Dictionary in KATALOG:
		if k["ad"] == ad:
			return k
	return KATALOG[0]


static func yuvarla(x: float, adim := 50) -> int:
	return int(roundf(x / adim)) * adim


## Yeni bir araç üretir. butce: satıcının arabası oyuncunun parasına göre seçilsin diye üst sınır.
static func uret(rng: RandomNumberGenerator, butce := 1000000, satici: Dictionary = {}) -> Dictionary:
	var adaylar: Array = []
	for k: Dictionary in KATALOG:
		if int(k["taban"]) * 0.6 <= butce:
			adaylar.append(k)
	if adaylar.is_empty():
		adaylar = [KATALOG[0], KATALOG[22]]
	var k: Dictionary = adaylar[rng.randi_range(0, adaylar.size() - 1)]
	var yil := rng.randi_range(k["yil"][0], k["yil"][1])
	var yas := 2026 - yil
	var km := int(clampf(yas * rng.randf_range(9000, 21000), 8000, 420000)) / 1000 * 1000
	if k["sinif"] == "Klasik":
		km = rng.randi_range(60, 260) * 1000
	var a := {
		"ad": k["ad"], "sinif": k["sinif"], "model": k["model"], "taban": k["taban"], "yil": yil, "km": km,
		"renk": RENKLER[rng.randi_range(0, RENKLER.size() - 1)], "kir": rng.randf_range(0.1, 0.55),
		"durum": {}, "kusurlar": [], "ilan": 0, "alis": 0, "bilinen": [], "incelenen": [],
	}
	# parça puanları: yaş ve şansa göre
	for p in PARCALAR:
		var taban := 94.0 - minf(yas, 25.0) * 1.3 + rng.randf_range(-15, 10)
		if k["sinif"] == "Klasik":
			taban = 72.0 + rng.randf_range(-30, 20)
		a["durum"][p] = int(clampf(taban, 25, 100))
	a["pas"] = clampf((yas - 12) * 0.03, 0.0, 0.35) * rng.randf()
	# kusurlar: puanı düşük parçada olasılık yüksek
	var gizli_olasilik: float = satici.get("gizli", 0.18)
	for kus: Array in KUSURLAR:
		var parca: String = kus[1]
		var olas: float
		if parca == "gizli":
			olas = gizli_olasilik * (0.5 if kus[0] != "Kilometre düşürülmüş" else (1.0 if satici.has("gizli") else 0.15))
			olas *= clampf(yas / 14.0, 0.3, 1.3)
		else:
			olas = clampf((80.0 - a["durum"][parca]) / 90.0, 0.04, 0.75)
		if rng.randf() < olas:
			# göz kontrolünde fark edilebilir mi (araç başına bir kez belirlenir)
			var gorulur: bool = rng.randf() < float(kus[2])
			a["kusurlar"].append({"ad": kus[0], "parca": parca, "oran": kus[3], "gorulur": gorulur})
	# dürüst emekli gizli kusurunu kendisi söyler
	if satici.get("durust", false):
		for kus: Dictionary in a["kusurlar"]:
			if kus["parca"] == "gizli":
				a["bilinen"].append(kus["ad"])
	return a


## Aracın gerçek piyasa değeri (oyuncu tam bilmez).
static func deger(a: Dictionary) -> int:
	var k: Dictionary = katalog_bul(a["ad"])
	var orta: float = (k["yil"][0] + k["yil"][1]) * 0.5
	var yil_k := clampf(1.0 + (a["yil"] - orta) * 0.045, 0.55, 1.4)
	if a["sinif"] == "Klasik":
		yil_k = clampf(1.0 + (orta - a["yil"]) * 0.03, 0.8, 1.5)  # klasiklerde eskisi kıymetli
	var km_k := clampf(1.18 - float(a["km"]) / 380000.0, 0.62, 1.18)
	var top := 0.0
	for p in PARCALAR:
		top += float(a["durum"][p])
	var durum_k := 0.65 + 0.5 * (top / PARCALAR.size() / 100.0)
	var kusur := 0.0
	for kus: Dictionary in a["kusurlar"]:
		kusur += float(kus["oran"])
	return maxi(500, yuvarla(float(a["taban"]) * yil_k * km_k * durum_k * (1.0 - kusur), 100))


## Oyuncunun bildiklerine göre değer tahmini (kusurları gördüyse düşülür). Aralık döner.
static func tahmin(a: Dictionary) -> Vector2i:
	var k: Dictionary = katalog_bul(a["ad"])
	var orta: float = (k["yil"][0] + k["yil"][1]) * 0.5
	var yil_k := clampf(1.0 + (a["yil"] - orta) * 0.045, 0.55, 1.4)
	if a["sinif"] == "Klasik":
		yil_k = clampf(1.0 + (orta - a["yil"]) * 0.03, 0.8, 1.5)
	var km_k := clampf(1.18 - float(a["km"]) / 380000.0, 0.62, 1.18)
	var top := 0.0
	var n := 0
	for p in PARCALAR:
		if (a["incelenen"] as Array).has(p):
			top += float(a["durum"][p])
			n += 1
	var bilinmeyen := PARCALAR.size() - n
	var ort := (top + bilinmeyen * 70.0) / PARCALAR.size()
	var durum_k := 0.65 + 0.5 * ort / 100.0
	var kusur := 0.0
	for kus: Dictionary in a["kusurlar"]:
		if (a["bilinen"] as Array).has(kus["ad"]):
			kusur += float(kus["oran"])
	var orta_deger := float(a["taban"]) * yil_k * km_k * durum_k * (1.0 - kusur)
	var pay := 0.06 + 0.05 * bilinmeyen
	return Vector2i(yuvarla(orta_deger * (1.0 - pay), 100), yuvarla(orta_deger * (1.0 + pay * 0.6), 100))


static func durum_sozu(puan: int) -> String:
	if puan >= 86:
		return "Çok iyi"
	if puan >= 70:
		return "İyi"
	if puan >= 55:
		return "Orta"
	return "Kötü"


## Göz kontrolü: bir parçaya bakınca görülenler (metin satırları). Bilinen kusurlara ekler.
static func incele(a: Dictionary, parca: String) -> Array[String]:
	var satirlar: Array[String] = []
	if not (a["incelenen"] as Array).has(parca):
		(a["incelenen"] as Array).append(parca)
	satirlar.append("%s: %s" % [PARCA_ADI[parca], durum_sozu(a["durum"][parca])])
	for kus: Dictionary in a["kusurlar"]:
		if kus["parca"] == parca and kus["gorulur"]:
			satirlar.append("• " + kus["ad"])
			if not (a["bilinen"] as Array).has(kus["ad"]):
				(a["bilinen"] as Array).append(kus["ad"])
	if satirlar.size() == 1:
		satirlar.append("• Gözle görülen bir sorun yok")
	return satirlar


## Oyuncunun bildiği kusurların değere toplam etkisi (alıcıya söylenirse indirim).
static func bilinen_kusur_orani(a: Dictionary) -> float:
	var t := 0.0
	for kus: Dictionary in a["kusurlar"]:
		if (a["bilinen"] as Array).has(kus["ad"]):
			t += float(kus["oran"])
	return t


static func tip_sec(rng: RandomNumberGenerator, liste: Array) -> Dictionary:
	var toplam := 0
	for t: Dictionary in liste:
		toplam += int(t.get("agirlik", 1))
	var r := rng.randi_range(1, toplam)
	for t: Dictionary in liste:
		r -= int(t.get("agirlik", 1))
		if r <= 0:
			return t
	return liste[0]


static func kisa(a: Dictionary) -> String:
	return "%s • %d • %s km" % [a["ad"], a["yil"], Hud.binlik(a["km"])]
