class_name Veri
## Ürünler, fiyatlar (kuruş) ve sabitler.

static var URUN := {
	"makarna": {"ad": "Makarna", "alis": 1300, "satis": 2450, "yer": "raf", "b": Vector3(0.22, 0.32, 0.1), "w": 9, "lisans": 0},
	"cay": {"ad": "Çay", "alis": 6250, "satis": 11800, "yer": "raf", "b": Vector3(0.18, 0.27, 0.1), "w": 5, "lisans": 0},
	"seker": {"ad": "Küp şeker", "alis": 2500, "satis": 4675, "yer": "raf", "b": Vector3(0.24, 0.18, 0.13), "w": 6, "lisans": 0},
	"biskuvi": {"ad": "Bisküvi", "alis": 900, "satis": 1725, "yer": "raf", "b": Vector3(0.27, 0.15, 0.08), "w": 9, "lisans": 0},
	"ekmek": {"ad": "Ekmek", "alis": 800, "satis": 1500, "yer": "ekmek", "b": Vector3(0.37, 0.13, 0.16), "w": 18, "lisans": 0},
	"simit": {"ad": "Simit", "alis": 950, "satis": 1750, "yer": "ekmek", "b": Vector3(0.23, 0.055, 0.23), "w": 11, "lisans": 5000},
	"cikolata": {"ad": "Çikolata", "alis": 1500, "satis": 2850, "yer": "raf", "b": Vector3(0.13, 0.25, 0.05), "w": 10, "lisans": 5000},
	"cips": {"ad": "Cips", "alis": 2350, "satis": 4400, "yer": "raf", "b": Vector3(0.25, 0.33, 0.13), "w": 10, "lisans": 10000},
	"gazoz": {"ad": "Gazoz", "alis": 1150, "satis": 2200, "yer": "dolap", "b": Vector3(0.11, 0.31, 0.11), "w": 11, "lisans": 5000},
	"sut": {"ad": "Süt", "alis": 2100, "satis": 3950, "yer": "dolap", "b": Vector3(0.15, 0.3, 0.15), "w": 12, "lisans": 5000},
	"ayran": {"ad": "Ayran", "alis": 750, "satis": 1400, "yer": "dolap", "b": Vector3(0.135, 0.18, 0.135), "w": 11, "lisans": 5000},
	"yumurta": {"ad": "Yumurta", "alis": 3950, "satis": 7425, "yer": "dolap", "b": Vector3(0.34, 0.14, 0.17), "w": 9, "lisans": 10000},
	"su": {"ad": "Su (5 L)", "alis": 1700, "satis": 3250, "yer": "dolap", "b": Vector3(0.23, 0.38, 0.23), "w": 6, "lisans": 10000, "agir": true},
	"yogurt": {"ad": "Yoğurt", "alis": 3600, "satis": 6800, "yer": "dolap", "b": Vector3(0.25, 0.17, 0.25), "w": 8, "lisans": 15000},
	"pirinc": {"ad": "Pirinç", "alis": 3300, "satis": 6200, "yer": "raf", "b": Vector3(0.23, 0.31, 0.12), "w": 6, "lisans": 10000},
	"salca": {"ad": "Salça", "alis": 3100, "satis": 5850, "yer": "raf", "b": Vector3(0.17, 0.21, 0.17), "w": 6, "lisans": 10000},
	"cekirdek": {"ad": "Çekirdek", "alis": 1850, "satis": 3500, "yer": "raf", "b": Vector3(0.2, 0.29, 0.09), "w": 8, "lisans": 10000},
	"gofret": {"ad": "Gofret", "alis": 700, "satis": 1275, "yer": "raf", "b": Vector3(0.26, 0.12, 0.07), "w": 9, "lisans": 5000},
	"deterjan": {"ad": "Deterjan", "alis": 8750, "satis": 16500, "yer": "raf", "b": Vector3(0.25, 0.36, 0.15), "w": 4, "lisans": 20000, "agir": true},
	"sabun": {"ad": "Sabun", "alis": 1900, "satis": 3625, "yer": "raf", "b": Vector3(0.2, 0.14, 0.1), "w": 4, "lisans": 10000},
	"mercimek": {"ad": "Mercimek", "alis": 2800, "satis": 5300, "yer": "raf", "b": Vector3(0.21, 0.29, 0.11), "w": 6, "lisans": 20000},
	"un": {"ad": "Un", "alis": 3250, "satis": 6100, "yer": "raf", "b": Vector3(0.22, 0.31, 0.13), "w": 5, "lisans": 20000},
	"yag": {"ad": "Ayçiçek yağı", "alis": 8950, "satis": 16900, "yer": "raf", "b": Vector3(0.14, 0.36, 0.12), "w": 6, "lisans": 35000},
	"bal": {"ad": "Bal", "alis": 10500, "satis": 19800, "yer": "raf", "b": Vector3(0.14, 0.18, 0.14), "w": 4, "lisans": 40000},
	"recel": {"ad": "Reçel", "alis": 4800, "satis": 9100, "yer": "raf", "b": Vector3(0.14, 0.18, 0.14), "w": 5, "lisans": 25000},
	"zeytin": {"ad": "Zeytin", "alis": 6850, "satis": 12900, "yer": "raf", "b": Vector3(0.17, 0.2, 0.17), "w": 6, "lisans": 35000},
	"sampuan": {"ad": "Şampuan", "alis": 5800, "satis": 10900, "yer": "raf", "b": Vector3(0.13, 0.3, 0.09), "w": 5, "lisans": 30000},
	"bulasik": {"ad": "Bulaşık sıvısı", "alis": 4100, "satis": 7700, "yer": "raf", "b": Vector3(0.14, 0.31, 0.1), "w": 6, "lisans": 25000},
	"kolonya": {"ad": "Kolonya", "alis": 5200, "satis": 9800, "yer": "raf", "b": Vector3(0.11, 0.29, 0.11), "w": 5, "lisans": 30000},
	"dismacunu": {"ad": "Diş macunu", "alis": 3500, "satis": 6600, "yer": "raf", "b": Vector3(0.25, 0.08, 0.07), "w": 5, "lisans": 20000},
	"pecete": {"ad": "Peçete", "alis": 2150, "satis": 4100, "yer": "raf", "b": Vector3(0.23, 0.12, 0.14), "w": 6, "lisans": 15000},
	"tuvalet": {"ad": "Tuvalet kâğıdı", "alis": 7350, "satis": 13900, "yer": "raf", "b": Vector3(0.27, 0.3, 0.16), "w": 6, "lisans": 35000},
	"peynir": {"ad": "Peynir", "alis": 6850, "satis": 12900, "yer": "dolap", "b": Vector3(0.2, 0.14, 0.2), "w": 9, "lisans": 35000},
	"tereyagi": {"ad": "Tereyağı", "alis": 7550, "satis": 14200, "yer": "dolap", "b": Vector3(0.2, 0.09, 0.11), "w": 6, "lisans": 40000},
	"meyvesuyu": {"ad": "Meyve suyu", "alis": 2750, "satis": 5200, "yer": "dolap", "b": Vector3(0.14, 0.29, 0.14), "w": 8, "lisans": 25000},
	"kola": {"ad": "Kola", "alis": 2450, "satis": 4600, "yer": "dolap", "b": Vector3(0.13, 0.36, 0.13), "w": 11, "lisans": 25000},
	"sucuk": {"ad": "Sucuk", "alis": 12650, "satis": 23900, "yer": "dolap", "b": Vector3(0.24, 0.22, 0.08), "w": 6, "lisans": 55000},
	"dondurma": {"ad": "Dondurma", "alis": 6300, "satis": 11900, "yer": "dolap", "b": Vector3(0.18, 0.16, 0.18), "w": 8, "lisans": 40000},
	"kiyma": {"ad": "Kıyma", "alis": 13250, "satis": 25000, "yer": "dondurucu", "b": Vector3(.20, .05, .14), "w": 7, "lisans": 55000},
	"tavuk": {"ad": "Tavuk but", "alis": 9800, "satis": 18500, "yer": "dondurucu", "b": Vector3(.24, .18, .08), "w": 8, "lisans": 50000},
	"kofte": {"ad": "Köfte", "alis": 11150, "satis": 21000, "yer": "dondurucu", "b": Vector3(.22, .06, .15), "w": 6, "lisans": 50000},
	"balik": {"ad": "Balık fileto", "alis": 11650, "satis": 22000, "yer": "dondurucu", "b": Vector3(.24, .05, .15), "w": 5, "lisans": 55000},
	"domates": {"ad": "Domates", "alis": 1600, "satis": 3000, "yer": "manav", "b": Vector3(.085, .075, .085), "w": 10, "lisans": 5000, "kg": true},
	"patates": {"ad": "Patates", "alis": 1100, "satis": 2100, "yer": "manav", "b": Vector3(.10, .07, .08), "w": 9, "lisans": 5000, "kg": true},
	"sogan": {"ad": "Soğan", "alis": 900, "satis": 1750, "yer": "manav", "b": Vector3(.08, .08, .08), "w": 8, "lisans": 5000, "kg": true},
	"kahve": {"ad": "Türk kahvesi", "alis": 5200, "satis": 9800, "yer": "raf", "b": Vector3(0.14, 0.2, 0.08), "w": 6, "lisans": 30000, "mekan": "market"},
	"hazirkahve": {"ad": "Hazır kahve", "alis": 7800, "satis": 14700, "yer": "raf", "b": Vector3(0.11, 0.16, 0.11), "w": 5, "lisans": 36000, "mekan": "market"},
	"ton": {"ad": "Ton balığı", "alis": 4200, "satis": 7900, "yer": "raf", "b": Vector3(0.1, 0.05, 0.1), "w": 6, "lisans": 30000, "mekan": "market"},
	"misir": {"ad": "Mısır konservesi", "alis": 2100, "satis": 3950, "yer": "raf", "b": Vector3(0.09, 0.12, 0.09), "w": 6, "lisans": 24000, "mekan": "market"},
	"ketcap": {"ad": "Ketçap", "alis": 3400, "satis": 6400, "yer": "raf", "b": Vector3(0.08, 0.22, 0.06), "w": 6, "lisans": 26000, "mekan": "market"},
	"sakiz": {"ad": "Sakız", "alis": 600, "satis": 1150, "yer": "raf", "b": Vector3(0.1, 0.06, 0.03), "w": 9, "lisans": 12000, "mekan": "market"},
	"pil": {"ad": "Pil", "alis": 3800, "satis": 7200, "yer": "raf", "b": Vector3(0.11, 0.16, 0.03), "w": 4, "lisans": 28000, "mekan": "market"},
	"defter": {"ad": "Defter", "alis": 1900, "satis": 3600, "yer": "raf", "b": Vector3(0.18, 0.25, 0.02), "w": 4, "lisans": 20000, "mekan": "market"},
	"mendil": {"ad": "Islak mendil", "alis": 2400, "satis": 4500, "yer": "raf", "b": Vector3(0.2, 0.11, 0.09), "w": 5, "lisans": 22000, "mekan": "market"},
	"bebekbezi": {"ad": "Bebek bezi", "alis": 18500, "satis": 34900, "yer": "raf", "b": Vector3(0.3, 0.32, 0.15), "w": 3, "lisans": 60000, "agir": true, "mekan": "market"},
	"yumusatici": {"ad": "Yumuşatıcı", "alis": 6500, "satis": 12200, "yer": "raf", "b": Vector3(0.17, 0.32, 0.11), "w": 4, "lisans": 34000, "agir": true, "mekan": "market"},
	"kasar": {"ad": "Kaşar", "alis": 9800, "satis": 18500, "yer": "dolap", "b": Vector3(0.18, 0.07, 0.12), "w": 7, "lisans": 40000, "mekan": "market"},
	"salam": {"ad": "Salam", "alis": 4600, "satis": 8700, "yer": "dolap", "b": Vector3(0.2, 0.05, 0.13), "w": 6, "lisans": 32000, "mekan": "market"},
	"sosis": {"ad": "Sosis", "alis": 5200, "satis": 9800, "yer": "dolap", "b": Vector3(0.22, 0.06, 0.1), "w": 6, "lisans": 32000, "mekan": "market"},
	"gazete": {"ad": "Gazete", "alis": 1000, "satis": 1500, "yer": "gazete", "b": Vector3(.30, .38, .02), "w": 0, "lisans": 0, "ozel": true},
	"meyveyogurt": {"ad": "Meyveli yoğurt", "alis": 3000, "satis": 5650, "yer": "dolap", "b": Vector3(0.09, 0.09, 0.09), "w": 7, "lisans": 26000, "mekan": "market"},
	"bulgur": {"ad": "Bulgur", "alis": 3800, "satis": 6200, "yer": "raf", "b": Vector3(0.21, 0.29, 0.1), "w": 6, "lisans": 25000, "mekan": "market"},
	"nohut": {"ad": "Nohut", "alis": 5200, "satis": 8500, "yer": "raf", "b": Vector3(0.21, 0.29, 0.1), "w": 5, "lisans": 25000, "mekan": "market"},
	"fasulye": {"ad": "Kuru fasulye", "alis": 6000, "satis": 9800, "yer": "raf", "b": Vector3(0.21, 0.29, 0.1), "w": 5, "lisans": 25000, "mekan": "market"},
	"tuz": {"ad": "Sofra tuzu", "alis": 1400, "satis": 2500, "yer": "raf", "b": Vector3(0.12, 0.2, 0.07), "w": 4, "lisans": 20000, "mekan": "market"},
	"pulbiber": {"ad": "Pul biber", "alis": 4000, "satis": 7000, "yer": "raf", "b": Vector3(0.08, 0.14, 0.08), "w": 4, "lisans": 25000, "mekan": "market"},
	"sirke": {"ad": "Sirke", "alis": 2800, "satis": 4800, "yer": "raf", "b": Vector3(0.09, 0.28, 0.09), "w": 3, "lisans": 25000, "mekan": "market"},
	"zeytinyagi": {"ad": "Zeytinyağı", "alis": 24000, "satis": 36000, "yer": "raf", "b": Vector3(0.1, 0.32, 0.1), "w": 5, "lisans": 50000, "mekan": "market"},
	"kraker": {"ad": "Kraker", "alis": 1400, "satis": 2500, "yer": "raf", "b": Vector3(0.22, 0.14, 0.06), "w": 6, "lisans": 20000, "mekan": "market"},
	"kek": {"ad": "Kek", "alis": 2400, "satis": 4000, "yer": "raf", "b": Vector3(0.2, 0.1, 0.08), "w": 7, "lisans": 25000, "mekan": "market"},
	"lokum": {"ad": "Lokum", "alis": 5500, "satis": 9000, "yer": "raf", "b": Vector3(0.2, 0.08, 0.14), "w": 3, "lisans": 30000, "mekan": "market"},
	"helva": {"ad": "Tahin helva", "alis": 7000, "satis": 11500, "yer": "raf", "b": Vector3(0.15, 0.1, 0.15), "w": 3, "lisans": 30000, "mekan": "market"},
	"findik": {"ad": "Fındık", "alis": 6500, "satis": 11000, "yer": "raf", "b": Vector3(0.17, 0.24, 0.07), "w": 5, "lisans": 30000, "mekan": "market"},
	"kakao": {"ad": "Kakao", "alis": 4500, "satis": 7500, "yer": "raf", "b": Vector3(0.13, 0.18, 0.09), "w": 3, "lisans": 25000, "mekan": "market"},
	"corba": {"ad": "Hazır çorba", "alis": 1200, "satis": 2200, "yer": "raf", "b": Vector3(0.15, 0.2, 0.03), "w": 6, "lisans": 20000, "mekan": "market"},
	"noodle": {"ad": "Noodle", "alis": 1100, "satis": 2000, "yer": "raf", "b": Vector3(0.17, 0.2, 0.06), "w": 7, "lisans": 20000, "mekan": "market"},
	"camasirsuyu": {"ad": "Çamaşır suyu", "alis": 3800, "satis": 6200, "yer": "raf", "b": Vector3(0.14, 0.3, 0.11), "w": 4, "lisans": 30000, "mekan": "market"},
	"temizleyici": {"ad": "Yüzey temizleyici", "alis": 4500, "satis": 7500, "yer": "raf", "b": Vector3(0.12, 0.3, 0.08), "w": 4, "lisans": 30000, "mekan": "market"},
	"disfircasi": {"ad": "Diş fırçası", "alis": 3000, "satis": 5500, "yer": "raf", "b": Vector3(0.07, 0.22, 0.03), "w": 3, "lisans": 25000, "mekan": "market"},
	"trasbicagi": {"ad": "Tıraş bıçağı", "alis": 8000, "satis": 13500, "yer": "raf", "b": Vector3(0.12, 0.18, 0.04), "w": 2, "lisans": 40000, "mekan": "market"},
	"deodorant": {"ad": "Deodorant", "alis": 7000, "satis": 11500, "yer": "raf", "b": Vector3(0.06, 0.18, 0.06), "w": 3, "lisans": 35000, "mekan": "market"},
	"coptorbasi": {"ad": "Çöp torbası", "alis": 3200, "satis": 5500, "yer": "raf", "b": Vector3(0.18, 0.12, 0.09), "w": 5, "lisans": 25000, "mekan": "market"},
	"ampul": {"ad": "LED ampul", "alis": 4500, "satis": 8000, "yer": "raf", "b": Vector3(0.08, 0.14, 0.08), "w": 2, "lisans": 35000, "mekan": "market"},
	"kalem": {"ad": "Kurşun kalem", "alis": 2500, "satis": 4500, "yer": "raf", "b": Vector3(0.1, 0.18, 0.02), "w": 2, "lisans": 25000, "mekan": "market"},
	"mama": {"ad": "Kedi maması", "alis": 9000, "satis": 14500, "yer": "raf", "b": Vector3(0.2, 0.27, 0.08), "w": 3, "lisans": 40000, "mekan": "market"},
	"kefir": {"ad": "Kefir", "alis": 4500, "satis": 7200, "yer": "dolap", "b": Vector3(0.1, 0.24, 0.1), "w": 4, "lisans": 35000, "mekan": "market"},
	"puding": {"ad": "Puding", "alis": 3000, "satis": 5000, "yer": "dolap", "b": Vector3(0.09, 0.08, 0.09), "w": 5, "lisans": 30000, "mekan": "market"},
	"limonata": {"ad": "Limonata", "alis": 2800, "satis": 4800, "yer": "dolap", "b": Vector3(0.1, 0.3, 0.1), "w": 5, "lisans": 30000, "mekan": "market"},
	"soda": {"ad": "Maden suyu", "alis": 600, "satis": 1200, "yer": "dolap", "b": Vector3(0.07, 0.18, 0.07), "w": 8, "lisans": 25000, "mekan": "market"},
	"labne": {"ad": "Labne", "alis": 5500, "satis": 8800, "yer": "dolap", "b": Vector3(0.14, 0.09, 0.14), "w": 4, "lisans": 35000, "mekan": "market"},
	"kakaolusut": {"ad": "Kakaolu süt", "alis": 1000, "satis": 1800, "yer": "dolap", "b": Vector3(0.08, 0.16, 0.05), "w": 7, "lisans": 25000, "mekan": "market"},
	"salatalik": {"ad": "Salatalık", "alis": 1400, "satis": 2650, "yer": "manav", "b": Vector3(.05, .19, .05), "w": 7, "lisans": 5000, "kg": true},
	"biber": {"ad": "Sivri biber", "alis": 2200, "satis": 4150, "yer": "manav", "b": Vector3(.045, .13, .045), "w": 7, "lisans": 5000, "kg": true},
	"limon": {"ad": "Limon", "alis": 2600, "satis": 4900, "yer": "manav", "b": Vector3(.065, .075, .065), "w": 6, "lisans": 5000, "kg": true},
}
const BASLANGIC := ["makarna", "cay", "seker", "biskuvi", "ekmek"]
## Dükkândaki raf birimleri; gözler bu sırayla numaralanır
static var BIRIM := [
	{"ad": "raf1", "yer": "raf", "n": 6, "zc": -2.2, "gor": "raf", "tabela": "GIDA"},
	{"ad": "raf2", "yer": "raf", "n": 6, "zc": -3.8, "gor": "raf", "tabela": "ATIŞTIRMALIK"},
	{"ad": "raf3", "yer": "raf", "n": 6, "zc": -5.4, "gor": "raf2", "tabela": "KAHVALTILIK"},
	{"ad": "raf4", "yer": "raf", "n": 6, "zc": -7.0, "gor": "raf2", "tabela": "TEMİZLİK"},
	{"ad": "dolap1", "yer": "dolap", "n": 6, "zc": -2.25, "gor": "dolap", "tabela": "SÜT · İÇECEK"},
	{"ad": "ekmek", "yer": "ekmek", "n": 2, "zc": -4.1, "gor": "dolap", "tabela": "TAZE EKMEK"},
	{"ad": "dolap2", "yer": "dolap", "n": 6, "zc": -6.0, "gor": "dolap2", "tabela": "SOĞUK REYON"},
	{"ad": "manav", "yer": "manav", "n": 3, "zc": 0.0, "gor": "manav", "tabela": "MANAV"},
	{"ad": "dondurucu", "yer": "dondurucu", "n": 4, "zc": -3.6, "gor": "dondurucu", "tabela": "DONDURUCU"},
	{"ad": "manav2", "yer": "manav", "n": 3, "zc": 0.0, "gor": "manav", "tabela": "MANAV"},
]
const GOZ := 48
## Halil Market (hikâye sonrası): birimler bakkaldaki modellerin taşınmış hâli.
## x: rafın yüz düzlemi, zc: ortası, yon: yüzün baktığı yön (+1 sağa, -1 sola), model: kullanılan bakkal modeli
static var BIRIM_M := [
	{"ad": "m_raf1", "yer": "raf", "n": 6, "x": -9.35, "zc": -3.7, "yon": 1, "model": "raf1", "gor": "sol1", "tabela": "GIDA", "acik": true},
	{"ad": "m_raf2", "yer": "raf", "n": 6, "x": -9.35, "zc": -5.3, "yon": 1, "model": "raf1", "gor": "sol1", "tabela": "BAKLİYAT", "acik": true},
	{"ad": "m_raf3", "yer": "raf", "n": 6, "x": -9.35, "zc": -7.5, "yon": 1, "model": "raf1", "gor": "sol2", "tabela": "KAHVALTILIK", "acik": true},
	{"ad": "m_raf4", "yer": "raf", "n": 6, "x": -9.35, "zc": -9.1, "yon": 1, "model": "raf1", "gor": "sol2", "tabela": "TEMİZLİK", "acik": true},
	{"ad": "m_raf13", "yer": "raf", "n": 6, "x": -9.35, "zc": -11.3, "yon": 1, "model": "raf1", "gor": "sol3", "tabela": "KİŞİSEL BAKIM", "gel": "sol3"},
	{"ad": "m_raf14", "yer": "raf", "n": 6, "x": -9.35, "zc": -12.9, "yon": 1, "model": "raf1", "gor": "sol3", "tabela": "BEBEK", "gel": "sol3"},
	{"ad": "m_raf5", "yer": "raf", "n": 6, "x": -4.75, "zc": -6.4, "yon": -1, "model": "raf1", "gor": "a1", "tabela": "ATIŞTIRMALIK", "acik": true},
	{"ad": "m_raf6", "yer": "raf", "n": 6, "x": -4.75, "zc": -8.0, "yon": -1, "model": "raf1", "gor": "a1", "tabela": "ŞEKERLEME", "acik": true},
	{"ad": "m_raf7", "yer": "raf", "n": 6, "x": -3.92, "zc": -6.4, "yon": 1, "model": "raf1", "gor": "a2", "tabela": "KAHVE · ÇAY", "gel": "koridor_a2"},
	{"ad": "m_raf8", "yer": "raf", "n": 6, "x": -3.92, "zc": -8.0, "yon": 1, "model": "raf1", "gor": "a2", "tabela": "KONSERVE", "gel": "koridor_a2"},
	{"ad": "m_raf9", "yer": "raf", "n": 6, "x": .55, "zc": -6.4, "yon": -1, "model": "raf1", "gor": "b1", "tabela": "SOSLAR · YAĞ", "gel": "koridor_b"},
	{"ad": "m_raf10", "yer": "raf", "n": 6, "x": .55, "zc": -8.0, "yon": -1, "model": "raf1", "gor": "b1", "tabela": "KAĞIT", "gel": "koridor_b"},
	{"ad": "m_raf11", "yer": "raf", "n": 6, "x": 1.38, "zc": -6.4, "yon": 1, "model": "raf1", "gor": "b2", "tabela": "KIRTASİYE", "gel": "koridor_b"},
	{"ad": "m_raf12", "yer": "raf", "n": 6, "x": 1.38, "zc": -8.0, "yon": 1, "model": "raf1", "gor": "b2", "tabela": "PİL · AMPUL", "gel": "koridor_b"},
	{"ad": "m_dolap1", "yer": "dolap", "n": 6, "x": -6.3, "zc": -14.36, "yz": 1, "model": "dolap1", "gor": "soguk1", "tabela": "SÜT · KAHVALTILIK", "acik": true},
	{"ad": "m_dolap2", "yer": "dolap", "n": 6, "x": -4.0, "zc": -14.36, "yz": 1, "model": "dolap1", "gor": "soguk1", "tabela": "SOĞUK İÇECEK", "acik": true},
	{"ad": "m_dolap3", "yer": "dolap", "n": 6, "x": -1.5, "zc": -14.36, "yz": 1, "model": "dolap1", "gor": "soguk2", "tabela": "ŞARKÜTERİ", "gel": "soguk2"},
	{"ad": "m_dolap4", "yer": "dolap", "n": 6, "x": .8, "zc": -14.36, "yz": 1, "model": "dolap1", "gor": "soguk2", "tabela": "PEYNİR · TATLI", "gel": "soguk2"},
	{"ad": "m_ekmek", "yer": "ekmek", "n": 2, "x": -7.95, "zc": -14.43, "yz": 1, "model": "ekmek", "gor": "firin", "tabela": "TAZE EKMEK", "acik": true},
	{"ad": "m_raf15", "yer": "raf", "n": 6, "x": 9.35, "zc": -4.2, "yon": -1, "model": "raf1", "gor": "sag1", "tabela": "TIRAŞ · BAKIM", "gel": "sag_duvar"},
	{"ad": "m_raf16", "yer": "raf", "n": 6, "x": 9.35, "zc": -10.3, "yon": -1, "model": "raf1", "gor": "sag2", "tabela": "EVCİL HAYVAN", "gel": "sag_duvar"},
	{"ad": "dondurucu", "yer": "dondurucu", "n": 4, "x": 9.3, "zc": -12.6, "yon": -1, "gor": "dondurucu", "tabela": "DONDURUCU"},
	{"ad": "manav", "yer": "manav", "n": 3, "x": 8.55, "zc": -7.4, "yon": -1, "gor": "manav", "tabela": "MANAV"},
	{"ad": "manav2", "yer": "manav", "n": 3, "x": 8.55, "zc": -7.4, "yon": -1, "gor": "manav", "tabela": "MANAV"},
]
## Markette her ürünün tabelasına uyan rafı: önce oraya, doluysa aynı türden başka rafa
const RAF_TERCIH := {
	"m_raf1": ["makarna", "un", "noodle", "corba", "salca"],
	"m_raf2": ["pirinc", "mercimek", "bulgur", "nohut", "fasulye"],
	"m_raf3": ["bal", "recel", "zeytin", "helva"],
	"m_raf4": ["deterjan", "bulasik", "camasirsuyu", "temizleyici", "yumusatici", "coptorbasi"],
	"m_raf13": ["sampuan", "sabun", "dismacunu", "disfircasi"],
	"m_raf14": ["bebekbezi", "mendil"],
	"m_raf5": ["cips", "cekirdek", "findik", "kraker", "kek"],
	"m_raf6": ["cikolata", "gofret", "biskuvi", "sakiz", "lokum"],
	"m_raf7": ["cay", "kahve", "hazirkahve", "kakao", "seker"],
	"m_raf8": ["ton", "misir"],
	"m_raf9": ["ketcap", "sirke", "yag", "zeytinyagi", "pulbiber", "tuz"],
	"m_raf10": ["pecete", "tuvalet"],
	"m_raf11": ["defter", "kalem"],
	"m_raf12": ["pil", "ampul"],
	"m_raf15": ["trasbicagi", "deodorant", "kolonya"],
	"m_raf16": ["mama"],
	"m_dolap1": ["sut", "yogurt", "ayran", "yumurta", "tereyagi", "kefir"],
	"m_dolap2": ["gazoz", "kola", "su", "meyvesuyu", "limonata", "soda"],
	"m_dolap3": ["sucuk", "salam", "sosis", "kasar"],
	"m_dolap4": ["peynir", "labne", "meyveyogurt", "puding", "dondurma", "kakaolusut"],
}
static var _tercih := {}


static func tercih(u: String) -> String:
	if _tercih.is_empty():
		for b: String in RAF_TERCIH:
			for x: String in RAF_TERCIH[b]:
				_tercih[x] = b
	return str(_tercih.get(u, ""))


## Bakkal mı market mi: birim listesi ve göz sayısı buna göre
static func birimler() -> Array:
	return BIRIM_M if Durum.mekan == "market" else BIRIM


# göz -> birim tablosu önbelleği (her karede yüzlerce kez soruluyor)
static var _bc_mekan := "-"
static var _bc: Array = []


static func _bc_yap() -> void:
	if _bc_mekan == Durum.mekan:
		return
	_bc_mekan = Durum.mekan
	_bc = []
	for b: Dictionary in birimler():
		for k in int(b["n"]):
			_bc.append(b)


static func goz() -> int:
	_bc_yap()
	return _bc.size()
## Tabletten alınan geliştirmeler (fiyat kuruş)
static var GELISTIRME := {
	"ustu": {"ad": "Para üstü göstergesi", "acik": "Kasa, vereceğin para üstünü ekranda yazar.", "fiyat": 20000, "ik": "para", "gun": 4},
	"dolap1": {"ad": "Buzdolabı", "acik": "6 gözlü soğuk dolap. Süt, gazoz, ayran satabilirsin.", "fiyat": 20000, "ik": "dolap"},
	"cicek": {"ad": "Çiçek ve afişler", "acik": "Dükkân şenlenir, biraz daha müşteri gelir.", "fiyat": 10000, "ik": "yukselt"},
	"boya": {"ad": "Duvarları boyat", "acik": "Dökülen sıvalar gider, müşteri artar.", "fiyat": 20000, "ik": "yukselt"},
	"pos": {"ad": "POS cihazı", "acik": "Kartlı müşteriler de gelmeye başlar.", "fiyat": 50000, "ik": "kasa", "gun": 5},
	"raf2": {"ad": "İkinci raf", "acik": "6 yeni göz, 6 yeni ürün çeşidi için yer.", "fiyat": 40000, "ik": "raf"},
	"isik": {"ad": "Yeni lambalar", "acik": "Loş dükkân aydınlanır, müşteri artar.", "fiyat": 25000, "ik": "yukselt"},
	"zemin": {"ad": "Karo zemin", "acik": "Çatlak beton yerine kareli karo.", "fiyat": 35000, "ik": "yukselt"},
	"temassiz": {"ad": "Temassız ödeme", "acik": "Kartı yaklaştırman yeter, telefonla da ödenir.", "fiyat": 50000, "ik": "kasa", "sart": "pos"},
	"barkod": {"ad": "Barkod okuyucu", "acik": "Ürünü kırmızı ışıktan geçirince fiyat kendiliğinden okunur; elle yazmaktan kurtulursun.", "fiyat": 50000, "ik": "kasa", "gun": 3},
	"okuyucu": {"ad": "Kayan bant", "acik": "Tezgâha motorlu bant: ürünler okuyucuya kendisi yaklaşır, sen parmağınla kaydırıp okutursun. Elektrik kesilince bant durur.", "fiyat": 90000, "ik": "kasa", "gun": 9, "sart": "barkod"},
	"eltipi": {"ad": "El tipi okuyucu", "acik": "Paketli ürüne bir kez dokunman yeter: okuyucu barkodu kendisi okur, ürün poşete gider. Elektrik kesilince çalışmaz.", "fiyat": 60000, "ik": "kasa", "sart": "okuyucu", "gun": 9},
	"ototarti": {"ad": "Otomatik tartı", "acik": "Banttaki sebze meyveyi kendisi tartıya alır, tartar ve okutur; sen paketli ürünlere bakarsın.", "fiyat": 70000, "ik": "kasa", "sart": "eltipi", "gun": 10},
	"otookuyucu": {"ad": "Otomatik etiket okuyucu", "acik": "Banttaki paketli ürünleri sen dokunmadan sırayla okutur. Otomatik tartıyla birlikte kasadaki her şey kendiliğinden okunur; sen poşet ve paraya bakarsın.", "fiyat": 120000, "ik": "kasa", "sart": "ototarti", "gun": 12},
	"depo1": {"ad": "Depo rafları", "acik": "Arka odaya çelik raflar: depoya 50 koli sığar (şimdi 25).", "fiyat": 45000, "ik": "raf", "gun": 5},
	"depo2": {"ad": "Büyük depo", "acik": "Bitişikteki boş oda depoya katılır: 90 koli sığar.", "fiyat": 160000, "ik": "raf", "sart": "depo1", "gun": 14},
	"manav": {"ad": "Manav tezgâhı", "acik": "Dedenin eski terazisi tamir edildi: domates, patates, soğan kiloyla satılır.", "fiyat": 40000, "ik": "urun", "gun": 2},
	"manav2": {"ad": "Manav genişletme", "acik": "Tezgâhın önüne alçak bir basamak ve üç kasa daha: salatalık, biber, limon da satılır.", "fiyat": 150000, "ik": "urun", "sart": "manav"},
	"araba": {"ad": "Market arabası", "acik": "Müşteriler araba iter: daha hızlı seçer, daha hızlı yürür, bir ürün fazla alır.", "fiyat": 70000, "ik": "kamyon", "sart": "raf2"},
	"klima": {"ad": "Klima", "acik": "Serin dükkânda müşterinin sabrı %20 artar.", "fiyat": 110000, "ik": "yukselt", "sart": "boya"},
	"dondurucu": {"ad": "Dondurucu", "acik": "Sağ duvara camlı dondurucu: kıyma, tavuk, köfte, balık satabilirsin.", "fiyat": 120000, "ik": "dolap", "sart": "dolap1"},
	"jenerator": {"ad": "Jeneratör", "acik": "Elektrik kesilince devreye girer: ışık yanar, POS çalışır, hiçbir şey bozulmaz.", "fiyat": 130000, "ik": "yukselt", "sart": "dolap1"},
	"neon": {"ad": "Neon tabela", "acik": "Işıl ışıl bir tabela: sokaktan daha çok müşteri girer.", "fiyat": 300000, "ik": "yukselt", "sart": "isik"},
	"ekkasa": {"ad": "Ek kasa", "acik": "Tezgâhın soluna ikinci kasa. Elif oraya geçer, ana kasa yine senin olur.", "fiyat": 270000, "ik": "kasa", "sart": "kasiyer"},
	"genislet": {"ad": "Dükkânı genişlet", "acik": "Ön duvar ileri taşınır: yeni raf ve dolap yerleri.", "fiyat": 180000, "ik": "yukselt", "yildiz": 12},
	"raf3": {"ad": "Kahvaltılık rafı", "acik": "Büyük salonda 6 yeni göz.", "fiyat": 80000, "ik": "raf", "sart": "genislet"},
	"dolap2": {"ad": "Soğuk reyon", "acik": "İkinci büyük dolap: peynir, sucuk, dondurma.", "fiyat": 110000, "ik": "dolap", "sart": "genislet"},
	"raf4": {"ad": "Temizlik rafı", "acik": "Büyük salonda 6 yeni göz daha.", "fiyat": 100000, "ik": "raf", "sart": "genislet"},
	# ---- Halil Market (yalnız markette görünür)
	"koridor_a2": {"ad": "Koridor A'nın öbür yüzü", "acik": "Kahve, çay ve konserve reyonu: iki raf daha.", "fiyat": 200000, "ik": "raf", "mekan": "market"},
	"sag_duvar": {"ad": "Sağ duvar rafları", "acik": "Sağ duvara iki yeni raf: 12 yeni göz, daha çok çeşit.", "fiyat": 300000, "ik": "raf", "mekan": "market"},
	"koridor_b": {"ad": "Koridor B", "acik": "Ortaya ikinci raf adası: soslar, ev, kırtasiye ve pil reyonları.", "fiyat": 400000, "ik": "raf", "mekan": "market", "sart": "koridor_a2"},
	"sol3": {"ad": "Kişisel bakım reyonu", "acik": "Sol duvarın sonuna iki raf: kişisel bakım, bebek ve ev.", "fiyat": 250000, "ik": "raf", "mekan": "market"},
	"soguk2": {"ad": "Şarküteri dolapları", "acik": "Arka duvara iki soğuk dolap daha: şarküteri, peynir ve zeytin.", "fiyat": 350000, "ik": "dolap", "mekan": "market"},
	"kasa_onu": {"ad": "Kasa önü standı", "acik": "Sırada bekleyenler sakız, çikolata ve pil alır: her müşteri biraz daha harcar.", "fiyat": 150000, "ik": "para", "mekan": "market"},
	"kasa3": {"ad": "3. kasa", "acik": "Kasa 2'nin soluna yeni bir şerit. Kasiyer ayrıca alınır.", "fiyat": 400000, "ik": "kasa", "mekan": "market", "sart": "ekkasa"},
	"kasa4": {"ad": "4. kasa", "acik": "En soldaki şerit.", "fiyat": 500000, "ik": "kasa", "mekan": "market", "sart": "kasa3"},
	"kasa5": {"ad": "5. kasa", "acik": "Ana kasanın sağına bir şerit.", "fiyat": 600000, "ik": "kasa", "mekan": "market", "sart": "kasa4"},
	"kasa6": {"ad": "6. kasa", "acik": "Girişe en yakın şerit: kalabalık saatlerin kurtarıcısı.", "fiyat": 750000, "ik": "kasa", "mekan": "market", "sart": "kasa5"},
}
const DEKOR := ["cicek", "boya", "isik", "zemin"]
static var PERSONEL := {
	"cirak3": {"ad": "Çırak Kaan", "is": "Markette üçüncü çırak: koridorlar uzadıkça raflar boş kalmasın.", "fiyat": 140000, "maas": 9000, "model": "mert", "glb": "cirak", "sart": "cirak2"},
	"cirak4": {"ad": "Çırak Deniz", "is": "Dördüncü çırak: kalabalık saatlerde bile raflar dolu.", "fiyat": 180000, "maas": 9000, "model": "burak", "glb": "cirak", "sart": "cirak3"},
	"cirak2": {"ad": "Çırak Emre", "is": "Markette ikinci çırak: Yusuf'la birlikte rafları doldurur.", "fiyat": 100000, "maas": 9000, "model": "kurye", "glb": "cirak", "sart": "cirak"},
	"cirak": {"ad": "Çırak Yusuf", "is": "Boşalan gözleri depodan doldurur.", "fiyat": 60000, "maas": 6000, "model": "cirak", "sart": "raf2"},
	"tedarikci": {"ad": "Nuri Abi", "is": "Akşam eksiklere bakıp siparişi kendi verir.", "fiyat": 95000, "maas": 8000, "model": "osman", "sart": "cirak"},
	"kasiyer": {"ad": "Kasiyer Elif", "is": "Kasaya bakar; istersen kasayı sen devralırsın.", "fiyat": 130000, "maas": 10000, "model": "kasiyer", "sart": "otookuyucu", "gun": 7},
	"kasiyer2": {"ad": "Kasiyer Sinan", "is": "Ana kasaya geçer; böylece iki kasa da kendi çalışır.", "fiyat": 150000, "maas": 12000, "model": "kasiyer2", "glb": "cirak", "sart": "ekkasa"},
	"kasiyer3": {"ad": "Kasiyer Zehra", "is": "3. kasaya bakar.", "fiyat": 150000, "maas": 12000, "model": "kasiyer", "sart": "kasa3"},
	"kasiyer4": {"ad": "Kasiyer Murat", "is": "4. kasaya bakar.", "fiyat": 150000, "maas": 12000, "model": "kasiyer2", "glb": "cirak", "sart": "kasa4"},
	"kasiyer5": {"ad": "Kasiyer Esra", "is": "5. kasaya bakar.", "fiyat": 150000, "maas": 12000, "model": "kasiyer", "sart": "kasa5"},
	"kasiyer6": {"ad": "Kasiyer Okan", "is": "6. kasaya bakar.", "fiyat": 150000, "maas": 12000, "model": "kasiyer2", "glb": "cirak", "sart": "kasa6"},
}
const MAX_SEVIYE := 5
## Depo kaç koli alır: bakkalda başta 25, Depo rafları ile 50, Büyük depo ile 90; markette 220.
## Ekmek ve simit sayılmaz: aynı gün rafa çıkar, akşam bayatlar.
const DEPO_KOLI := [25, 50, 90]
const DEPO_MARKET := 220
const KOLI := {"raf": 6, "dolap": 6, "ekmek": 10, "manav": 10, "dondurucu": 6}
const ACIL_ORAN := 120       # yüzde: acil siparişte koli fiyatı
const ACIL_SURE := 10.0
static var GOREV := [
	{"id": "ac", "ad": "Rafları doldur, kepengi kaldır", "odul": 5000},
	{"id": "gun1", "ad": "Dedenin dükkânında ilk günü bitir", "odul": 15000},
	{"id": "siparis", "ad": "Tabletten ilk siparişini ver", "odul": 15000},
	{"id": "manav", "ad": "Manav tezgâhını kur, teraziyle sat", "odul": 20000},
	{"id": "barkod", "ad": "Barkod okuyucu al", "odul": 15000},
	{"id": "cesit7", "ad": "7 çeşit ürüne ulaş", "odul": 20000},
	{"id": "dolap1", "ad": "Buzdolabı al", "odul": 25000},
	{"id": "gun10", "ad": "10. güne ulaş", "odul": 20000, "esya": "radyo"},
	{"id": "pos", "ad": "POS cihazı al", "odul": 30000},
	{"id": "boya", "ad": "Duvarları boyat", "odul": 25000},
	{"id": "sat1500", "ad": "Bir günde 1.500 TL satış yap", "odul": 40000},
	{"id": "raf2", "ad": "İkinci rafı kur", "odul": 40000},
	{"id": "cirak", "ad": "Çırak Yusuf'u işe al", "odul": 50000},
	{"id": "cesit15", "ad": "15 çeşit ürüne ulaş", "odul": 60000},
	{"id": "kasiyer", "ad": "Kasiyer Elif'i işe al", "odul": 80000},
	{"id": "usta", "ad": "Usta Bakkal unvanını al", "odul": 30000, "esya": "tabela"},
	{"id": "genislet", "ad": "Dükkânı genişlet", "odul": 120000},
	{"id": "cesit25", "ad": "25 çeşit ürüne ulaş", "odul": 150000},
	{"id": "sat6000", "ad": "Bir günde 6.000 TL satış yap", "odul": 200000},
	{"id": "cesit38", "ad": "Bütün ürünleri sat", "odul": 500000},
]
const POSET_UCRETI := 25
static var PARALAR: Array[int] = [20000, 10000, 5000, 2000, 1000, 500, 100, 50, 25]
const GUN_SURE := 210.0
const SAAT_AC := 8.0
const SAAT_KAPA := 21.0
const TEZGAH_Y := 0.955

## saat: her gün aynı saatte gelir, hep: her zamanki siparişi, guven: veresiyeyi ödeme eğilimi
static var TIPLER := [
	{"model": "fatma", "adlar": ["Fatma Teyze"], "sabir": 1.25, "hiz": .85, "olcek": .98, "kart": .1, "poset": .7, "saat": 8.7, "hep": ["ekmek", "yumurta"], "guven": .95, "defter": .5},
	{"model": "riza", "adlar": ["Muhtar Rıza Bey"], "sabir": 1.3, "hiz": .8, "olcek": 1.02, "kart": .2, "poset": .4, "saat": 9.9, "hep": ["cay", "seker"], "guven": .9, "defter": .15},
	{"model": "bekci", "adlar": ["Gece Bekçisi Hamdi"], "sabir": 1.2, "hiz": .95, "olcek": 1.04, "kart": .2, "poset": .2, "saat": 20.2, "hep": ["simit", "cay", "biskuvi"], "guven": .85, "defter": .3},
	{"model": "mert", "adlar": ["Mert"], "sabir": .85, "hiz": 1.15, "olcek": 1.03, "kart": .6, "poset": .3, "saat": 12.4, "hep": ["makarna", "cips", "gazoz"], "guven": .35, "defter": .6},
	{"model": "can", "adlar": ["Can", "Ege", "Yiğit"], "sabir": 1.0, "hiz": 1.2, "olcek": .78, "kart": 0.0, "poset": .15, "cocuk": true, "saat": 15.4, "hep": ["biskuvi", "cips", "gazoz"], "guven": .5, "defter": 0.0},
	{"model": "kiz", "adlar": ["Defne", "Zehra", "Nil"], "sabir": 1.0, "hiz": 1.15, "olcek": .76, "kart": 0.0, "poset": .15, "cocuk": true, "guven": .5, "defter": 0.0},
	{"model": "ayse", "adlar": ["Ayşe", "Melike", "Buse"], "sabir": 1.0, "hiz": 1.05, "olcek": 1.0, "kart": .6, "poset": .5, "guven": .8, "defter": .1},
	{"model": "hasan", "adlar": ["Hasan Usta"], "sabir": 1.1, "hiz": .95, "olcek": 1.04, "kart": .3, "poset": .6, "saat": 18.9, "hep": ["ekmek", "ekmek", "yogurt"], "guven": .75, "defter": .35},
	{"model": "zeynep", "adlar": ["Zeynep Hanım", "Sevda Hanım"], "sabir": .95, "hiz": 1.05, "olcek": 1.0, "kart": .75, "poset": .45, "guven": .85, "defter": .08},
	{"model": "kemal", "adlar": ["Kemal", "Serkan", "Tolga"], "sabir": 1.0, "hiz": 1.0, "olcek": 1.06, "kart": .55, "poset": .4, "guven": .6, "defter": .2},
	{"model": "nine", "adlar": ["Hatice Nine", "Emine Nine"], "sabir": 1.4, "hiz": .72, "olcek": .94, "kart": 0.0, "poset": .7, "guven": .97, "defter": .4},
	{"model": "ismail", "adlar": ["İsmail Dede"], "sabir": 1.4, "hiz": .74, "olcek": .98, "kart": 0.0, "poset": .4, "saat": 11.0, "hep": ["ekmek", "seker"], "guven": .95, "defter": .3},
	{"model": "selin", "adlar": ["Selin", "Ceren", "İrem"], "sabir": .9, "hiz": 1.15, "olcek": .98, "kart": .75, "poset": .3, "guven": .6, "defter": .15},
	{"model": "derya", "adlar": ["Derya Hanım", "Avukat Pınar"], "sabir": .75, "hiz": 1.2, "olcek": 1.02, "kart": .9, "poset": .4, "guven": .85, "defter": .03},
	{"model": "burak", "adlar": ["Burak", "Emre", "Onur"], "sabir": .95, "hiz": 1.25, "olcek": 1.05, "kart": .6, "poset": .25, "guven": .55, "defter": .15},
	{"model": "cemal", "adlar": ["Cemal Amca", "Orhan Amca"], "sabir": 1.15, "hiz": .85, "olcek": 1.03, "kart": .25, "poset": .55, "guven": .7, "defter": .35},
	{"model": "osman", "adlar": ["Kasap Osman"], "sabir": 1.0, "hiz": 1.0, "olcek": 1.04, "kart": .3, "poset": .2, "guven": .9, "defter": .1},
	{"model": "turist", "adlar": ["Turist John", "Turist Hans"], "sabir": 1.2, "hiz": .95, "olcek": 1.05, "kart": .7, "poset": .5, "guven": 0.0, "defter": 0.0, "bahsis": true},
]


static func tl(k: int) -> String:
	return Dil.tl(k)


## Bir raf gözüne sığan düzen: x=yan yana, y=üst üste, z=arka arkaya
static func dizilim(u: String) -> Vector3i:
	var b: Vector3 = URUN[u]["b"]
	var yer: String = URUN[u]["yer"]
	if yer == "manav":
		return Vector3i(4, 3, 1)
	if yer == "dondurucu":
		return Vector3i(2, 2, 3)
	if yer == "gazete":
		return Vector3i(1, 6, 1)
	var en: float = {"raf": .72, "dolap": .98, "ekmek": 1.18}[yer]
	var der: float = {"raf": .43, "dolap": .52, "ekmek": .50}[yer]
	var yuk: float = {"raf": .42, "dolap": .40, "ekmek": .40}[yer]
	return Vector3i(clampi(int(en / (b.x + .008)), 1, 6), clampi(int(yuk / b.y), 1, 2 if yer != "ekmek" else 3), clampi(int(der / (b.z + .008)), 1, 2))


## Kozmetik: kategori, kimlik, ad, doku ya da renk, fiyat
static var KOZMETIK := [
	["duvar", "krem", "Krem", Vector3(1, .97, .90), 0], ["duvar", "mavi", "Gök mavisi", Vector3(.78, .90, 1.0), 15000], ["duvar", "nane", "Nane yeşili", Vector3(.82, .97, .84), 15000],
	["duvar", "seftali", "Şeftali", Vector3(1.0, .86, .76), 15000], ["duvar", "lavanta", "Lavanta", Vector3(.90, .84, 1.0), 20000],
	["fayans", "fayans", "Turkuaz çini", "", 0], ["fayans", "fayans_kirmizi", "Kiremit", "", 25000], ["fayans", "fayans_lacivert", "Lacivert", "", 25000], ["fayans", "fayans_zumrut", "Zümrüt", "", 25000], ["fayans", "fayans_krem", "Krem", "", 20000],
	["zemin", "zemin", "Kırmızı karo", "", 0], ["zemin", "zemin_sb", "Siyah beyaz", "", 40000], ["zemin", "zemin_mavi", "Mavi beyaz", "", 40000], ["zemin", "zemin_yesil", "Yeşil krem", "", 40000],
	["isik", "sicak", "Sıcak ışık", Vector3(1, 1, 1), 0], ["isik", "dogal", "Doğal ışık", Vector3(.93, 1.0, 1.08), 10000], ["isik", "aksam", "Gün batımı", Vector3(1.08, .96, .84), 10000],
]


static func kapasite(u: String) -> int:
	var d := dizilim(u)
	return mini(d.x * d.y * d.z, 12)


## Müşterinin vereceği para (gerçekçi yuvarlama)
static func verilecek(toplam: int, r: float) -> int:
	var secenek: Array[int] = []
	for m: int in notlar():
		var v := int(ceil(float(toplam) / m)) * m
		if not secenek.has(v):
			secenek.append(v)
	return secenek[clampi(int(r * secenek.size()), 0, secenek.size() - 1)]


static func koli(u: String) -> int:
	return KOLI[URUN[u]["yer"]]


static func depo_kapasite() -> int:
	if Durum.mekan == "market":
		return DEPO_MARKET
	return DEPO_KOLI[2] if Durum.var_mi("depo2") else (DEPO_KOLI[1] if Durum.var_mi("depo1") else DEPO_KOLI[0])


## Nuri Abi eğitildikçe toptancıyla pazarlık eder: 4. seviyede %5, 5. seviyede %10 indirim
static func toptanci_indirim() -> int:
	if not Durum.personel.has("tedarikci"):
		return 0
	return [0, 0, 0, 0, 5, 10][clampi(Durum.seviye("tedarikci"), 0, 5)]


static func koli_fiyat(u: String, acil: bool) -> int:
	var f: int = Durum.alis(u) * koli(u) * (100 - toptanci_indirim()) / 100
	# kurye filosu varsa acil sipariş farkı yok
	return f * ACIL_ORAN / 100 if acil and not (not Durum.holding.is_empty() and bool(Durum.holding.get("kurye", false))) else f


## Gözün bağlı olduğu raf birimi
static func birim(i: int) -> Dictionary:
	_bc_yap()
	return _bc[i] if i >= 0 and i < _bc.size() else birimler()[0]


static func birim_bas(ad: String) -> int:
	var t := 0
	for b: Dictionary in birimler():
		if b["ad"] == ad:
			return t
		t += int(b["n"])
	return 0


## Kâğıt paralar, küçükten büyüğe (müşterinin yuvarladığı tutarlar)
static func notlar() -> Array[int]:
	var l: Array[int] = []
	for p: int in PARALAR:
		if Dil.kagit_mi(p):
			l.push_front(p)
	return l


static func bozdur(tutar: int, en_buyuk: int = 1 << 30) -> Array[int]:
	var l: Array[int] = []
	for p: int in PARALAR:
		if p > en_buyuk:
			continue
		while tutar >= p:
			l.append(p)
			tutar -= p
	return l


## Hikâye: 30 gün, 2-3 günde bir senaryo. 30'dan sonra tekrar eden olaylar karışık gelir.
static var SENARYO := {
	1: {"id": "insaat", "ad": "Karşıda inşaat", "haber": "Karşı köşede inşaat başladı. Mahallede bir zincir market açılacağı konuşuluyor.", "yarin": "Karşı köşede yarın inşaat başlıyor. Bir zincir market açılacağı konuşuluyor."},
	3: {"id": "acilis", "ad": "Ucuz Zincir açıldı", "haber": "Ucuz Zincir bugün açılıyor! Açılış indirimi var, müşteri azalabilir.", "yarin": "Ucuz Zincir yarın açılıyor! Açılış indirimi olacak, müşteri azalabilir."},
	5: {"id": "mac", "ad": "Derbi günü", "haber": "Bu akşam derbi var! Akşamüstü çekirdek, cips ve gazoz kapışılır.", "yarin": "Yarın akşam derbi var! Çekirdek, cips ve gazozu stokla."},
	7: {"id": "brosur", "ad": "Zincirin broşürü", "haber": "Ucuz Zincir bütün mahalleye indirim broşürü dağıttı.", "yarin": "Ucuz Zincir yarın bütün mahalleye indirim broşürü dağıtacak."},
	9: {"id": "elektrik", "ad": "Elektrik kesintisi", "haber": "Bugün öğleden sonra mahallede planlı elektrik kesintisi var.", "yarin": "Yarın öğleden sonra mahallede planlı elektrik kesintisi var."},
	12: {"id": "indirim", "ad": "Zincirin indirim haftası", "haber": "Ucuz Zincir üç günlük indirim haftası başlattı.", "yarin": "Ucuz Zincir yarın üç günlük indirim haftası başlatıyor."},
	15: {"id": "zabita", "ad": "Zabıta denetimi", "haber": "Belediye bugün dükkânları denetleyecek. Rafların dolu olsun!", "yarin": "Belediye yarın dükkânları denetleyecek. Raflar dolu, fiyatlar makul olsun!"},
	17: {"id": "kart", "ad": "Zincirin müşteri kartı", "haber": "Ucuz Zincir puan kartı çıkardı, mahalleli kart kapmaya gidiyor.", "yarin": "Ucuz Zincir yarın puan kartı çıkarıyor."},
	20: {"id": "dede", "ad": "Dede ziyareti", "haber": "Halil Dede bugün dükkâna uğrayacak! Onu mahcup etme.", "yarin": "Halil Dede yarın dükkâna uğrayacak! Onu mahcup etme."},
	22: {"id": "bayram", "ad": "Bayram", "haber": "Bayram geldi! Şeker, çikolata ve kolonya çok satılır, çocuklar harçlıkla gelir.", "yarin": "Yarın bayram! Şeker, çikolata ve kolonyayı hazırla, çocuklar harçlıkla gelir."},
	24: {"id": "zam", "ad": "Zam haberi", "haber": "Toptancı yarından itibaren her şeye %10 zam yapıyor. Bugün stok yapmanın tam zamanı.", "yarin": "Toptancıda zam söylentisi var. Yarın stok yapmayı düşün."},
	26: {"id": "kar", "ad": "Kar yağdı", "haber": "Gece lapa lapa kar yağdı. Kimse çarşıya inemez, herkes sana gelecek!", "yarin": "Yarın kar bekleniyor. Kimse çarşıya inemez, herkes sana gelecek!"},
	28: {"id": "dugun", "ad": "Mahalle düğünü", "haber": "Fatma Teyze'nin torunu evleniyor! Düğün için büyük bir sipariş gelecek.", "yarin": "Yarın Fatma Teyze'nin torununun düğünü var! Büyük bir sipariş gelecek."},
	30: {"id": "final", "ad": "Son gün", "haber": "Ucuz Zincir'in önüne kamyonlar yanaşmış. Bir şeyler oluyor…", "yarin": "Ucuz Zincir'in önünde yarın bir hareketlilik olacakmış…"},
}
## Bu yüzdenin üstündeki satış fiyatı fahiş sayılır, zabıta ceza yazar
const FAHIS := 120
const TEKRAR := ["mac", "zabita", "bayram", "elektrik", "kar", "dugun"]
const MUDUR_GUN := [3, 6, 10, 13, 16, 19, 23, 27]
const FINAL_GUN := 30
static var ROZET := [
	["siftah", "Siftah", "İlk satışını yaptın"],
	["m100", "Mahallenin bakkalı", "100 müşteriye hizmet"],
	["m500", "Herkes seni tanıyor", "500 müşteriye hizmet"],
	["m1000", "Mahalle efsanesi", "1000 müşteriye hizmet"],
	["e100", "Fırının dostu", "100 ekmek sattın"],
	["e500", "Ekmek teknesi", "500 ekmek sattın"],
	["k25", "Kartlı devir", "25 kartlı ödeme"],
	["v10", "Defter tutan", "10 kez deftere yazdın"],
	["o5", "Alacak tahsil", "5 veresiye borcu ödendi"],
	["a5", "Acil kurye", "5 acil sipariş verdin"],
	["s10", "Düzenli toptancı", "10 sipariş verdin"],
	["h3", "Hatasız kasa", "3 gün hiç hata yapmadın"],
	["y3", "Üç yıldız", "Bir günü üç yıldızla bitirdin"],
	["y10", "Yıldızlar ustası", "10 günü üç yıldızla bitirdin"],
	["c20", "Zengin raflar", "20 çeşit ürün"],
	["usta", "Usta Bakkal", "Dedenin sınavını geçtin"],
	["zabita", "Temiz dükkân", "Zabıta denetiminden alnının akıyla çıktın"],
	["mac", "Derbi gecesi", "Maç günü hedefini tuttun"],
	["bayram", "Bayram şekeri", "Bayramda hedefini tuttun"],
	["elektrik", "Karanlıkta kasa", "Elektrik kesintisinde kimseyi kaçırmadın"],
	["kar", "Kar kahramanı", "Karlı günde kimseyi kaçırmadın"],
	["dugun", "Düğün bizden", "Düğün siparişini yetiştirdin"],
	["ekip", "Ekip kuruldu", "Üç çalışanın da işe başladı"],
	["pay70", "Mahallenin gözdesi", "Mahalle payın %70'i geçti"],
	["sube1", "İlk şube", "Başka mahallede ilk dükkânını açtın"],
	["sube5", "Bakkal zinciri", "Beş şubenin hepsi senin (ironik, değil mi?)"],
]
const ROZET_ODUL := 5000


## Hikâye bitince başka mahallelerde şube (kuruş). gelir: raf başına günlük ciro katkısı
static var SUBE := {
	"cami": {"ad": "Cami Yanı Bakkalı", "yer": "Yeşilova Mahallesi", "fiyat": 1500000, "kira": 20000, "gelir": 18000, "raf": 2, "max": 6, "acik": "Küçük, samimi bir köşe bakkalı. Sabah ekmeği çok satar."},
	"carsi": {"ad": "Çarşı Şarküteri", "yer": "Eski Çarşı", "fiyat": 4000000, "kira": 45000, "gelir": 26000, "raf": 3, "max": 8, "acik": "Esnafın uğrak yeri. Peynir, zeytin, sucuk."},
	"sahil": {"ad": "Sahil Büfesi", "yer": "Irmak Kenarı", "fiyat": 6000000, "kira": 60000, "gelir": 30000, "raf": 3, "max": 8, "acik": "Yürüyüş yolunda. Dondurma ve içecek kapışılır."},
	"kampus": {"ad": "Kampüs Market", "yer": "Üniversite Yolu", "fiyat": 9000000, "kira": 90000, "gelir": 34000, "raf": 4, "max": 10, "acik": "Öğrenciler hiç eksik olmaz. Makarna, cips, enerji."},
	"sanayi": {"ad": "Sanayi Büfesi", "yer": "Sanayi", "fiyat": 3000000, "kira": 30000, "gelir": 22000, "raf": 2, "max": 6, "acik": "İşçiler sabah erkenden gelir: ekmek, çay, su. Fiyata duyarlılar."},
	"merkez": {"ad": "Merkez Süpermarket", "yer": "Şehir Merkezi", "fiyat": 25000000, "kira": 250000, "gelir": 42000, "raf": 8, "max": 20, "acik": "Eski Ucuz Zincir binası. Büyük ciro, büyük masraf."},
}
const SUBE_KISI := 4
const SUBE_DEKOR := 3
