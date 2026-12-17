class_name Diyalog
## Mahallelinin sözleri. Torbadan çeker: bir söz, diğerleri bitmeden tekrar gelmez.

static var _torba := {}

const SELAM := {
	"fatma": ["Kolay gelsin evladım.", "Hayırlı işler yavrum, deden görse gururlanırdı.", "Sabahın bereketi üstüne olsun.", "Torunlar geliyor, ev şenlenecek.", "Dizlerim tutmuyor ama ekmeği senden alırım.", "Dün akşam börek yaptım, sana da getireceğim.", "Halil Dede'nin tezgâhı gene açık, çok şükür."],
	"riza": ["Selamünaleyküm, nasıl işler?", "Deden de böyle çalışkandı.", "Mahallenin nabzı bu dükkânda atar.", "Kaldırımı belediyeye yazdım, yapacaklar.", "Bir çayını içerdim ama toplantı var.", "Halil Dede'yle bu tezgâhta çok dertleştik.", "Muhtarlıkta şeker bitmiş gene."],
	"bekci": ["Mahalle sakin, bir sizin ışık yanıyor.", "Gece uzun, çay lazım bana.", "Kepengi iyi kilitle, ben de bakarım.", "Nöbet başlıyor, hadi hayırlısı.", "Köşedeki kedi gene kapında bekliyor.", "Bu saatte açık tek dükkân sensin."],
	"mert": ["Abi acelem var, ders başlıyor.", "Selam abi, öğrenci usulü alışveriş.", "Vizeler bitti sonunda!", "Ev arkadaşım makarna yapacakmış, inanmadım.", "Burs yatınca hepsini ödeyeceğim abi.", "Kahvaltı mı? Cips kahvaltı sayılır bence.", "Abi en ucuzundan ver, ay sonu."],
	"can": ["Amca bunlar kaç lira?", "Annem gönderdi, listeyi unuttum.", "Maçta üç gol attım!", "Paramı kumbaradan çıkardım.", "Sınıftakilere de alacağım.", "Amca sende taso var mı?", "Karnem çok iyi geldi!"],
	"kiz": ["Bunu kendi paramla alıyorum!", "Kardeşime de bir tane aldım.", "Öğretmenim çok iyi okuyor dedi.", "Amca kediniz var mı?", "Doğum günüm yarın!", "Annem dışarıda bekliyor, çabuk olalım."],
	"ayse": ["Merhaba, kolay gelsin.", "Hayırlı işler!", "İşten çıktım, eve bir şey lazım mı diye uğradım.", "Dükkân gün geçtikçe güzelleşiyor.", "Arkadaşlar gelecek, eli boş olmaz.", "Tam kapanmadan yetiştim.", "Bugün hava ne güzel, değil mi?"],
	"hasan": ["Hayırlı işler komşu.", "Evden liste verdiler gene.", "Usta adam ekmeksiz oturmaz sofraya.", "Bütün gün boya yaptım, belim koptu.", "Duvarların boya istiyorsa numaram sende.", "Hanım unutma dedi, unuttum gene."],
	"zeynep": ["İyi günler.", "Merhaba, bunları alacağım.", "Okuldan çıktım, kâğıt okuyacağım bütün gece.", "Fiyat etiketlerin çok düzenli, bravo.", "Veli toplantısı vardı, yorulmuşum.", "Misafir gelecek, son anda hatırladım."],
	"kemal": ["Selam, kolay gelsin.", "Eyvallah usta.", "Taksi durağından geliyorum, çocuklara alacağım.", "Trafik felaketti, sorma.", "Akşam maç var, hazırlıksız olmaz.", "Bir solukta alıp çıkayım.", "Siftah benden olsun mu?"],
	"nine": ["Gözlüğüm yanımda, etiketleri okuyorum artık.", "Sen Halil'in torunusun, bildim.", "Ağır ağır gelirim, acelem yok yavrum.", "Gençken bu dükkândan akide şekeri alırdım.", "Eskiden bakkalda her şey tartıyla satılırdı.", "Komşunun torunu evleniyormuş, duydun mu?"],
	"ismail": ["Selamünaleyküm evlat.", "Deden benim kırk yıllık dostumdu.", "Camiden çıktım, ekmeği alıp gideyim.", "Halil bu tezgâhı kendi eliyle yaptı.", "Allah bereket versin.", "Yaşlılık işte, her gün aynı yol."],
	"selin": ["Selam! Kütüphaneden kaçtım.", "Bir kahve molası, hemen döneceğim.", "Kartla oluyor mu, nakit taşımıyorum.", "Proje teslimi gece yarısı, enerji lazım.", "Yurtta herkes bana sipariş verdi.", "Dükkânın fotoğrafını çektim, çok tatlı."],
	"derya": ["Merhaba, biraz acelem var.", "Toplantıya beş dakikam var.", "Hızlı olabilir miyiz?", "Telefonum susmuyor, kusura bakmayın.", "Ofise bir şeyler alacağım.", "Adliyeden geliyorum, uzun gündü."],
	"burak": ["Antrenmandan çıktım, açım.", "Selam hocam!", "Bugün on kilometre koştum.", "Protein var mı diye soracaktım da neyse.", "Akşama halı saha var, gelir misin?", "Su, bol bol su lazım."],
	"cemal": ["Ooo, dükkân açılmış, maşallah.", "Emekli maaşı yattı, uğrayayım dedim.", "Kahvede seni konuştuk, iyi gidiyorsun.", "Doktor şeker yeme dedi ama…", "Tavla oynar mısın sen?", "Hanım görmeden şu bisküviyi alayım."],
	"osman": ["Komşu, kasada bozuk para var mı?", "Bizim dükkândan da beklerim.", "Esnaf esnaftan alacak, kural bu.", "Bugün et geldi, ondan geciktim.", "Çırak kaçtı, tek kaldım gene.", "Hayırlı işler komşum."],
	"turist": ["Hello! Merhaba!", "Very nice shop! Çok güzel!", "Bu ne demek, 'bakkal'?", "Turkish tea, please? Çay!", "Teşekkur… teşekkür ederim!", "Wow, real neighbourhood shop!"],
}
const HEP := ["Her zamankinden aldım, bilirsin.", "Her günkü gibi, şaşmam ben.", "Aynı saat, aynı sipariş.", "Beni görünce ne alacağımı bilirsin sen.", "Alışkanlık işte, her gün buradayım."]
const SABAH := ["Günaydın! Erkencisin.", "Günaydın, ekmek sıcak mı?", "Hayırlı sabahlar.", "Sabah sabah iyi ki açıksın."]
const AKSAM := ["İyi akşamlar, kapatmadan yetiştim.", "Akşam sofrasına eksik kalmasın.", "Bütün gün ayaktaydım, sen de öylesin.", "İyi akşamlar komşu."]
const YENI := {
	"boya": ["Duvarlar pırıl pırıl olmuş!", "Boya kokusu bile güzel geldi."],
	"zemin": ["Yeni karolar çok yakışmış.", "Yerler ne güzel olmuş böyle."],
	"isik": ["Oh, içerisi aydınlanmış.", "Artık etiketleri görebiliyorum."],
	"genislet": ["Dükkân kocaman olmuş!", "Halil Dede bu hâlini görse ağlardı."],
	"dolap1": ["Dolap gelmiş, buz gibi!", "Soğuk bir şeyler de var artık."],
}
const KESKE := ["Keşke %s de olsa.", "%s getirsen hemen alırım.", "%s bulamadım, getirecek misin?", "Bir de %s satsan tam olacak."]
const TESEKKUR := ["Teşekkürler, hayırlı işler!", "Sağ ol, bereketli olsun.", "Eline sağlık!", "Yine gelirim.", "Allah kazancını artırsın.", "Hadi kolay gelsin.", "Çok teşekkürler, görüşürüz.", "Dedenin dükkânı emin ellerde.", "Hızlıymışsın, bravo!", "Komşulara da söyleyeceğim.", "Güle güle kullanalım, sağ ol.", "İyi ki varsın mahallede.", "Haydi bana eyvallah."]
const KIZGIN := ["Çok bekledim, gidiyorum!", "Bu kuyruk bitmez…", "Olmaz böyle, kalsın!", "Ocakta yemek var, bekleyemem.", "Yarın daha erken gelirim artık.", "Neyse, başka zaman.", "Ayaklarım ağrıdı, vazgeçtim."]
const YOK := ["%s kalmamış!", "%s bitmiş, tüh.", "%s yok mu? Boş raf…", "%s için gelmiştim hâlbuki.", "Gene mi %s yok?"]
const EKSIK := ["Bu eksik oldu, bir daha say istersen.", "Para üstünde bir yanlışlık var.", "Komşum, eksik verdin gibi.", "Hesap tutmadı, bir bakar mısın?"]
const FAZLA_DURUST := ["Fazla verdin, al şunu geri.", "Dur dur, bu fazla. Helal lokma yiyelim.", "Yanlış saydın, fazlası burada."]
const VERESIYE := ["Bunu deftere yazsan olur mu?", "Cüzdanı evde unutmuşum, yazar mısın?", "Ay başında öderim, deftere yaz.", "Deden hep yazardı, sen de yazar mısın?", "Maaş yatınca getiririm, olur mu?"]
const VERESIYE_OK := ["Allah razı olsun, unutmam.", "Sağ ol, ay başı gelmeden getiririm.", "Deden gibisin, eksik olma."]
const VERESIYE_RET := ["Peki, ceplere bir bakayım… buldum.", "Tamam canım, nakit vereyim.", "Eh, ne yapalım, peşin olsun."]
const POSET := ["Bir de poşet alayım.", "Poşet de ver zahmet olmazsa.", "Bunlar elde gitmez, poşet lazım.", "Torba unutmuşum, poşet alayım."]
const KART_YOK := ["Kart geçmiyor mu? Neyse, nakit vereyim.", "POS yok mu burada? Bozuk çıkarayım.", "Kartla olmuyor demek, peki."]
const POSET_UNUT := ["Poşet istemiştim ama… neyse, birini alıyorum.", "Poşeti unuttun, kendim aldım."]
const POSET_FAZLA := ["Poşet istememiştim ki!", "Poşeti geri al, çantam var."]


static func sec(k: String, l: Array) -> String:
	if not _torba.has(k) or (_torba[k] as Array).is_empty():
		var t := l.duplicate()
		t.shuffle()
		# torba yenilenince az önceki söz hemen tekrar gelmesin
		if t.size() > 1 and _torba.get(k + "#son", "") == t.back():
			t.push_front(t.pop_back())
		_torba[k] = t
	var s: String = _torba[k].pop_back()
	_torba[k + "#son"] = s
	return s


static func selam(m: Musteri, h: float) -> String:
	var r := randf()
	if m.hergunku and r < .45:
		return sec("hep", HEP)
	if not Durum.gorulen.get("yeni", "").is_empty() and r < .8:
		var y: String = Durum.gorulen["yeni"]
		Durum.gorulen["yeni"] = ""
		if YENI.has(y):
			return sec("yeni_" + y, YENI[y])
	if r < .58:
		var eksik := []
		for u: String in Veri.URUN:
			if not Durum.urunler.has(u) and (Durum.bos_goz(u) >= 0 or r < .5):
				eksik.append(u)
				if eksik.size() >= 5:
					break
		if not eksik.is_empty():
			var ad: String = Veri.URUN[eksik[randi() % eksik.size()]]["ad"]
			var c := sec("keske", KESKE)
			return c % (ad if c.begins_with("%s") else ad.to_lower().replace("i̇", "i"))
	if m.tip["model"] != "turist":
		if h < 9.5 and r < .75:
			return sec("sabah", SABAH)
		if h > 18.5 and r < .75:
			return sec("aksam", AKSAM)
	return sec(m.tip["model"], SELAM[m.tip["model"]])
