class_name Veri
## Ürünler, fiyatlar (kuruş) ve sabitler.

const URUN := {
	"makarna": {"ad": "Makarna", "alis": 1600, "satis": 2450, "yer": "raf", "b": Vector3(.22, .32, .10), "w": 9},
	"pirinc": {"ad": "Pirinç", "alis": 4300, "satis": 6200, "yer": "raf", "b": Vector3(.23, .31, .12), "w": 5},
	"cay": {"ad": "Çay", "alis": 8500, "satis": 11800, "yer": "raf", "b": Vector3(.18, .27, .10), "w": 6},
	"seker": {"ad": "Küp şeker", "alis": 3200, "satis": 4675, "yer": "raf", "b": Vector3(.24, .18, .13), "w": 6},
	"salca": {"ad": "Salça", "alis": 4000, "satis": 5850, "yer": "raf", "b": Vector3(.17, .21, .17), "w": 6},
	"biskuvi": {"ad": "Bisküvi", "alis": 1100, "satis": 1725, "yer": "raf", "b": Vector3(.27, .15, .08), "w": 9},
	"cips": {"ad": "Cips", "alis": 2900, "satis": 4400, "yer": "raf", "b": Vector3(.25, .33, .13), "w": 10},
	"cikolata": {"ad": "Çikolata", "alis": 1800, "satis": 2850, "yer": "raf", "b": Vector3(.13, .25, .05), "w": 10},
	"cekirdek": {"ad": "Çekirdek", "alis": 2200, "satis": 3500, "yer": "raf", "b": Vector3(.20, .29, .09), "w": 8},
	"gofret": {"ad": "Gofret", "alis": 750, "satis": 1275, "yer": "raf", "b": Vector3(.26, .12, .07), "w": 9},
	"deterjan": {"ad": "Deterjan", "alis": 11500, "satis": 16500, "yer": "raf", "b": Vector3(.25, .36, .15), "w": 3, "agir": true},
	"sabun": {"ad": "Sabun", "alis": 2400, "satis": 3625, "yer": "raf", "b": Vector3(.20, .14, .10), "w": 4},
	"sut": {"ad": "Süt", "alis": 2700, "satis": 3950, "yer": "dolap", "b": Vector3(.15, .30, .15), "w": 12},
	"ayran": {"ad": "Ayran", "alis": 800, "satis": 1400, "yer": "dolap", "b": Vector3(.135, .18, .135), "w": 11},
	"gazoz": {"ad": "Gazoz", "alis": 1300, "satis": 2200, "yer": "dolap", "b": Vector3(.11, .31, .11), "w": 11},
	"su": {"ad": "Su (5 L)", "alis": 1900, "satis": 3250, "yer": "dolap", "b": Vector3(.23, .38, .23), "w": 6, "agir": true},
	"yogurt": {"ad": "Yoğurt", "alis": 4700, "satis": 6800, "yer": "dolap", "b": Vector3(.25, .17, .25), "w": 8},
	"yumurta": {"ad": "Yumurta", "alis": 5200, "satis": 7425, "yer": "dolap", "b": Vector3(.34, .14, .17), "w": 8},
	"ekmek": {"ad": "Ekmek", "alis": 1000, "satis": 1500, "yer": "ekmek", "b": Vector3(.37, .13, .16), "w": 26},
	"simit": {"ad": "Simit", "alis": 1000, "satis": 1750, "yer": "ekmek", "b": Vector3(.23, .055, .23), "w": 14},
}
const DUZEN := ["makarna", "pirinc", "cay", "biskuvi", "salca", "seker", "deterjan", "sabun", "cikolata", "cips", "gofret", "cekirdek",
	"su", "yumurta", "sut", "yogurt", "ayran", "gazoz", "ekmek", "simit"]
const POSET_UCRETI := 25
const PARALAR := [20000, 10000, 5000, 2000, 1000, 500, 100, 50, 25]
const GUN_SURE := 210.0
const SAAT_AC := 8.0
const SAAT_KAPA := 21.0
const TEZGAH_Y := 0.955

const TIPLER := [
	{"model": "fatma", "ad": "Fatma Teyze", "sabir": 1.25, "hiz": .85, "olcek": .98, "soz": ["Kolay gelsin evladım.", "Hayırlı işler yavrum."], "kart": .1, "poset": .75},
	{"model": "riza", "ad": "Muhtar Rıza Bey", "sabir": 1.3, "hiz": .8, "olcek": 1.02, "soz": ["Selamünaleyküm, nasıl işler?", "Baban da böyle çalışkandı."], "kart": .2, "poset": .5},
	{"model": "mert", "ad": "Mert", "sabir": .85, "hiz": 1.15, "olcek": 1.03, "soz": ["Abi acelem var, ders başlıyor.", "Selam abi, kolay gelsin."], "kart": .7, "poset": .3},
	{"model": "ayse", "ad": "Ayşe", "sabir": 1.0, "hiz": 1.05, "olcek": 1.0, "soz": ["Merhaba, kolay gelsin.", "Hayırlı işler!"], "kart": .6, "poset": .5},
	{"model": "hasan", "ad": "Hasan Usta", "sabir": 1.1, "hiz": .95, "olcek": 1.04, "soz": ["Hayırlı işler komşu.", "Evden liste verdiler gene."], "kart": .3, "poset": .6},
	{"model": "zeynep", "ad": "Zeynep Hanım", "sabir": .95, "hiz": 1.05, "olcek": 1.0, "soz": ["İyi günler.", "Merhaba, bunları alacağım."], "kart": .75, "poset": .45},
	{"model": "can", "ad": "Can", "sabir": 1.0, "hiz": 1.2, "olcek": .78, "soz": ["Amca bunlar kaç lira?", "Annem gönderdi."], "kart": 0.0, "poset": .25, "cocuk": true},
	{"model": "kemal", "ad": "Kemal", "sabir": 1.0, "hiz": 1.0, "olcek": 1.06, "soz": ["Selam, kolay gelsin.", "Eyvallah usta."], "kart": .55, "poset": .4},
]
const MUTLU := ["Teşekkürler, hayırlı işler!", "Sağ ol, bereketli olsun.", "Eline sağlık!", "Yine gelirim."]
const KIZGIN := ["Çok bekledim, gidiyorum!", "Bu kuyruk bitmez…", "Olmaz böyle, kalsın!"]


static func tl(k: int) -> String:
	var eksi := k < 0
	k = absi(k)
	var tam := str(k / 100)
	var s := ""
	while tam.length() > 3:
		s = "." + tam.right(3) + s
		tam = tam.left(tam.length() - 3)
	s = tam + s
	if k % 100 != 0:
		s += ",%02d" % (k % 100)
	return ("-" if eksi else "") + s + " TL"


## Bir raf gözüne sığan düzen: x=yan yana, y=üst üste, z=arka arkaya
static func dizilim(u: String) -> Vector3i:
	var b: Vector3 = URUN[u]["b"]
	var yer: String = URUN[u]["yer"]
	var en: float = {"raf": .72, "dolap": .98, "ekmek": 1.18}[yer]
	var der: float = {"raf": .43, "dolap": .52, "ekmek": .50}[yer]
	var yuk: float = {"raf": .42, "dolap": .40, "ekmek": .40}[yer]
	return Vector3i(clampi(int(en / (b.x + .008)), 1, 6), clampi(int(yuk / b.y), 1, 2 if yer != "ekmek" else 3), clampi(int(der / (b.z + .008)), 1, 2))


static func kapasite(u: String) -> int:
	var d := dizilim(u)
	return mini(d.x * d.y * d.z, 12)


## Müşterinin vereceği para (gerçekçi yuvarlama)
static func verilecek(toplam: int, r: float) -> int:
	var secenek: Array[int] = []
	for m: int in [500, 1000, 2000, 5000, 10000, 20000]:
		var v := int(ceil(float(toplam) / m)) * m
		if not secenek.has(v):
			secenek.append(v)
	return secenek[clampi(int(r * secenek.size()), 0, secenek.size() - 1)]


static func bozdur(tutar: int, en_buyuk: int = 20000) -> Array[int]:
	var l: Array[int] = []
	for p: int in PARALAR:
		if p > en_buyuk:
			continue
		while tutar >= p:
			l.append(p)
			tutar -= p
	return l
