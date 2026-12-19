class_name Diyalog
## Mahallelinin sözleri. Torbadan çeker: bir söz, diğerleri bitmeden tekrar gelmez.

static var _torba := {}

const SELAM := {
	"fatma": ["Kolay gelsin evladım.", "Hayırlı işler yavrum, deden görse gururlanırdı.", "Sabahın bereketi üstüne olsun.", "Torunlar geliyor, ev şenlenecek.", "Dizlerim tutmuyor ama ekmeği senden alırım.", "Dün akşam börek yaptım, sana da getireceğim.", "Halil Dede'nin tezgâhı gene açık, çok şükür.", "Ekmeğin kokusu sokağa kadar geliyor.", "Sen yorulma diye erken geldim yavrum.", "Komşulara hep seni söylüyorum.", "Dedene selamımı söyle, unutma."],
	"riza": ["Selamünaleyküm, nasıl işler?", "Deden de böyle çalışkandı.", "Mahallenin nabzı bu dükkânda atar.", "Kaldırımı belediyeye yazdım, yapacaklar.", "Bir çayını içerdim ama toplantı var.", "Halil Dede'yle bu tezgâhta çok dertleştik.", "Muhtarlıkta şeker bitmiş gene.", "Muhtarlığa bir kutu çay lazım, sen bilirsin.", "Bu sokağın en eski esnafı sizsiniz.", "Mahallede asayiş berkemal, çok şükür.", "Akşam derneğe uğra, çay ocağı açık."],
	"bekci": ["Mahalle sakin, bir sizin ışık yanıyor.", "Gece uzun, çay lazım bana.", "Kepengi iyi kilitle, ben de bakarım.", "Nöbet başlıyor, hadi hayırlısı.", "Köşedeki kedi gene kapında bekliyor.", "Bu saatte açık tek dükkân sensin.", "Soğuk bastırdı, sobayı yaktın mı?", "Sokak lambası gene yanmıyor, yazdım belediyeye.", "Bir simit bir çay, nöbetin yakıtı.", "Gece kuşları senden alışveriş yapar."],
	"mert": ["Abi acelem var, ders başlıyor.", "Selam abi, öğrenci usulü alışveriş.", "Vizeler bitti sonunda!", "Ev arkadaşım makarna yapacakmış, inanmadım.", "Burs yatınca hepsini ödeyeceğim abi.", "Kahvaltı mı? Cips kahvaltı sayılır bence.", "Abi en ucuzundan ver, ay sonu.", "Abi kantinden ucuzsun, kantinci duymasın.", "Ders çalışırken çekirdek şart abi.", "Yurtta herkes seni soruyor.", "Hocamız derste bakkal örneği verdi, seni anlattım."],
	"can": ["Amca bunlar kaç lira?", "Annem gönderdi, listeyi unuttum.", "Maçta üç gol attım!", "Paramı kumbaradan çıkardım.", "Sınıftakilere de alacağım.", "Amca sende taso var mı?", "Karnem çok iyi geldi!", "Amca bunlarla ne kadar şeker alırım?", "Bugün okulda resim yaptık, dükkânı çizdim.", "Babam 'bakkal amcaya selam söyle' dedi.", "Amca senin kedin var mı?"],
	"kiz": ["Bunu kendi paramla alıyorum!", "Kardeşime de bir tane aldım.", "Öğretmenim çok iyi okuyor dedi.", "Amca kediniz var mı?", "Doğum günüm yarın!", "Annem dışarıda bekliyor, çabuk olalım.", "Annem iki tane al dedi ama ben üç aldım.", "Bugün dişim sallanıyor, bak!", "Benim en sevdiğim dükkân burası.", "Amca bu çikolata pahalı mı?"],
	"ayse": ["Merhaba, kolay gelsin.", "Hayırlı işler!", "İşten çıktım, eve bir şey lazım mı diye uğradım.", "Dükkân gün geçtikçe güzelleşiyor.", "Arkadaşlar gelecek, eli boş olmaz.", "Tam kapanmadan yetiştim.", "Bugün hava ne güzel, değil mi?", "Eczaneden çıktım, ayaklarım koptu.", "Annem akşam yemeğine bekliyor, bir şey alayım.", "Dükkânın kokusu çocukluğumu hatırlatıyor.", "Hafta sonu misafir var, şimdiden bakayım."],
	"hasan": ["Hayırlı işler komşu.", "Evden liste verdiler gene.", "Usta adam ekmeksiz oturmaz sofraya.", "Bütün gün boya yaptım, belim koptu.", "Duvarların boya istiyorsa numaram sende.", "Hanım unutma dedi, unuttum gene.", "Fırçalar elimden düşmüyor, bir çay alayım.", "Bu duvarlar iyi tutmuş, ustasına selam.", "Hanım 'eli boş gelme' dedi, geldim.", "Bugün üç ev boyadım, ödül ayran."],
	"zeynep": ["İyi günler.", "Merhaba, bunları alacağım.", "Okuldan çıktım, kâğıt okuyacağım bütün gece.", "Fiyat etiketlerin çok düzenli, bravo.", "Veli toplantısı vardı, yorulmuşum.", "Misafir gelecek, son anda hatırladım.", "Öğrencilerim seni çok seviyor.", "Yarın sınav var, kâğıtlar beni bekliyor.", "Okul aile birliği toplantısı uzadı.", "Etiketlerin bile düzgün, belli öğretmen torunusun."],
	"kemal": ["Selam, kolay gelsin.", "Eyvallah usta.", "Taksi durağından geliyorum, çocuklara alacağım.", "Trafik felaketti, sorma.", "Akşam maç var, hazırlıksız olmaz.", "Bir solukta alıp çıkayım.", "Siftah benden olsun mu?", "Durakta sıra bende, çabuk olayım.", "Müşteri havalimanına gidecek, yolda yemek lazım.", "Taksi sallanıyor, ayranı iyi kapat.", "Gece vardiyası, çay termosu doldu mu?"],
	"nine": ["Gözlüğüm yanımda, etiketleri okuyorum artık.", "Sen Halil'in torunusun, bildim.", "Ağır ağır gelirim, acelem yok yavrum.", "Gençken bu dükkândan akide şekeri alırdım.", "Eskiden bakkalda her şey tartıyla satılırdı.", "Komşunun torunu evleniyormuş, duydun mu?", "Bacaklarım ağrıyor ama sana gelmeden olmaz.", "Eskiden bu raflar tahta sandıktı.", "Torunum seni sordu, çok beğenmiş.", "Yavrum fiyatları yüksek sesle söyle, duymuyorum."],
	"ismail": ["Selamünaleyküm evlat.", "Deden benim kırk yıllık dostumdu.", "Camiden çıktım, ekmeği alıp gideyim.", "Halil bu tezgâhı kendi eliyle yaptı.", "Allah bereket versin.", "Yaşlılık işte, her gün aynı yol.", "Namazdan çıktım, ekmek almadan olmaz.", "Halil'le bu köşede kırk yıl çay içtik.", "Torunlar gelecek, şeker alayım.", "Allah işini rast getirsin evlat."],
	"selin": ["Selam! Kütüphaneden kaçtım.", "Bir kahve molası, hemen döneceğim.", "Kartla oluyor mu, nakit taşımıyorum.", "Proje teslimi gece yarısı, enerji lazım.", "Yurtta herkes bana sipariş verdi.", "Dükkânın fotoğrafını çektim, çok tatlı.", "Kampüste kahve çok pahalı, burası kurtarıcı.", "Bugün sunumum var, şans dile!", "Arkadaşlarımı da getireceğim.", "Bir enerji lazım ama sağlıklısından."],
	"derya": ["Merhaba, biraz acelem var.", "Toplantıya beş dakikam var.", "Hızlı olabilir miyiz?", "Telefonum susmuyor, kusura bakmayın.", "Ofise bir şeyler alacağım.", "Adliyeden geliyorum, uzun gündü.", "Bugün üç duruşma vardı, kafam dolu.", "Kartımı unuttum sandım, buldum neyse ki.", "Hızlı olduğun için buraya geliyorum.", "Akşam yemeğine bir şey yetiştireyim."],
	"burak": ["Antrenmandan çıktım, açım.", "Selam hocam!", "Bugün on kilometre koştum.", "Protein var mı diye soracaktım da neyse.", "Akşama halı saha var, gelir misin?", "Su, bol bol su lazım.", "Halı saha bu akşam, takım su istiyor.", "Bugün kas günü, yorgunum.", "Sporcu beslenmesi: muz, su, bir de çikolata.", "Maçta gol attım, kutlama zamanı."],
	"cemal": ["Ooo, dükkân açılmış, maşallah.", "Emekli maaşı yattı, uğrayayım dedim.", "Kahvede seni konuştuk, iyi gidiyorsun.", "Doktor şeker yeme dedi ama…", "Tavla oynar mısın sen?", "Hanım görmeden şu bisküviyi alayım.", "Emekli olunca zaman bitmiyor evlat.", "Kahvede seni konuşuyoruz, hep iyi şeyler.", "Hanım listeyi verdi, gözlüğü unuttum.", "Gençken ben de esnaftım, bilirim bu işi."],
	"osman": ["Komşu, kasada bozuk para var mı?", "Bizim dükkândan da beklerim.", "Esnaf esnaftan alacak, kural bu.", "Bugün et geldi, ondan geciktim.", "Çırak kaçtı, tek kaldım gene.", "Hayırlı işler komşum.", "Komşu, bugün işler nasıl?", "Esnaf dayanışması, senden alırım.", "Dükkânı çırağa bıraktım, beş dakika.", "Zincire inat, mahalle esnafı ayakta."],
	"turist": ["Hello! Merhaba!", "Very nice shop! Çok güzel!", "Bu ne demek, 'bakkal'?", "Turkish tea, please? Çay!", "Teşekkur… teşekkür ederim!", "Wow, real neighbourhood shop!", "Bugün… güneş… çok güzel!", "Simit! I love simit!", "Teşekkürler, arkadaşım!", "Bakkal is my favourite Turkish word."],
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


## Halil Market'e taşınınca bakkala özgü sözlerin yerine bunlar söylenir
const MARKET := {
	"tesekkur": ["Teşekkürler, hayırlı işler!", "Sağ ol, bereketli olsun.", "Eline sağlık!", "Yine gelirim.", "Allah kazancını artırsın.", "Market çok yakışmış size.", "Hızlıymışsın, bravo!", "Komşulara da söyleyeceğim.", "Halil Market'e bayıldım.", "Her şeyi tek yerde buldum, sağ ol."],
	"pahali": ["%s pahalanmış biraz.", "%s pazarda daha ucuzdu ama neyse.", "Bu %s fiyatı ne böyle?", "%s geçen hafta daha ucuzdu sanki."],
	"dedikodu": ["Osman Abi eski bakkalı güzel çeviriyor, uğradım.", "Muhtar yine kaldırım derdinde.", "Eczacı kızın nişanı varmış.", "Köşedeki kedi markete taşınmış galiba!", "Mahallede herkes Halil Market'i konuşuyor.", "Yan sokağa bir fırın açılıyormuş."],
	"sabah": ["Günaydın! Erkencisin.", "Günaydın, ekmek sıcak mı?", "Hayırlı sabahlar.", "Sabah sabah market pırıl pırıl."],
	"aksam": ["İyi akşamlar, kapatmadan yetiştim.", "Akşam sofrasına eksik kalmasın.", "Bütün gün ayaktaydım, sen de öylesin.", "İyi akşamlar, kasalar hâlâ kalabalık."],
	"hep": ["Her zamankinden aldım, bilirsin.", "Market büyüdü ama ben aynı şeyi alırım.", "Aynı saat, aynı sipariş.", "Koridorlar değişti ama yerimi buldum."],
	"veresiye": ["Bunu deftere yazsan olur mu?", "Cüzdanı evde unutmuşum, yazar mısın?", "Ay başında öderim, deftere yaz.", "Market oldunuz ama defter duruyor, değil mi?", "Maaş yatınca getiririm, olur mu?"],
	"ver_ok": ["Allah razı olsun, unutmam.", "Sağ ol, ay başı gelmeden getiririm.", "Büyüdünüz ama değişmediniz, eksik olma."],
	"dede": ["Bu kadar kasa! Benim zamanımda bir tezgâh vardı.", "Müşteriye önce selam, sonra hesap. Burada da öyle.", "Raflar dolu, yüzüm güldü evlat.", "Osman eski dükkâna iyi bakıyor, merak etme.", "Halil Market… adımı yaşattın evlat.", "Çırakların hızlı, ama sen başlarında ol."],
	"ayse": ["Merhaba, kolay gelsin.", "Hayırlı işler!", "İşten çıktım, haftalık alışverişi burada yapıyorum.", "Market ne güzel olmuş!", "Sepeti doldurdum, kasaya geliyorum."],
	"hasan": ["Hayırlı işler komşu.", "Evden liste verdiler gene.", "Bu kadar rafı kim dizdi, helal olsun.", "Bütün gün boya yaptım, belim koptu.", "Market büyüdü, duvar boyası lazımsa numaram sende."],
	"zeynep": ["İyi günler.", "Merhaba, bunları alacağım.", "Kırtasiye reyonu çok işime yaradı.", "Etiketler hâlâ çok düzenli, bravo.", "Veli toplantısı vardı, yoruldum."],
	"kemal": ["Selam, kolay gelsin.", "Eyvallah usta.", "Taksi durağından geliyorum, çocuklara alacağım.", "Otoparkı da yapsanız tam olur.", "Akşam maç var, hazırlıksız olmaz."],
	"selin": ["Selam! Kütüphaneden kaçtım.", "Bir kahve molası, hemen döneceğim.", "Kahve reyonu efsane olmuş.", "Kartla oluyor, değil mi?", "Proje teslimi gece, atıştırmalık şart."],
	"derya": ["Merhaba, biraz acelem var.", "Toplantıya beş dakikam var.", "Kasa çok olunca hızlı oluyor, sağ olun.", "Telefonum susmuyor, kusura bakmayın.", "Ofise atıştırmalık alıyorum."],
	"burak": ["Antrenmandan çıktım, açım.", "Selam hocam!", "Bugün on kilometre koştum.", "Bir protein reyonu da açsanız…", "Akşama hazırlık yapıyorum."],
	"fatma": ["Kolay gelsin evladım.", "Deden görse gururlanırdı, koca market!", "Sabahın bereketi üstüne olsun.", "Torunlar geliyor, ev şenlenecek.", "Arabayı ben iteyim, dizlerim tutmuyor ama.", "Komşulara hep seni söylüyorum."],
	"riza": ["Selamünaleyküm, nasıl işler?", "Mahallenin en büyük marketi oldu burası.", "Kaldırımı belediyeye yazdım, yapacaklar.", "Muhtarlığa bir kutu çay lazım.", "Mahallede asayiş berkemal, çok şükür."],
	"bekci": ["Mahalle sakin, bir sizin ışıklar yanıyor.", "Gece uzun, çay lazım bana.", "Kepengi iyi kilitle, ben de bakarım.", "Bu kadar camı ben nasıl kollayayım?", "Bir simit bir çay, nöbetin yakıtı."],
	"mert": ["Abi acelem var, ders başlıyor.", "Selam abi, öğrenci usulü alışveriş.", "Vizeler bitti sonunda!", "Abi en ucuzundan ver, ay sonu.", "Noodle reyonu kurtardı bizi abi."],
	"can": ["Amca bunlar kaç lira?", "Annem gönderdi, listeyi unuttum.", "Maçta üç gol attım!", "Amca market arabasını ben iteyim mi?", "Amca kedin markete de geldi mi?"],
	"kiz": ["Bunu kendi paramla alıyorum!", "Kardeşime de bir tane aldım.", "Annem arabayla bekliyor, çabuk olalım.", "Doğum günüm yarın!", "Benim en sevdiğim market burası."],
	"nine": ["Gözlüğüm yanımda, etiketleri okuyorum artık.", "Sen Halil'in torunusun, bildim.", "Bu kocaman markette kayboldum yavrum.", "Eskiden bakkalda her şey tartıyla satılırdı.", "Yavrum fiyatları yüksek sesle söyle, duymuyorum."],
	"ismail": ["Selamünaleyküm evlat.", "Deden benim kırk yıllık dostumdu, gurur duyardı.", "Camiden çıktım, ekmeği alıp gideyim.", "Allah bereket versin, ne büyük yer.", "Allah işini rast getirsin evlat."],
	"cemal": ["Ooo, market açılmış, maşallah.", "Emekli maaşı yattı, uğrayayım dedim.", "Kahvede seni konuştuk, iyi gidiyorsun.", "Hanım görmeden şu bisküviyi alayım.", "Gençken ben de esnaftım, bu kadarını görmedim."],
	"osman": ["Komşu, eski dükkân emin ellerde, merak etme.", "Esnaf esnaftan alır, kural bu.", "Bakkalda bugün ekmek erken bitti, buraya geldim.", "Hayırlı işler patron!", "Dededen kalan tezgâhı her sabah siliyorum."],
	"turist": ["Hello! Merhaba!", "Very big market! Çok büyük!", "Turkish tea, please? Çay!", "Teşekkür ederim!", "Simit! I love simit!"],
}


static func sec(k: String, l: Array) -> String:
	if Durum.mekan == "market" and MARKET.has(k):
		l = MARKET[k]
		k = "m_" + k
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
	if m.ozel == "mudur":
		var mk := Hikaye.ark_soz("mudur")
		if mk != "":
			m.main.olay.son_mudur = mk
			return mk
		return m.main.olay.mudur_sozu()
	if m.ozel_soz != "":
		return m.ozel_soz
	# müdavimin kendi hikâyesinden yeni bir gelişme varsa önce onu anlatır
	if m.hergunku or Hikaye.ARK.has(m.tip["model"]):
		var ak := Hikaye.ark_soz(m.tip["model"])
		if ak != "":
			return ak
	var o: Olay = m.main.olay
	if o.kesinti_var() and r < (.7 if not Durum.var_mi("jenerator") else .35):
		return sec("jen", JENERATOR) if Durum.var_mi("jenerator") else sec("elektrik", ELEKTRIK)
	if o.bugun == "bayram" and m.tip.get("cocuk", false):
		return sec("bayram", BAYRAM)
	for u: String in m.sepet:
		if Durum.fiyat_yuzde(u) >= 115 and r < .5:
			return sec("pahali", PAHALI) % Veri.URUN[u]["ad"]
	var yr := o.yarin()
	if not yr.is_empty() and YARIN.has(yr["id"]) and h > 14.0 and r < .3:
		return sec("yarin_" + yr["id"], YARIN[yr["id"]])
	if o.zincir_acik() and r < .16:
		return sec("dz_iyi", DEDIKODU_ZINCIR_IYI) if Durum.pay >= 50 else sec("dz_kotu", DEDIKODU_ZINCIR_KOTU)
	if r > .9:
		return sec("dedikodu", DEDIKODU)
	r = randf()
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
			if (Veri.URUN[u].get("mekan", "") == "market" and Durum.mekan != "market") or Veri.URUN[u].get("ozel", false):
				continue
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

const MUDUR_ILK := ["Kerem, Ucuz Zincir'in müdürü. Komşuyuz artık, hayırlı olsun… size.", "Bu tozlu raflarla mı rekabet edeceksiniz? Neyse, kolay gelsin."]
const MUDUR_ONDE := ["Müşteriniz artmış… şanstır, geçer.", "Genel müdürlük sizi soruyor, rahatsız oldular.", "Bu veresiye işi ne kadar sürer acaba?", "Fiyatlarınız fena değil, kimden alıyorsunuz?", "Bizim kasada kuyruk yok, sizde de yokmuş. İlginç."]
const MUDUR_GERIDE := ["Bizde kasiyer üç saniyede okutuyor, sizde?", "Hâlâ veresiye mi? Yıl 2026, kardeşim.", "Bizim kampanyayı gördünüz mü? Yarı fiyatına!", "Bu dükkân müze olur, müze.", "Mahalleli artık bize alıştı, üzülmeyin."]
const MUDUR_ESIT := ["Çekişmeli gidiyor, değil mi?", "Bir gün bize satarsınız bu dükkânı, görürsünüz.", "Rekabet iyidir… bizim için.", "Şu ekmekten bir tane alayım, bizimki bitti."]
const DEDE := ["Tezgâh hâlâ sağlam, bilerek yaptırmıştım.", "Müşteriye önce selam, sonra hesap.", "Bak şu rafa, benim zamanımda burası boştu.", "Çayın demi iyi olmuş evlat.", "Karşıdaki zincir mi? Bizim gibi gönül satamazlar.", "Defter tutmak güven işidir, unutma.", "Fatma'nın annesi de buradan alırdı ekmeği.", "Hesabı doğru tut, gerisi gelir.", "Yorulmadın ya? Ben otuz yıl ayakta durdum burada."]
const DOSTLAR := ["Halil Abi! Ne zamandır görmedim seni!", "Ooo Halil Usta, dükkâna döndün mü yoksa?", "Halil Abi, torunun maşallah, aslan gibi çalışıyor."]
const DEDE_USTA := ["Bugün seni izledim evlat. Artık sen de bir usta bakkalsın.", "Elin hızlı, hesabın doğru. Gururlandım."]
const DEDE_TEKRAR := ["Bugün biraz telaşlıydın, olsun. Yine gelirim, bakarız.", "Acele işe şeytan karışır. Bir dahakine daha dikkatli ol."]
const DEDIKODU_ZINCIR_IYI := ["Karşıdaki zincirin ekmeği bayatmış, duydun mu?", "Zincirde kasiyer kimseyi tanımıyor, sen öyle değilsin.", "Komşular hep seni konuşuyor, iyi şeyler.", "Zincirin müdürü sinirli sinirli dolaşıyor."]
const DEDIKODU_ZINCIR_KOTU := ["Zincirin indirimleri çok cazip, ne yalan söyleyeyim.", "Herkes karşıya gidiyor, sen de bir şeyler yap.", "Zincir bütün mahalleye broşür attı.", "Senin fiyatlar biraz yüksek geldi bana."]
const DEDIKODU := ["Hasan Usta'nın oğlu askerden döndü.", "Muhtar yine kaldırım derdinde.", "Eczacı kızın nişanı varmış.", "Köşedeki kedi doğurmuş, beş yavru!", "Bekçi Hamdi emekli oluyormuş diyorlar.", "Fatma Teyze'nin torunu evlenecekmiş, düğünü büyük olacak.", "Okulun önüne kasis yapacaklarmış."]
const YARIN := {
	"mac": ["Yarın akşam derbi var, çekirdeği bol tut!", "Yarın maç var, mahalle sende toplanır."],
	"zabita": ["Zabıta yarın denetime çıkacakmış.", "Belediye yarın dükkânları gezecek diyorlar."],
	"bayram": ["Bayram yaklaştı, şekerler hazır mı?", "Yarın bayram, çocuklar harçlıkla gelir."],
	"elektrik": ["Yarın elektrik kesilecekmiş, duydun mu?"],
	"kar": ["Hava kar kokuyor, yarın yollar kapanabilir."],
	"zam": ["Toptancıda zam söylentisi var."],
	"dugun": ["Düğün hazırlıkları başladı, büyük sipariş gelecek."],
	"dede": ["Halil Dede yarın uğrayacakmış!"],
}
const ELEKTRIK := ["Yine mi elektrik yok! Belediye ne iş yapar?", "Bu kesintiler bitmeyecek mi, kaçıncı oldu bu ay?", "Muhtara söyledim, o da belediyeye yazmış. Sonuç yok.", "Evde de yok, burada da yok. Pes yani.", "Dolaptaki şeyler bozulmasın da…", "Kartım geçmez şimdi, nakit vereyim bari.", "Belediye başkanı bir gün buradan geçse anlar!"]
const JENERATOR := ["Mahallede ışık yok, sende var. Helal olsun!", "Jeneratör almışsın, akıllıca.", "Her yer karanlık, bir tek senin dükkân aydınlık."]
const BAYRAM := ["Bayramınız mübarek olsun!", "İyi bayramlar amca!", "Harçlığımı aldım, şeker alacağım!"]
const PAHALI := ["%s pahalanmış biraz.", "%s karşıda daha ucuz ama neyse.", "Bu %s fiyatı ne böyle?"]
const ZABITA_IYI := "Raflar dolu, dükkân temiz. Tebrikler, böyle devam."
const ZABITA_KOTU := "Boş raflar var, etiketsiz gözler var. Ceza yazmak zorundayım."
const ZABITA_FIYAT := "Bu fiyatlar fahiş! Tutanak tutuyorum, cezası kesilecek."
const ZABITA_SELAM := "Belediye zabıtası. Raflara ve etiket fiyatlarına bakacağım."
