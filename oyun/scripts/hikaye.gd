class_name Hikaye
## 30 günlük hikâye: müdavimlerin kendi küçük hikâyeleri, akşam sahneleri, seçimler ve final.

## Müdavimin günü gelince bir kez söylediği hikâye cümleleri: [gün, söz]
static var ARK := {
	"bekci": [
		[1, "Otuz gün kaldı evlat, sonra emekliyim. Son nöbetlerim senin ışığınla geçecek."],
		[6, "Yirmi beş nöbet daha. Hanım şimdiden bahçe planı yapıyor."],
		[11, "Dün gece zincirin önünde iki kamyon bekledi sabaha kadar. Hayırdır inşallah."],
		[16, "On beş gün kaldı. Senin dedenle bu köşede kaç kış geçirdik, bilemezsin."],
		[21, "Dokuz nöbet kaldı. Yerime gelecek çocuk iyi, sana emanet."],
		[27, "Üç gece kaldı. Düdüğümü sana bırakacağım, hatıra olsun."],
		[29, "Bu gece son nöbetim evlat. Işığını hiç söndürme bu mahallenin."],
	],
	"fatma": [
		[2, "Torunum Elif nişanlandı, düğün bu ayın sonunda! Her şeyi senden alacağım."],
		[8, "Düğün davetiyelerini bastırdık. Seninkini de getireceğim."],
		[14, "Gelinlik provasına gittik, ağladım yavrum, ağladım."],
		[19, "Düğün yemeğini mahalle kadınları yapacak, malzemeyi senden alacağız."],
		[25, "Üç gün kaldı! Listeyi hazırlıyorum, sakın raflar boş kalmasın."],
		[29, "Elif'in düğünü çok güzel geçti, herkes senin şekerlemelerini sordu."],
	],
	"riza": [
		[4, "Bu ay muhtarlık seçimi var. Yeniden adayım, mahalle bilir beni."],
		[10, "Kaldırım işi tamam, belediye söz verdi. Seçimden önce yapacaklar."],
		[16, "Karşı aday da iyi çocuk ama tecrübe başka. Sen ne dersin?"],
		[23, "Seçime üç gün var. Yorgunum ama mahalle için değer."],
		[26, "Seçim bitti! Mahalle yine bana güvendi. Bir çay ısmarlarım sana."],
	],
	"mert": [
		[2, "Abi finaller başladı, haftaya kadar cips ve çaydan başka bir şey yemem."],
		[7, "İlk sınav fena geçmedi abi. Burs da yattı, bugün bütün borcumu kapatıyorum."],
		[13, "Ev arkadaşım taşındı, kira tek başıma kaldı. Ay sonu zor."],
		[19, "Abi staj buldum! Karşıdaki zincirin merkezinde değil merak etme."],
		[27, "Finaller bitti, hepsini geçtim! Bu dükkânın çayı sayesinde."],
	],
	"selin": [
		[3, "Bitirme projem bu ay teslim. Uyku yok, kahve çok."],
		[9, "Projede dükkânları anlatıyorum: mahalle bakkalı ve zincir market. Seni yazabilir miyim?"],
		[15, "Hocam projeme bayıldı, en çok senin dükkânın fotoğrafını beğendi."],
		[22, "Teslim ettim! Yarın mezuniyet töreni, gel istersen."],
		[28, "Mezun oldum! İlk maaşımla senden alışveriş yapacağım."],
	],
	"derya": [
		[3, "Adliyede büyük bir dava başladı, bu ay hep geç çıkacağım."],
		[10, "Duruşma ertelendi, bir hafta daha koşturma."],
		[18, "Dava bitti, kazandık! İlk defa erken çıktım, inanabiliyor musun?"],
		[24, "İzne çıkıyorum, önce buraya uğrayayım dedim."],
	],
	"kemal": [
		[2, "Hanım hamile, bu ay doğum var. Taksiyi gece de çalıştırıyorum."],
		[9, "Bebek odasını boyadık, pembe! Kız olacak."],
		[15, "Doktor her an olabilir dedi, telefonum hep açık."],
		[20, "Kızımın adını Halime koyduk, ninesinin adı. Lokumlar benden!"],
		[26, "Halime ilk defa güldü bana. Taksiye fotoğrafını astım."],
	],
	"cemal": [
		[2, "Kahvede seni konuşuyoruz: 'Halil'in torunu zincire kafa tutuyor' diye."],
		[9, "Cüzdanımı bir yerde düşürdüm, emekli kartım içindeydi. Gören olursa…"],
		[17, "Doktor şekeri bırak dedi. Bisküvi yerine artık meyve alacağım. Belki."],
		[24, "Kahvedeki tavla turnuvasını kazandım! Ödülüm sana gelsin, bir çay ısmarla kendine."],
	],
	"osman": [
		[4, "Zincir kasap reyonu açmış, bizim dükkân da boşaldı komşu."],
		[11, "Esnaf olarak birlik olmalıyız. Ben müşteriye seni, sen beni söyle."],
		[18, "Müşterilerim geri geliyor! Zincirin eti iyi değilmiş, herkes anladı."],
		[25, "Kerem Bey bana da uğradı, adam yorgun. Merkez sıkıştırıyormuş."],
	],
	"turist": [
		[3, "Merhaba! Ben Hans. Türkçe öğreniyorum. Çay… lütfen?"],
		[8, "Günaydın! Bugün… güzel… hava! Doğru mu?"],
		[14, "Ben Almanya'dan geldim. Bu mahalle çok… sıcak. Kalbim sıcak."],
		[21, "Arkadaşlarım sordu: 'Nerede alışveriş?' Ben dedim: Halil'in dükkânı!"],
		[28, "Yarın ülkeme dönüyorum. Teşekkür ederim, bu dükkân benim mahallem oldu."],
	],
	"nine": [
		[5, "Halil gençken çok yakışıklıydı, bilir misin? Bu tezgâhta tanıştık biz, yarım kilo şekerle."],
		[13, "Deden bana her bayram akide şekeri ayırırdı. Sen de ayırır mısın?"],
		[22, "Bayramlık şekerimi aldım, deden gibi yaptın, sağ ol yavrum."],
	],
	"ismail": [
		[6, "Halil'le askerde tanıştık. Bu dükkânı açarken ben de taşıdım tuğlaları."],
		[17, "Deden bugünlerde iyi değil diyorlar, dizleri tutmuyor. Ama yirminci gün gelecekmiş, biliyorum."],
		[26, "Halil seninle çok gururlanıyor. Bana hep seni anlatıyor."],
	],
	"hasan": [
		[5, "Şantiyede iş azaldı komşu. Zincirin inşaatında çalıştım, o da bitti."],
		[16, "İki haftadır evdeyim, eşim terzilik yapıyor sağ olsun."],
		[23, "Yeni bir inşaatta iş buldum! Ustabaşıyım hem de."],
	],
	"burak": [
		[4, "Mahalle halı saha turnuvası başlıyor, takımımız 'Bakkal Spor'! Adını sen koydun sayılır."],
		[12, "Çeyrek finale kaldık! Bütün takıma su sende."],
		[19, "Finaldeyiz! Gel de izle, dükkânı bir saatliğine çırağa bırak."],
		[23, "Şampiyon olduk! Kupayı vitrinine koyabilir miyiz?"],
	],
	"zeynep": [
		[6, "Sınıfa 'mahallemizin esnafı' ödevi verdim. Çocuklar seni anlatacak."],
		[15, "Öğrencilerim dükkânının resmini yapmış, bak bu en güzeli."],
		[24, "Okul gezisinde çocukları buraya getirebilir miyim? Bakkal nedir görsünler."],
	],
	"ayse": [
		[3, "Yeni işe başladım, mahallenin ilk eczanesinde kalfayım!"],
		[12, "Eczane çok yoğun, akşam ilk iş buraya uğruyorum."],
		[21, "Patron kalıcı oldum dedi! Kutlama için tatlı almaya geldim."],
	],
	"can": [
		[3, "Amca, karşıdaki büyük market kocaman ama orada kimse bana 'aslanım' demiyor."],
		[12, "Takımda kaptan oldum! Annem 'bakkal amcaya söyle' dedi."],
		[24, "Karnem geldi, hepsi pekiyi! Bir çikolata hak ettim, değil mi?"],
	],
	"kiz": [
		[5, "Kumbaramda para biriktiriyorum, bisiklet alacağım!"],
		[14, "Kumbaram yarıya geldi! Ama çikolata yemeyi de bırakamadım."],
		[25, "Bisikletimi aldım! Sana göstermeye geldim, kapının önünde."],
	],
}
## Müdürün günlere göre değişen sözleri
static var MUDUR_ARK := [
	[3, "Kerem, Ucuz Zincir'in müdürü. Komşuyuz artık. Size bol şans… ihtiyacınız olacak."],
	[10, "İndirim haftamızı gördünüz mü? Merkez 'mahalle bakkalını bitirin' dedi. Kişisel değil."],
	[16, "Zabıtayı biz çağırmadık, yemin ederim. Ama size gelmesi bizim işimize geldi, saklamayayım."],
	[19, "Genel müdür bu şubenin rakamlarını beğenmiyor. Sizin yüzünüzden… bravo."],
	[23, "Sizinle o akşam konuşmak iyi geldi. Merkeze bir rapor yazdım, göreceğiz."],
	[27, "Merkez bu şubeyi kapatmayı konuşuyor. Bunu size söylememem lazımdı."],
]

## Akşam sahneleri: kepenk inince. "secim" varsa son sayfada karar verilir.
static var AKSAM := {
	1: {"sayfa": [["Dededen telefon", "Telefonda Halil Dede'nin sesi titriyordu: \"İlk günün nasıldı evlat? Tezgâh seni sevdi mi?\"\n\nOna müşterileri, rafları, çayı anlattın. Uzun uzun güldü. \"Otuz gün sonra gelip bakacağım, ona göre\" dedi.", "dede"]]},
	3: {"sayfa": [["Karşıda ışıklar", "Kepengi indirirken karşı köşe gündüz gibi aydınlıktı. Ucuz Zincir'in kocaman tabelası mahalleyi maviye boyamıştı.\n\nBekçi Hamdi yanına geldi: \"Işık çok, ama sıcaklık yok orada. Sen merak etme.\"", "bekci"]]},
	4: {"sayfa": [["Kapıdaki misafir", "Bekçi Hamdi kapının önündeki beyaz kediyi gösterdi: \"Üç gündür burada yatıyor. Deden ona mama koyardı, Pamuk derdi. Bu da Pamuk'un yavrusu olmalı.\"", "bekci"]], "secim": "kedi"},
	8: {"sayfa": [["Rafın dibinde", "Gün sonu temizliğinde rafın dibinde eski, deri bir cüzdan buldun. İçinde 600 TL ve Cemal Amca'nın emekli kartı var.", "cemal"]], "secim": "cuzdan"},
	10: {"sayfa": [["Bir bölüm bitti", "On gün geçti. Raflar doldu, mahalle seni tanıdı. Ama karşıdaki zincir de boş durmuyor: merkezden yeni kampanyalar geliyormuş.\n\nHalil Dede telefonda sadece şunu dedi: \"Asıl sınav şimdi başlıyor evlat.\"", "dede"]]},
	11: {"sayfa": [["Hasan Usta", "Boyacı Hasan Usta kepenk inerken geldi, gözlerini kaçırarak: \"Komşu, şantiyede iş bitti. Deftere yazdırdığım borcu bir süre ödeyemeyeceğim. Utanıyorum ama söylemem lazımdı.\"", "hasan"]], "secim": "hasan"},
	14: {"sayfa": [["Seçim afişi", "Muhtar Rıza Bey elinde rulo bir afişle geldi: \"Seçime giriyorum, bu afişi camına asar mısın? Bütün mahalle önünden geçiyor.\"\n\nKarşı aday da senin müdavimlerinden biri.", "riza"]], "secim": "afis"},
	15: {"sayfa": [["Kim şikâyet etti?", "Zabıta gittikten sonra Osman Abi fısıldadı: \"Şikâyet belediyeye karşıdan gitmiş diyorlar. Kendi gözümle görmedim ama…\"\n\nKarşıya baktın. Kerem Bey camın arkasında telefonla konuşuyordu.", "osman"]]},
	18: {"sayfa": [["Müjdeli haber", "Taksici Kemal kapıdan koşarak girdi: \"Kızım oldu! Halime! Mahalleye lokum dağıtıyorum!\"", "kemal"]], "secim": "kemal"},
	20: {"sayfa": [["Dedenin bakışı", "Halil Dede gün boyu taburesinde oturdu, kimseye bir şey demeden seni izledi. Giderken bastonunu tezgâha dayadı, elini omzuna koydu.\n\n\"Bu dükkân artık seni tanıyor evlat.\"", "dede"]]},
	21: {"sayfa": [["Kerem Bey", "Kepengi indirirken karşıdan Kerem Bey geldi. Kravatını gevşetmiş, yüzü solgundu.\n\n\"Merkez beni sıkıştırıyor. Rakamlar tutmuyor. Bir çay içebilir miyim? Kimseyle konuşamıyorum.\"", "mudur"]], "secim": "kerem"},
	25: {"sayfa": [["Karşıdan bir teklif", "Kerem Bey bu sefer elinde bir listeyle geldi: \"Depoda tarihi yaklaşan kolilerimiz var. Merkez imha edin diyor, yazık. Yarı fiyatına senin olsun mu?\"", "mudur"]], "secim": "stok"},
	29: {"sayfa": [["Son nöbet", "Bekçi Hamdi son nöbetinde kapına uğradı. Düdüğünü tezgâha bıraktı.\n\n\"Otuz yıl bu sokakları korudum. Senin dükkânın ışığı yanınca içim rahat ederdi. Yarın büyük gün, biliyorum. Hayırlısı olsun evlat.\"", "bekci"]]},
}


## Hikâye cümlesi: günü gelmiş, henüz söylenmemiş en yeni cümle
static func ark_soz(model: String) -> String:
	var l: Array = MUDUR_ARK if model == "mudur" else ARK.get(model, [])
	if l.is_empty() or Durum.hikaye_bitti or Durum.mekan == "market":
		return ""
	var son := int(Durum.olay.get("ark_" + model, 0))
	var bul := ""
	var gun := son
	for x: Array in l:
		if int(x[0]) <= Durum.gun and int(x[0]) > son:
			bul = x[1]
			gun = int(x[0])
	if bul != "":
		Durum.olay["ark_" + model] = gun
		# seçimlere göre değişen cümleler
		if model == "cemal" and gun == 9 and Durum.olay.get("cuzdan", "") == "verdi":
			bul = Dil.t("Cüzdanımı sen bulmuşsun! Emekli kartım, torunumun fotoğrafı… Allah razı olsun evlat.")
		elif model == "cemal" and gun == 9 and Durum.olay.get("cuzdan", "") == "aldi":
			bul = Dil.t("Cüzdanımı düşürdüm, içinde emekli kartım vardı. Kimse görmemiş… Neyse.")
		elif model == "hasan" and gun == 23 and Durum.olay.get("hasan", "") == "sildi":
			bul = Dil.t("Yeni işe başladım komşu! O borcu silmeni unutmadım, bir gün ödeşeceğiz.")
		elif model == "riza" and gun == 26 and Durum.olay.get("afis", "") == "asti":
			bul = Dil.t("Seçimi kazandım! Afişim senin camındaydı, çok kişi oradan gördü. Sağ ol.")
	return bul


## Akşam sahnesi bugün gösterilecek mi?
static func aksam(g: int) -> Dictionary:
	if Durum.hikaye_bitti or Durum.mekan == "market" or not AKSAM.has(g) or int(Durum.olay.get("aksam", 0)) >= g:
		return {}
	if g == 25 and int(Durum.olay.get("kerem", 0)) < 0:
		return {}
	return AKSAM[g]


## Seçim düğmeleri: [etiket, sonuç yazısı, iş]
static func secenekler(id: String, main: Node) -> Array:
	match id:
		"kedi":
			return [[Dil.t("Mama kabı koy"), Dil.t("Pamuk'un yavrusu artık dükkânın kedisi. Çocuklar bayılacak."), func() -> void:
					Durum.olay["kedi"] = true
					Durum.itibar = mini(100, Durum.itibar + 2)
					main.dukkan.esya_kur()],
				[Dil.t("Bekçiye bırak"), Dil.t("Bekçi Hamdi kediyi kulübesine götürdü."), func() -> void: pass]]
		"cuzdan":
			return [[Dil.t("Yarın Cemal Amca'ya ver"), Dil.t("Cemal Amca'nın yüzündeki sevinci görmeye değecek."), func() -> void:
					Durum.olay["cuzdan"] = "verdi"
					Durum.itibar = mini(100, Durum.itibar + 5)],
				[Dil.t("Muhtarlığa teslim et"), Dil.t("Muhtar Rıza Bey cüzdanı sahibine ulaştıracak."), func() -> void:
					Durum.olay["cuzdan"] = "muhtar"
					Durum.itibar = mini(100, Durum.itibar + 3)],
				[Dil.t("Kimse görmedi…"), Dil.t("600 TL kasaya girdi. Ama içinde bir şey burkuldu."), func() -> void:
					Durum.olay["cuzdan"] = "aldi"
					Durum.para += 60000
					Durum.itibar = maxi(0, Durum.itibar - 6)]]
		"hasan":
			return [[Dil.t("Borcunu sil"), Dil.t("Hasan Usta'nın gözleri doldu. Bu iyiliği mahalle unutmaz."), func() -> void:
					Durum.olay["hasan"] = "sildi"
					for ad: String in Durum.defter.keys():
						if Dil.t("Hasan") in ad:
							Durum.defter.erase(ad)
					Durum.itibar = mini(100, Durum.itibar + 6)],
				[Dil.t("İş bulunca ödersin"), Dil.t("Hasan Usta teşekkür etti: \"Söz, ilk maaşımda.\""), func() -> void:
					Durum.olay["hasan"] = "bekle"
					Durum.itibar = mini(100, Durum.itibar + 2)]]
		"afis":
			return [[Dil.t("Afişi as"), Dil.t("Rıza Bey'in afişi vitrinde. Taraftarları sana daha çok gelecek."), func() -> void:
					Durum.olay["afis"] = "asti"
					Durum.pay = mini(95, Durum.pay + 3)
					Durum.itibar = maxi(0, Durum.itibar - 1)],
				[Dil.t("Dükkân herkesin, asmam"), Dil.t("Rıza Bey biraz bozuldu ama anladı: \"Haklısın, deden de öyleydi.\""), func() -> void:
					Durum.olay["afis"] = "asmadi"
					Durum.itibar = mini(100, Durum.itibar + 2)]]
		"kemal":
			return [[Dil.t("Bebeğe hediye gönder (200 TL)"), Dil.t("Kemal hediyeyi görünce sarıldı: \"Halime'nin ilk hediyesi senden!\""), func() -> void:
					Durum.para -= 20000
					Durum.itibar = mini(100, Durum.itibar + 3)
					Durum.pay = mini(95, Durum.pay + 1)],
				[Dil.t("Tebrik et"), Dil.t("Kemal elini sıktı, bir avuç lokum bıraktı tezgâha."), func() -> void: pass]]
		"kerem":
			return [[Dil.t("Çay koy, dinle"), Dil.t("Kerem Bey bir saat anlattı: merkez, hedefler, ailesi. Giderken \"Sen iyi adamsın\" dedi."), func() -> void:
					Durum.olay["kerem"] = 1],
				[Dil.t("Kapanıyoruz, kusura bakma"), Dil.t("Kerem Bey başını salladı ve karanlıkta karşıya yürüdü."), func() -> void:
					Durum.olay["kerem"] = -1]]
		"stok":
			return [[Dil.t("Al (1.000 TL)"), Dil.t("Kolilerin depoya taşındı. Kerem Bey rahatladı: \"Borcum olsun.\""), func() -> void:
					Durum.para -= 100000
					var l := Durum.urunler.duplicate()
					l.shuffle()
					for u: String in l.slice(0, 6):
						Durum.depo[u] = int(Durum.depo.get(u, 0)) + 6
					Durum.olay["kerem"] = int(Durum.olay.get("kerem", 0)) + 1],
				[Dil.t("Gerek yok"), Dil.t("Kerem Bey anlayışla gülümsedi ve listeyi katladı."), func() -> void: pass]]
	return []


# ---------- final: Kerem Bey zinciri devretmeyi teklif eder
const MARKET_FIYAT := 3000000     # 30.000 TL
const TAKSIT_GUN := 10


static func final_sayfalar() -> Array:
	var iyi := Durum.pay >= 50
	var dost := int(Durum.olay.get("kerem", 0)) > 0
	var l := [
		[Dil.t("Otuzuncu gün"), (Dil.t("Sabah karşı köşede kamyonlar bekliyordu. Mahalle sana bağlı kalmıştı; Ucuz Zincir'in kasaları bomboştu.") if iyi else Dil.t("Sabah karşı köşede kamyonlar bekliyordu. Zincir hâlâ kalabalıktı ama merkez bu şubenin zararından bıkmıştı."))],
		[Dil.t("Kerem Bey'in teklifi"), Dil.t("Kerem Bey akşamüstü takım elbisesiyle geldi, elinde bir dosya vardı.\n\n\"Merkez burayı kapatıyor. Raflar, kasalar, depo… hepsi satılık. Çalışanlar işsiz kalacak. Bu mahalleyi en iyi sen tanıyorsun. Zincir marketi devralır mısın?\""), "mudur"],
		[Dil.t("Halil Dede"), Dil.t("Akşam Halil Dede geldi. Dosyaya uzun uzun baktı, sonra cebinden köstekli saatini çıkardı.\n\n\"Elli yıl bu tezgâhın arkasında durdum. Şimdi karşıdaki o kocaman dükkânın adı Halil Market olacaksa, birikimim de senin. Bu saat de artık senin, zamanı geldi.\""), "dede"],
	]
	if dost:
		l.append([Dil.t("Yeni bir ekip arkadaşı"), Dil.t("Kerem Bey bir an duraksadı: \"Bir şey daha… O akşam bana çay koyduğun için soruyorum: müdür yardımcın olabilir miyim? Bu sefer doğru tarafta olmak istiyorum.\""), "mudur"])
	return l


## Devralma: önce kasadaki para, kalanı dedenin birikimi ve on günlük taksit
static func devral() -> String:
	var pesin := clampi(Durum.para - 200000, 0, MARKET_FIYAT)
	var kalan := MARKET_FIYAT - pesin
	var dede := kalan * 4 / 10
	var taksit := kalan - dede
	Durum.para -= pesin
	Durum.olay["market"] = Durum.gun
	if int(Durum.olay.get("kerem", 0)) > 0:
		Durum.olay["kerem_yardimci"] = true
	if taksit > 0:
		Durum.olay["taksit"] = {"kalan": taksit, "gun": TAKSIT_GUN}
	return Dil.t("Ucuz Zincir senin! Peşin %s, dedenin birikimi %s%s. Halil Market'in tadilatı başladı; açılışa kadar bakkal ve şubelerle devam.") % [Veri.tl(pesin), Veri.tl(dede), (Dil.t(", kalan %s on günde taksitle ödenecek") % Veri.tl(taksit)) if taksit > 0 else ""]


## Gün sonunda taksit kesilir
static func taksit_ode() -> int:
	var t: Dictionary = Durum.olay.get("taksit", {})
	if t.is_empty():
		return 0
	var g := int(t["gun"])
	var o := int(t["kalan"]) / maxi(1, g)
	t["kalan"] = int(t["kalan"]) - o
	t["gun"] = g - 1
	if int(t["gun"]) <= 0 or int(t["kalan"]) <= 0:
		Durum.olay.erase("taksit")
	else:
		Durum.olay["taksit"] = t
	Durum.para -= o
	return o


# ---------- Halil Market
const ESKI_BAKKAL := 60000      # eski bakkalın günlük getirisi (600 TL)
static var MARKET_ACILIS := [
	["Halil Market", "Sabah kepenkler bu sefer kocaman bir camın önünde kalktı. Tabelada büyük harflerle yazıyordu: HALİL MARKET.\n\nHalil Dede kurdeleyi kesti, mahalle alkışladı.", "dede"],
	["Yeni düzen", "Raflar koridorlara dizildi, soğuk reyon bir duvar boyu uzadı. Reyonlar arasında soldaki \"Reyonlar\" düğmesiyle gezersin.\n\nKasa yine senin. Dedenin bakkalı da kapanmadı: Osman Abi bakıyor, her gün küçük bir gelir getiriyor."],
]
