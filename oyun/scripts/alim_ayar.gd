class_name AlimAyar
## Müşterinin fiyata bakıp karar vermesi için bütün ayarlar (kod değiştirmeden dengelenir).
## Sayılar ekonomi ölçümüyle seçildi: tools ya da test.gd ekonomi (PROFIL=...) ile yeniden denenir.

## Fiyat referansın bu kadar üstüne çıkana kadar kimse umursamaz (0.05 = %5)
const TOLERANS := 0.05
## Tolerans aşıldıktan sonra her %10 pahalılıkta almama ihtimalinin artışı (hassasiyet 1 için)
const EGIM := 1.2
## En pahalı durumda bile alan küçük bir pay kalır
const EN_AZ_KABUL := 0.08
## Ucuz ürünü iki tane alma: referansın bu oranının altında başlar
const UCUZ_ESIK := 0.96
## Referanstan her %10 ucuzlukta ikinci ürünü alma ihtimali
const UCUZ_IKI := 3.0
## İkame: benzer ürün en az bu kadar daha uygun görünmeli
const IKAME_FARK := 0.04

## Fiyat ünü (0-100, başta 50): mahallede fiyatlarının nasıl konuşulduğu. Müşteri aralığını çarpar.
const UN_BASLANGIC := 50
const UN_HIZ := 0.35          # her akşam hedefe bu oranla yaklaşır (birkaç günde hissedilir)
const UN_FIYAT := 1.0         # fiyat ortalamasının her 1 puanı hedefi bu kadar oynatır
const UN_VAZGEC := 25.0       # fiyat yüzünden alınmayan ürün oranı hedefi düşürür
const UN_ARA_PAHALI := 1.40   # fiyat ünü 0 iken müşteri aralığı çarpanı
const UN_ARA_UCUZ := 0.55     # fiyat ünü 100 iken

## Mahalle payında fiyat ortalamasının etkisi (eskiden 0.25; fiyat ünü de fiyata baktığı için azaltıldı)
const PAY_FIYAT := 0.12

## Ucuz Zincir açıkken mahalle referans fiyatı (liste fiyatının yüzdesi)
const ZINCIR_REF := 97
const ZINCIR_INDIRIM_REF := 90

## Müşteri tipleri: hassas (fiyat hassasiyeti), sadakat (her zamanki ürününde pahalılığa katlanma),
## esneklik (benzer ürüne geçme isteği), butce (listesinin referans fiyatına göre cebindeki para)
const VARSAYILAN := {"hassas": 1.0, "sadakat": .4, "esneklik": .6, "butce": 1.6}
const PROFIL := {
	"fatma": {"hassas": 1.2, "sadakat": .7, "esneklik": .6, "butce": 1.55},
	"riza": {"hassas": .6, "sadakat": .8, "esneklik": .3, "butce": 1.85},
	"bekci": {"hassas": 1.0, "sadakat": .6, "esneklik": .5, "butce": 1.55},
	"mert": {"hassas": 1.7, "sadakat": .2, "esneklik": .9, "butce": 1.4},
	"can": {"hassas": 1.3, "sadakat": .3, "esneklik": .7, "butce": 1.4},
	"kiz": {"hassas": 1.3, "sadakat": .3, "esneklik": .7, "butce": 1.4},
	"ayse": {"hassas": 1.0, "sadakat": .4, "esneklik": .7, "butce": 1.6},
	"hasan": {"hassas": 1.4, "sadakat": .6, "esneklik": .6, "butce": 1.45},
	"zeynep": {"hassas": .9, "sadakat": .5, "esneklik": .5, "butce": 1.7},
	"kemal": {"hassas": 1.0, "sadakat": .4, "esneklik": .6, "butce": 1.6},
	"nine": {"hassas": 1.4, "sadakat": .8, "esneklik": .4, "butce": 1.5},
	"ismail": {"hassas": 1.1, "sadakat": .9, "esneklik": .3, "butce": 1.55},
	"selin": {"hassas": 1.0, "sadakat": .3, "esneklik": .8, "butce": 1.55},
	"derya": {"hassas": .35, "sadakat": .6, "esneklik": .3, "butce": 2.45},
	"burak": {"hassas": 1.1, "sadakat": .3, "esneklik": .8, "butce": 1.55},
	"cemal": {"hassas": 1.0, "sadakat": .6, "esneklik": .5, "butce": 1.6},
	"osman": {"hassas": .8, "sadakat": .5, "esneklik": .5, "butce": 1.75},
	"turist": {"hassas": .3, "sadakat": .1, "esneklik": .5, "butce": 2.45},
}

## Aynı işi gören ürünler: pahalı bulunan ürünün yerine buradan biri alınabilir
const GRUP := [
	["sut", "kefir"],
	["yogurt", "meyveyogurt", "labne"],
	["peynir", "kasar", "labne"],
	["sucuk", "salam", "sosis"],
	["kiyma", "kofte", "tavuk", "balik"],
	["makarna", "noodle", "bulgur", "pirinc"],
	["pirinc", "bulgur"],
	["mercimek", "nohut", "fasulye"],
	["gazoz", "kola", "soda", "limonata"],
	["meyvesuyu", "limonata", "kakaolusut"],
	["su", "soda"],
	["cips", "cekirdek", "kraker", "findik"],
	["cikolata", "gofret", "biskuvi", "kek", "lokum"],
	["bal", "recel", "helva"],
	["cay", "kahve", "hazirkahve"],
	["yag", "zeytinyagi"],
	["deterjan", "yumusatici"],
	["bulasik", "temizleyici", "camasirsuyu"],
	["pecete", "tuvalet", "mendil"],
	["sampuan", "sabun"],
	["deodorant", "kolonya"],
	["corba", "noodle"],
	["ton", "misir"],
	["ketcap", "salca"],
	["ekmek", "simit"],
	["domates", "salatalik", "biber"],
]
## Kullanımı benzeyen ama aynı olmayan ürünler: daha isteksiz geçilir (çarpan)
const CAPRAZ := {
	"sut": [["yogurt", .35], ["ayran", .3]],
	"ayran": [["yogurt", .35]],
	"tereyagi": [["yag", .3]],
	"puding": [["meyveyogurt", .3], ["kek", .3]],
	"yumurta": [["peynir", .25]],
}
