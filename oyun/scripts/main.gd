extends Node3D
## Oyun akışı: sabah hazırlık -> dükkân açık -> gün sonu -> akşam sipariş -> ertesi sabah. Parçaları birbirine bağlar.

var dukkan: Dukkan
var kasa: Kasa
var raf: Raf
var arayuz: Arayuz
var tablet: Tablet
var olay: Olay
var kasa2: OtoKasa
var oto_kasalar: Array[OtoKasa] = []
var hal := "menu"          # menu, hazirlik, acik, kapaniyor, bitti, gece
var hiz := 1.0             # tablet açıkken dünya yavaşlar
var calisan := {}          # ad -> Personel düğümü
var acil: Array = []       # {sure, mal}
var plan: Array = []       # bugünün müdavimleri {saat, tip}
var _telas := false
var zaman := 0.0
var musteriler: Array[Musteri] = []
var sira: Array[Musteri] = []
var kasadaki: Musteri
var gunluk := {}
var rng := RandomNumberGenerator.new()
var _dogum := 2.0
var _kayit := 0.0
var _parmaklar := {}
var _son_tip := -1
var bot := false


func _ready() -> void:
	var arg := OS.get_cmdline_user_args()
	var devam := Engine.has_meta("tasindi")
	if ("selftest" in arg or "ekran" in arg or "kus" in arg or "portre" in arg or "pc" in arg) and not devam:
		Durum.yol = "user://test_kayit.json"
		Durum.sifirla()
		if "market" in arg:
			Durum.mekan_ayarla("market")
		Durum.efekt = false
		Durum.muzik = false
		Ses.ayar()
		rng.seed = 7
	else:
		rng.randomize()
	PC.basla(get_window())
	dukkan = Dukkan.new()
	add_child(dukkan)
	dukkan.kur()
	raf = Raf.new()
	add_child(raf)
	raf.kur(self)
	kasa = Kasa.new()
	add_child(kasa)
	arayuz = Arayuz.new()
	add_child(arayuz)
	arayuz.kur(self)
	kasa.kur(self)
	tablet = Tablet.new()
	tablet.main = self
	add_child(tablet)
	olay = Olay.new()
	olay.main = self
	add_child(olay)
	kasa2 = OtoKasa.new()
	kasa2.main = self
	add_child(kasa2)
	oto_kasalar = [kasa2]
	if Durum.mekan == "market":
		for k: Array in Dukkan.KASA_SERIT:
			var o := OtoKasa.new()
			o.main = self
			o.ox = float(k[1]) + 3.0
			o.gel = k[0]
			o.per = "kasiyer" + str(k[0]).substr(4)
			add_child(o)
			oto_kasalar.append(o)
	grafik()
	_gunluk_sifir()
	if devam:
		# markete taşındık: menüyü atla, açılış sahnesi
		Engine.remove_meta("tasindi")
		hal = "hazirlik"
		arayuz.hikaye(Hikaye.MARKET_ACILIS, func() -> void: sabah())
	else:
		arayuz.menu_ac()
	if "selftest" in arg or "ekran" in arg or "kus" in arg or "portre" in arg or "pc" in arg:
		var t: Node = load("res://scripts/test.gd").new()
		t.main = self
		t.mod = "pc" if "pc" in arg else "portre" if "portre" in arg else "kus" if "kus" in arg else ("ekran" if "ekran" in arg else "test")
		if Engine.has_meta("test_devam"):
			t.mod = "market_" + t.mod
		add_child(t)


func _notification(ne: int) -> void:
	if ne in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST] and hal != "menu":
		Durum.kaydet()


func _gunluk_sifir() -> void:
	gunluk = {"ciro": 0, "maliyet": 0, "musteri": 0, "kacan": 0, "hata": 0, "zarar": 0, "alinan": 0, "vazgec": 0, "ikame": 0, "pahali_cikan": 0}
	gun_hedef = 0


## Müşteriler arası süre (sn): çeşit, dekor ve itibar arttıkça kısalır
func ara() -> float:
	var t := 15.5 - .20 * Durum.urunler.size() - .55 * Durum.dekor() - .025 * (Durum.itibar - 40)
	if Durum.var_mi("pos"):
		t -= .7
	if Durum.var_mi("temassiz"):
		t -= .4
	if Durum.var_mi("neon"):
		t -= .8
	var alt := 6.5 if kasiyer_aktif() else 8.5
	if Durum.mekan == "market":
		# büyük market: açık kasa ve ün arttıkça kapı boş kalmaz
		var ks := oto_kasalar.filter(func(o: OtoKasa) -> bool: return o.aktif()).size()
		t = t / (1.0 + .14 * Durum.un()) - .5 * ks
		alt = maxf(2.2, 5.0 - .45 * ks - .3 * Durum.un())
	# fiyat ünü: pahalı diye konuşulan dükkâna daha seyrek gelinir (alim_ayar.gd)
	return clampf(t, alt, 17.0) * (olay.ara_carpan(saat()) if olay else 1.0) * AlimKarari.ara_carpan()


func sepet_boyu() -> int:
	if Durum.mekan == "market":
		return clampi(1 + int(ceil(Durum.urunler.size() / 6.0)), 2, 7) + 1 + Durum.un() / 2
	return clampi(1 + int(ceil(Durum.urunler.size() / 5.0)), 2, 6) + (1 if Durum.var_mi("araba") else 0)


## Dükkân açıkken görülen en yüksek hedef: gün sonuna doğru fiyat düşürüp
## hedefi aşağı çekmek yıldız kazandırmaz
var gun_hedef := 0


func gunun_hedefi() -> int:
	if hal in ["acik", "kapaniyor"]:
		gun_hedef = maxi(gun_hedef, hedef())
	return maxi(gun_hedef, hedef()) if gun_hedef > 0 else hedef()


func hedef() -> int:
	var w := 0.0
	var t := 0.0
	for u: String in Durum.urunler:
		w += Veri.URUN[u]["w"]
		t += float(Veri.URUN[u]["w"]) * Durum.satis(u)
	var bek := Veri.GUN_SURE / ara() * (1 + sepet_boyu()) / 2.0 * t / maxf(1, w)
	return int(bek * .62 / 5000) * 5000 + 5000


func saat() -> float:
	return minf(Veri.SAAT_KAPA, Veri.SAAT_AC + (Veri.SAAT_KAPA - Veri.SAAT_AC) * zaman / Veri.GUN_SURE)


## Ana kasada otomatik kasiyer: ek kasa yoksa Elif, varsa Sinan
func kasiyer_aktif() -> bool:
	if not Durum.kasiyer_acik:
		return false
	if not Durum.personel.has(ana_kasiyer()):
		return false
	return not kasa_oyuncuda()


## Bakkalda kasiyer varken de kasanın oyuncuya geçtiği anlar: kasiyerin
## molası ve hikâye kişileri (Halil Dede'nin dostları, Kerem Bey)
func kasa_oyuncuda() -> bool:
	if Durum.mekan == "market":
		return false
	if mola_kalan > 0.0 or _mola_donus:
		return true
	return kasa != null and kasa.m != null and is_instance_valid(kasa.m) and kasa.m.ozel != ""


func kasiyer_adi() -> String:
	return Dil.t("Sinan") if Durum.var_mi("ekkasa") else Dil.t("Elif")


# ---------- kasiyer molası: günde bir iki kez kısa mola, o sırada kasa oyuncunun
const MOLA_SAAT := 1.0           # oyun saati
var mola_kalan := 0.0            # sn
var _molalar: Array[float] = []  # bugünkü mola saatleri
var _mola_yer := Vector3.ZERO
var _mola_donus := false


func _mola_plani() -> void:
	# dün molada kaldıysa sabah yerinde başlar
	if (mola_kalan > 0.0 or _mola_donus) and calisan.has(ana_kasiyer()):
		var k: Personel = calisan[ana_kasiyer()]
		k._yol.clear()
		k.position = _mola_yer
	_molalar.clear()
	mola_kalan = 0.0
	_mola_donus = false
	# otomatik testte mola kendiliğinden gelmez (test kendisi başlatır); ekonomi ölçümünde gelir
	if Durum.mekan == "market" or ("selftest" in OS.get_cmdline_user_args() and OS.get_environment("TAM_OYUN") == ""):
		return
	_molalar.append(rng.randf_range(11.5, 13.0))
	if rng.randf() < .5:
		_molalar.append(rng.randf_range(15.5, 17.0))


func _mola_isle(d: float) -> void:
	var p := ana_kasiyer()
	if Durum.mekan == "market" or not Durum.personel.has(p) or not calisan.has(p):
		return
	var k: Personel = calisan[p]
	if _mola_donus:
		if k.vardi():
			_mola_donus = false
		return
	if mola_kalan > 0.0:
		mola_kalan -= d
		if mola_kalan <= 0.0:
			mola_kalan = 0.0
			_mola_donus = true
			var y: Array[Vector3] = [_mola_yer]
			k.git(y)
			if Durum.kasiyer_acik:
				arayuz.bildir(Dil.t("%s moladan döndü, kasaya geçiyor.") % kasiyer_adi(), Color("2c8a55"))
		return
	# kasiyer kasayı oyuncuya bırakmışsa (devral) mola vermez; kasada müşteri varken çıkmaz
	if Durum.kasiyer_acik and not _molalar.is_empty() and saat() >= _molalar[0] and kasa.hal == "bos" and kasadaki == null:
		_molalar.pop_front()
		mola_kalan = MOLA_SAAT * Veri.GUN_SURE / (Veri.SAAT_KAPA - Veri.SAAT_AC)
		_mola_yer = k.position
		var y: Array[Vector3] = [Personel.depo()]
		k.git(y)
		arayuz.bildir(Dil.t("%s çay molasına çıktı: kasa bir süre senin.") % kasiyer_adi(), Color("b3261e"), 5.5)


func ana_kasiyer() -> String:
	return "kasiyer2" if Durum.var_mi("ekkasa") else "kasiyer"


# ---------- gün akışı
func basla() -> void:
	if not Durum.hikaye:
		arayuz.hikaye([
			[Dil.t("Halil Dede'nin bakkalı"), Dil.t("Deden Halil bu bakkalı 1974'te kendi elleriyle kurdu. Elli yıl boyunca mahallenin ekmeği, çayı, derdi bu tezgâhtan geçti.")],
			[Dil.t("İnmiş bir kepenk"), Dil.t("Deden emekliye ayrılınca kepenk indi. Sıvalar döküldü, raflar boşaldı, mahalleli çarşıdaki markete alıştı.")],
			[Dil.t("Dedenden mektup"), Dil.t("“Evladım, anahtar artık sende. Elde bir raf, bir ekmek dolabı, biraz da mal var. Gerisi senin emeğin. Müşteriye güler yüz göster, hesabı doğru tut.”\n\nHalil Deden")],
			[Dil.t("Karşı köşede inşaat"), Dil.t("Dükkânı açtığın hafta karşı köşede bir inşaat başladı. Söylentiye göre koca bir zincir market geliyor. Mahalle kimi seçecek?")],
			[Dil.t("Yeni bir başlangıç"), Dil.t("Tezgâhtaki tablet dükkânın tek yeniliği: siparişi, geliştirmeyi ve personeli oradan yönetirsin. Haydi, bakkalı yeniden mahallenin kalbi yap.")],
		], func() -> void:
			Durum.hikaye = true
			Durum.kaydet()
			sabah())
	elif Durum.gece:
		gece_basla()
	else:
		sabah()


## Final sonrası ilk sabah: dükkân Halil Market'e taşınır (sahne yeniden kurulur)
func markete_tasin() -> void:
	var eski := {}
	for y: Dictionary in Durum.yuvalar:
		if y["urun"] != "":
			eski[y["urun"]] = int(y["adet"])
	Durum.mekan_ayarla("market")
	# ürünler tabelalarına uygun raflara dizilir; sığmayan depoya
	_tasin_diz(eski)
	Durum.olay["market_acilis"] = Durum.gun
	Durum.gece = false
	Durum.kaydet()
	Engine.set_meta("tasindi", true)
	get_tree().reload_current_scene.call_deferred()


func _tasin_diz(ad: Dictionary) -> void:
	# kategoriye_diz eski göz listesinden okur: onu taşınan adetlerle doldur
	var i := 0
	for u: String in ad:
		if i < Durum.yuvalar.size():
			Durum.yuvalar[i] = {"urun": u, "adet": int(ad[u])}
			i += 1
	Durum.yb_sifirla()
	Durum.kategoriye_diz()


func sabah() -> void:
	# gazeteci her sabah stanta taze gazete bırakır; satılmayan iade edilir
	Durum.olay["gazete"] = 8 if Durum.gun < 10 else 12
	if Durum.olay.has("market") and Durum.mekan == "bakkal":
		markete_tasin()
		return
	hal = "hazirlik"
	Durum.gece = false
	dukkan.dukkani_kapa(false)
	zaman = 0.0
	_telas = false
	_gunluk_sifir()
	dukkan.saat(8.0)
	_personel_diz()
	raf.yenile()
	for i in Veri.goz():
		dukkan.yuva_say(i)
	_plan_yap()
	_mola_plani()
	olay.gun_basi()
	arayuz.gezinme_yenile()
	sahne("raf")
	arayuz.ana_yer(Dil.t("Kepengi\nkaldır"), false)
	arayuz.ana.disabled = false
	arayuz.atla_goster(gun_atlanabilir())
	arayuz.atla_b.text = Dil.t("Günü atla\n(~%%%d satış)") % int(atla_oran() * 100)


func _plan_yap() -> void:
	plan = []
	for t: Dictionary in Veri.TIPLER:
		if not t.has("saat") or rng.randf() > .9:
			continue
		var l: Array = (t["hep"] as Array).filter(func(u: String) -> bool: return Durum.urunler.has(u))
		if not l.is_empty():
			plan.append({"saat": float(t["saat"]) + rng.randf_range(-.15, .15), "tip": t, "liste": l})


func ana_dugme() -> void:
	if hal == "hazirlik":
		arayuz.atla_goster(false)
		hal = "acik"
		Durum.gorulen["ac"] = true
		Ses.cal("kepenk")
		# kepenk kalkar, kapı açılır; ilk müşteri kapı açıldıktan sonra gelir
		_dogum = maxf(1.2, dukkan.dukkani_ac() + .2)
		arayuz.ana.visible = false
		sahne("kasa")
		Durum.kaydet()
	elif hal == "gece":
		gunu_bitir()
	elif kasa.hal == "okut":
		kasa.odeme_al()


var son_rapor := {}


# ---------- gün atlama (hikâye bittikten sonra, senaryosuz günlerde)
var atla := {}


func _cirak_var() -> bool:
	for p: String in ["cirak", "cirak2", "cirak3", "cirak4"]:
		if Durum.personel.has(p):
			return true
	return false


## Atlanan günde gelen müşterinin oynanan güne oranı (düğmede yazar)
func atla_oran() -> float:
	# ekonomi ölçümü: atlanan gün, bütün günü oynayan bir oyuncu gibi sayılır
	if bot and OS.get_environment("TAM_OYUN") != "":
		return 1.0
	if Durum.mekan == "market":
		var ks := oto_kasalar.filter(func(o: OtoKasa) -> bool: return o.aktif()).size()
		return minf(.75, .5 + .04 * ks + (.1 if kasiyer_aktif() else 0.0))
	return .8 if kasiyer_aktif() else .5


func gun_atlanabilir() -> bool:
	# Halil Market'te her gün atlanabilir; bakkalda hikâye bitince, olaysız günlerde
	if Durum.mekan == "market" or bot:
		return true
	return Durum.hikaye_bitti and olay.senaryo(Durum.gun).is_empty()


## Gün oynanmadan hesaplanır: raftaki mal kadar satılır, kasiyer yoksa daha az
func gunu_atla() -> void:
	if hal != "hazirlik" or not gun_atlanabilir():
		return
	arayuz.atla_goster(false)
	arayuz.ana.visible = false
	tablet.kapat()
	hal = "acik"
	zaman = Veri.GUN_SURE * .5
	var a := ara() / maxf(.05, olay.ara_carpan(saat()))
	if bot and OS.get_environment("TAM_OYUN") != "":
		# ölçümde mahalle payı ve günün olayı müşteri sayısını oynanan gündeki gibi etkiler
		a = ara()
	var n := int(Veri.GUN_SURE / a * atla_oran())
	# çırak varsa sabah bütün raflar depodan dolmuş sayılır
	if _cirak_var():
		for i in Durum.yuvalar.size():
			var uu: String = Durum.yuvalar[i]["urun"]
			if uu == "":
				continue
			var e := mini(int(Durum.depo.get(uu, 0)), Veri.kapasite(uu) - int(Durum.yuvalar[i]["adet"]))
			if e > 0:
				Durum.depo[uu] = int(Durum.depo[uu]) - e
				Durum.yuvalar[i]["adet"] = int(Durum.yuvalar[i]["adet"]) + e
	# günün olayı atlanınca da yaşanır: satışı etkiler, raporda yazar
	var olay_s := ""
	var oe: Dictionary = {"mac": [1.3, Dil.t("Akşam maç vardı: mahalle doldu, satış arttı.")], "kar": [1.4, Dil.t("Kar yağdı: kimse çarşıya inemedi, herkes sana geldi.")], "bayram": [1.25, Dil.t("Bayramdı: çocuklar harçlıkla geldi.")], "elektrik": [.8, Dil.t("Elektrik kesildi: kasalar yavaşladı, satış düştü.")], "dugun": [1.15, Dil.t("Mahallede düğün hazırlığı: sepetler kabarık.")], "zam": [.9, Dil.t("Toptancı zammı konuşuldu: müşteriler fiyatlara takıldı.")]}
	if oe.has(olay.bugun):
		if not (bot and OS.get_environment("TAM_OYUN") != ""):
			n = int(n * float(oe[olay.bugun][0]))
		olay_s = oe[olay.bugun][1]
	var satilan := 0
	var yok := 0
	var tipler: Array = Veri.TIPLER.filter(func(t: Dictionary) -> bool: return not t.has("is"))
	for c in n:
		var t: Dictionary = tipler[rng.randi() % tipler.size()]
		var l: Array = []
		for k in rng.randi_range(1, sepet_boyu()):
			l.append(_urun_sec(t, l))
		var aldi := false
		var vazgecti := false
		# oynanan gündeki gibi fiyata bakar: alır, benzerine geçer ya da vazgeçer
		var bt := AlimKarari.butce(t, l, rng)
		var harc := 0
		var onay := {}
		var bak: Array = l.duplicate()
		while not bak.is_empty():
			var u: String = bak.pop_front()
			var i := Durum.yuva_bul(u)
			if i < 0:
				continue
			# çırak varsa depodan rafa taşır
			if int(Durum.yuvalar[i]["adet"]) <= 0 and _cirak_var() and int(Durum.depo.get(u, 0)) > 0:
				var e := mini(int(Durum.depo[u]), Veri.kapasite(u))
				Durum.depo[u] = int(Durum.depo[u]) - e
				Durum.yuvalar[i]["adet"] = e
			if int(Durum.yuvalar[i]["adet"]) <= 0:
				yok += 1
				continue
			var adet := 1
			if not onay.has(u):
				var kr := AlimKarari.karar(t, u, rng, bt - harc)
				if kr["ne"] == "vazgec":
					gunluk["vazgec"] += 1
					vazgecti = true
					continue
				if kr["ne"] == "ikame":
					gunluk["ikame"] += 1
					onay[kr["u"]] = true
					bak.push_front(str(kr["u"]))
					continue
				adet = mini(int(kr["adet"]), int(Durum.yuvalar[i]["adet"]))
			for q in adet:
				Durum.yuvalar[i]["adet"] = int(Durum.yuvalar[i]["adet"]) - 1
				var f := Durum.satis(u)
				harc += f
				Durum.para += f
				gunluk["ciro"] += f
				gunluk["maliyet"] += Durum.alis(u)
				gunluk["alinan"] += 1
				satilan += 1
			aldi = true
		if aldi:
			gunluk["musteri"] += 1
		elif vazgecti:
			gunluk["pahali_cikan"] += 1
		else:
			gunluk["kacan"] += 1
	for i in Veri.goz():
		dukkan.yuva_say(i)
	atla = {"satilan": satilan, "yok": yok, "olay": olay_s}
	gunluk["yok"] = yok
	if olay.bugun == "zabita":
		# denetim atlanmaz: fahiş fiyat ve boş göz cezası yine kesilir
		olay.zabita_karar()
		atla["olay"] = Dil.t("Zabıta denetime geldi.")
	zaman = Veri.GUN_SURE
	dukkan.saat(20.0)
	gun_sonu()


func gun_sonu() -> void:
	hal = "bitti"
	# son müşteri çıktı: kapı kapanır, kepenk iner
	dukkan.dukkani_kapa()
	tablet.kapat()
	arayuz.ipucu("")
	arayuz.el_goster(Vector3.INF, Vector3.INF)
	for m: Musteri in musteriler.duplicate():
		if m is Personel:
			musteri_gitti(m)
	for o: OtoKasa in oto_kasalar:
		o.sifirla()
	dukkan.park_sifirla()
	# yoldaki acil sipariş kapanışta teslim edilir
	for a: Dictionary in acil:
		_mal_gir(a["mal"])
	acil.clear()
	var bos := 0
	for v: String in Dukkan.raflar():
		bos += raf.bekleyen(v)
	# bayat ekmek: yarı fiyatına fırın geri alır
	var bayat := 0
	for u: String in ["ekmek", "simit"]:
		var i := Durum.yuva_bul(u)
		if i < 0:
			continue
		var n := int(Durum.yuvalar[i]["adet"]) + int(Durum.depo.get(u, 0))
		bayat += n * int(Veri.URUN[u]["alis"]) / 2
		Durum.yuvalar[i]["adet"] = 0
		Durum.depo[u] = 0
	Durum.para += bayat
	var kira := 4000 + 200 * (mini(Durum.gun, 30) - 1) + (9000 if Durum.var_mi("genislet") else 0)
	if Durum.mekan == "market":
		# büyük market: kira ve elektrik açılan her reyon ve kasayla artar
		var ek := 0
		for k: String in Veri.GELISTIRME:
			if Veri.GELISTIRME[k].get("mekan", "") == "market" and Durum.var_mi(k):
				ek += 1
		kira = 40000 + 10000 * ek
	var maaslar := 0
	for p: String in Durum.personel:
		maaslar += maas(p, Durum.seviye(p))
	Durum.para -= kira + maaslar
	var hd := maxi(gun_hedef, hedef())
	var y := [int(gunluk["ciro"]) >= hd, int(gunluk["kacan"]) == 0, int(gunluk["hata"]) == 0 and bos == 0]
	# atlanan günde yıldız, rozet ve görev ilerlemesi yok
	# (ekonomi ölçümünde atlanan gün oynanmış sayılır: hikâye ve mahalle payı da işler)
	var tam := bot and OS.get_environment("TAM_OYUN") != ""
	if tam:
		atla = {}
	if not atla.is_empty():
		y = [false, false, false]
	for k: bool in y:
		if k:
			Durum.yildiz += 1
	Durum.en_ciro = maxi(Durum.en_ciro, int(gunluk["ciro"]))
	var s := gunluk.duplicate()
	s["gun"] = Durum.gun
	s["yildiz"] = y
	if atla.is_empty():
		s["olay"] = olay.gun_sonu(s)
	else:
		s["olay"] = [Dil.t("Gün atlandı: %d müşteri geldi, %d ürün satıldı.") % [int(gunluk["musteri"]), int(atla["satilan"])]]
		if str(atla.get("olay", "")) != "":
			s["olay"].append(str(atla["olay"]))
		if int(atla["yok"]) > 0:
			s["olay"].append(Dil.t("Rafta bulunamadığı için %d ürün satılamadı. Rafları doldurup öyle atla.") % int(atla["yok"]))
		atla = {}
	# fiyat ünü: fiyatların ve pahalı diye alınmayan ürünler ertesi günlerin müşterisini etkiler
	var fu := AlimKarari.un_guncelle(int(gunluk["alinan"]), int(gunluk["vazgec"]))
	if int(gunluk["vazgec"]) + int(gunluk["ikame"]) > 0:
		s["olay"].append(Dil.t("Fiyat yüzünden %d ürün alınmadı, %d kez daha uygun benzeri alındı.") % [int(gunluk["vazgec"]), int(gunluk["ikame"])])
	s["olay"].append(Dil.t("Fiyat ünün: %%%d (%s%d)") % [Durum.fiyat_un, "+" if fu >= 0 else "", fu])
	if Durum.mekan == "market":
		Durum.para += Hikaye.ESKI_BAKKAL
		s["olay"].append(Dil.t("Dedenin bakkalı (Osman Abi bakıyor): +%s") % Veri.tl(Hikaye.ESKI_BAKKAL))
	var tk := Hikaye.taksit_ode()
	if tk > 0:
		s["olay"].append(Dil.t("Market taksiti ödendi: %s") % Veri.tl(tk))
	if not Durum.subeler.is_empty() or Holding.zincir():
		var hl: Array = []
		var sg := Holding.gun_sonu(self, hl)
		Durum.para += sg
		if not Durum.subeler.is_empty():
			s["olay"].append(Dil.t("Şubelerden bugün: %s · Şehir payı %%%d") % [Veri.tl(sg), Holding.sehir_payi()])
		s["olay"].append_array(hl)
	s["kira"] = kira
	s["maas"] = maaslar
	s["zarar"] = int(gunluk["zarar"]) + bayat
	s["kar"] = int(gunluk["ciro"]) - int(gunluk["maliyet"]) - kira - maaslar - int(s["zarar"])
	if Durum.mekan == "market" and atla.is_empty():
		var u0 := Durum.un()
		Durum.un_kar += maxi(0, int(s["kar"]))
		if Durum.un() > u0:
			s["olay"].append(Dil.t("Halil Market'in ünü yayıldı: %d. seviye! Daha çok müşteri geliyor, sepetler daha dolu.") % Durum.un())
		elif Durum.un() < Durum.UN_ESIK.size():
			s["olay"].append(Dil.t("Market ünü %d. seviye · sonraki seviyeye %s kâr kaldı.") % [Durum.un(), Veri.tl(int(Durum.UN_ESIK[Durum.un()]) - Durum.un_kar)])
	# dükkân batmasın: para ve mal tükenirse dede destek olur
	if Durum.para + Durum.mal_degeri() < 25000:
		Durum.para += 40000
		s["zarf"] = true
	Durum.gece = true
	Durum.kaydet()
	Ses.cal("mutlu")
	son_rapor = s
	arayuz.gun_sonu(s)


## Akşam: dükkân kapalı, raflara bakılır, yarının siparişi verilir
func gece_basla() -> void:
	if olay.final_bekliyor:
		arayuz.hikaye(Hikaye.final_sayfalar(), func() -> void:
			olay.final_bitir()
			gece_basla(), [[Dil.t("Ucuz Zincir'i devral"), "", func() -> void:
				arayuz.bildir(Hikaye.devral(), Color("2c8a55"), 9.0)]])
		return
	# Halil Holding: kral sahnesi, aylık rapor, haftalık olay (Kerem Bey haber getirir)
	if bool(Holding.h().get("kral_sahne", false)):
		Holding.h()["kral_sahne"] = false
		arayuz.hikaye(Holding.kral_sahnesi(), func() -> void: gece_basla())
		return
	if Holding.ay_raporu_bekliyor():
		arayuz.hikaye(Holding.ay_raporu(self), func() -> void: gece_basla())
		return
	if Holding.olay_bekliyor():
		var ho: Array = Holding.olay_hazirla(self)
		arayuz.hikaye(ho[0], func() -> void: gece_basla(), ho[1])
		return
	var ak := Hikaye.aksam(Durum.gun)
	if not ak.is_empty():
		Durum.olay["aksam"] = Durum.gun
		var se := Hikaye.secenekler(str(ak.get("secim", "")), self)
		arayuz.hikaye(ak["sayfa"], func() -> void: gece_basla(), se, false)
		return
	hal = "gece"
	dukkan.dukkani_kapa(false)
	zaman = Veri.GUN_SURE
	dukkan.saat(20.6)
	_personel_diz()
	raf.yenile()
	for i in Veri.goz():
		dukkan.yuva_say(i)
	arayuz.gezinme_yenile()
	sahne("raf")
	arayuz.ana_yer(Dil.t("Günü\nbitir"), false)
	arayuz.ana.disabled = false
	var yr := olay.yarin()
	if not yr.is_empty():
		arayuz.bildir(str(yr.get("yarin", yr["haber"])), Color("8c1812"), 9.0)
	if Durum.para < 0:
		arayuz.bildir(Dil.t("Kasa ekside. Bugün sipariş veremezsin, eldeki malı satmaya bak."), Arayuz.KIRMIZI, 6.0)


func gunu_bitir() -> void:
	tablet.kapat()
	var n := 0
	if Durum.personel.has("tedarikci"):
		n = _oto_siparis()
	var gelen := 0
	for u: String in Durum.yolda:
		gelen += int(Durum.yolda[u])
	_mal_gir(Durum.yolda)
	Durum.yolda = {}
	Durum.gun += 1
	Durum.gece = false
	var h := _defter_sabah()
	sabah()
	var dede := hal == "hazirlik" and dede_yardim_gerek()
	if dede:
		dede_yardim()
	Durum.kaydet()
	Ses.cal("kapi")
	arayuz.bildir(Dil.t("%d. gün. %s") % [Durum.gun, Dil.t("Siparişler geldi: %d parça mal.") % gelen if gelen > 0 else Dil.t("Bu sabah gelen sipariş yok.")], Color("2c8a55") if gelen > 0 else Color("6b4a34"))
	# Nuri Abi siparişi dün akşam verdi; mesaj yeni günün sabahında okunur
	if n > 0:
		arayuz.bildir(Dil.t("Nuri Abi bugün için %d koli sipariş vermişti.") % n, Color("2c5f8a"))
	if nuri_sigmadi > 0:
		arayuz.bildir(Dil.t("Depo doluydu: Nuri Abi %d koliyi sipariş edemedi.") % nuri_sigmadi, Arayuz.KIRMIZI, 6.0)
	for x: Array in h:
		arayuz.bildir(x[0], x[1], 6.0)


## Kasa boş, raf, depo ve yolda hiç mal yok, en ucuz koliye bile para yetmiyorsa
## dükkân ertesi gün açılamaz: Halil Dede yardıma gelir
func dede_yardim_gerek() -> bool:
	var mal := 0
	for y: Dictionary in Durum.yuvalar:
		mal += int(y["adet"])
	for u: String in Durum.depo:
		mal += int(Durum.depo[u])
	for u: String in Durum.yolda:
		mal += int(Durum.yolda[u])
	if mal >= 3:
		return false
	return Durum.para < en_ucuz_koli()


func en_ucuz_koli() -> int:
	var en := 1 << 30
	for u: String in Durum.urunler:
		en = mini(en, Veri.koli_fiyat(u, false))
	return en if en < 1 << 30 else 0


## Dedenin harçlığı: ilkinde bol, sonra azalır; dördüncüden sonra
## "son kez" der ama torununu yine de aç bırakmaz (en ucuz dört koli kadar)
func dede_yardim_tutar() -> int:
	var l: Array[int] = []
	for u: String in Durum.urunler:
		l.append(Veri.koli_fiyat(u, false))
	l.sort()
	var dort := 0
	for i in mini(4, l.size()):
		dort += l[i]
	var n := int(Durum.olay.get("dede_yardim", 0))
	var t: int = int([6, 5, 4][mini(n, 2)]) * dort / 4
	# kasa eksideyse (kira, maaş) önce o kapanır
	t += maxi(0, -Durum.para)
	return maxi(10000, int(ceil(t / 5000.0)) * 5000)


func dede_yardim() -> void:
	var n := int(Durum.olay.get("dede_yardim", 0))
	var t := dede_yardim_tutar()
	Durum.olay["dede_yardim"] = n + 1
	Durum.para += t
	Durum.say("dede_yardim")
	var sayfa := []
	if n == 0:
		sayfa = [
			[Dil.t("Kepenk inik kalacak mı?"), Dil.t("Kasada para yok, raflar bomboş. Sabah kepengin önünde dikilirken arkandan tanıdık bir öksürük duyuyorsun."), ""],
			[Dil.t("Halil Dede geldi"), Dil.t("“Ben de ilk yıl bir kış iflasın kıyısından döndüm evladım. Al şunu, mal al, rafları doldur. Ama hesabını iyi tut, fiyatı da insaflı koy.”\n\nDede eline %s sıkıştırıyor.") % Veri.tl(t)],
		]
	elif n < 3:
		sayfa = [
			[Dil.t("Dede yine kapıda"), Dil.t("“Yine mi tamtakır kuru bakkal? Sipariş verirken kasayı düşün, bir koli fazlası da yarın lazım olur.”\n\nDede bu sefer %s bırakıyor.") % Veri.tl(t)],
		]
	else:
		sayfa = [
			[Dil.t("Dedenin emekli maaşı"), Dil.t("“Emekli maaşının yarısı yine sana gitti evladım. Ama torunumu aç bırakmam. Bu dükkân babamdan yadigâr, batırma.”\n\nDede %s bırakıp sessizce çıkıyor.") % Veri.tl(t)],
		]
	arayuz.hikaye(sayfa, func() -> void:
		arayuz.bildir(Dil.t("Halil Dede kasaya %s koydu. Önce raflardaki eksik malı sipariş et.") % Veri.tl(t), Color("2c8a55"), 8.0)
		Durum.kaydet())


var nuri_sigmadi := 0


func _oto_siparis() -> int:
	nuri_sigmadi = 0
	var n := 0
	var sv := Durum.seviye("tedarikci")
	# seviye arttıkça eksiği daha iyi kapatır
	for tur in 3:
		for u: String in Durum.urunler:
			var ist := Durum.oneri(u, true)
			if ist > 0 and (sv >= 3 or rng.randf() < .55 + .2 * sv):
				var f := Veri.koli_fiyat(u, false)
				if Durum.para - f >= 10000:
					# Nuri Abi depoya sığmayanı sipariş etmez
					if not depoya_sigar({u: 1}):
						nuri_sigmadi += 1
						continue
					Durum.para -= f
					Durum.yolda[u] = int(Durum.yolda.get(u, 0)) + Veri.koli(u)
					n += 1
	return n


## Depoda kaç koli var: depodaki, yarın gelecek ve yoldaki acil mal birlikte sayılır;
## yarım koli bir koli sayılır. ek: eklenecek sepet (ürün -> koli)
func depo_koli(ek: Dictionary = {}) -> int:
	var t := {}
	for d: Dictionary in [Durum.depo, Durum.yolda]:
		for u: String in d:
			t[u] = int(t.get(u, 0)) + int(d[u])
	for a: Dictionary in acil:
		for u: String in a["mal"]:
			t[u] = int(t.get(u, 0)) + int(a["mal"][u])
	for u: String in ek:
		t[u] = int(t.get(u, 0)) + int(ek[u]) * Veri.koli(u)
	var n := 0
	for u: String in t:
		if Veri.URUN.has(u) and Veri.URUN[u]["yer"] != "ekmek" and int(t[u]) > 0:
			n += int(ceil(float(t[u]) / Veri.koli(u)))
	return n


## Sepet depoya sığıyor mu (ekmek ve simit sayılmaz)
func depoya_sigar(sepet: Dictionary) -> bool:
	var dolu := depo_koli()
	var yeni := depo_koli(sepet)
	# eski kayıtta depo zaten taşmışsa mal silinmez; yalnız yer açan (ekmek gibi) sipariş geçer
	return yeni <= Veri.depo_kapasite() or yeni <= dolu


func _mal_gir(mal: Dictionary) -> void:
	for u: String in mal:
		Durum.depo[u] = int(Durum.depo.get(u, 0)) + int(mal[u])


## Veresiye: güvenilir olan birkaç günde öder, olmayan ortadan kaybolabilir
func _defter_sabah() -> Array:
	var l := []
	for k: String in Durum.defter:
		var d: Dictionary = Durum.defter[k]
		var b := int(d["borc"])
		if b <= 0:
			continue
		var g := Durum.gun - int(d["gun"])
		var gv := float(d["guven"])
		if g >= 2 and rng.randf() < gv * .55:
			Durum.para += b
			d["borc"] = 0
			d["odedi"] = int(d.get("odedi", 0)) + b
			Durum.itibar = mini(100, Durum.itibar + 1)
			Durum.say("odenen")
			l.append([Dil.t("%s borcunu ödedi: +%s") % [k, Veri.tl(b)], Color("2c8a55")])
		elif g >= 7 and rng.randf() < (1.0 - gv) * .5:
			d["borc"] = 0
			l.append([Dil.t("%s ortalarda yok. %s yandı.") % [k, Veri.tl(b)], Arayuz.KIRMIZI])
	return l


func deftere_yaz(m: Musteri, t: int) -> void:
	var d: Dictionary = Durum.defter.get(m.ad, {"borc": 0, "gun": Durum.gun, "guven": m.tip["guven"], "odedi": 0})
	if int(d["borc"]) == 0:
		d["gun"] = Durum.gun
	d["borc"] = int(d["borc"]) + t
	Durum.say("veresiye")
	Durum.defter[m.ad] = d
	Durum.itibar = mini(100, Durum.itibar + 2)


# ---------- tablet işlemleri
func siparis(sepet: Dictionary, hizli: bool) -> bool:
	var t := 0
	var mal := {}
	for u: String in sepet:
		t += Veri.koli_fiyat(u, hizli) * int(sepet[u])
		mal[u] = Veri.koli(u) * int(sepet[u])
	if mal.is_empty() or t > Durum.para:
		return false
	if not depoya_sigar(sepet):
		arayuz.bildir(Dil.t("Depoda yer yok: %d koli yer kaldı.") % maxi(0, Veri.depo_kapasite() - depo_koli()), Arayuz.KIRMIZI)
		return false
	Durum.para -= t
	Durum.gorulen["siparis"] = true
	Durum.say("acil" if hizli and hal != "gece" else "siparis")
	if hizli and hal != "gece":
		acil.append({"sure": olay.acil_sure(), "mal": mal, "kurye": false})
		arayuz.bildir(Dil.t("Acil sipariş yola çıktı, %d saniyeye burada.") % int(olay.acil_sure()), Color("e0701a"))
	else:
		for u: String in mal:
			Durum.yolda[u] = int(Durum.yolda.get(u, 0)) + int(mal[u])
		arayuz.bildir(Dil.t("Sipariş verildi, yarın sabah gelecek."), Color("2c8a55"))
	Ses.cal("mutlu")
	Durum.kaydet()
	return true


func _acil_isle(delta: float) -> void:
	if acil.is_empty():
		arayuz.kurye_p.visible = false
		return
	for a: Dictionary in acil.duplicate():
		a["sure"] = float(a["sure"]) - delta
		if not a["kurye"] and float(a["sure"]) < 5.2 and hal in ["acik", "kapaniyor"]:
			a["kurye"] = true
			var k := Personel.new()
			k.main = self
			add_child(k)
			k.ise_basla("kurye", rng)
			k.soluk(dukkan.gorunum in Dukkan.raflar())
			musteriler.append(k)
			Ses.cal("kapi")
		if float(a["sure"]) <= 0.0:
			_mal_gir(a["mal"])
			acil.erase(a)
			raf.yenile()
			Ses.cal("koli")
			arayuz.bildir(Dil.t("Acil sipariş geldi! Koliler raf sahnesinde."), Color("2c8a55"))
	if not acil.is_empty():
		arayuz.kurye_p.visible = true
		arayuz.kurye_l.text = Dil.t("Kurye %d sn") % int(ceil(maxf(0, float(acil[0]["sure"]))))


func acil_geldi() -> void:
	Ses.cal("birak")


func gelistirme_al(k: String) -> bool:
	var g: Dictionary = Veri.GELISTIRME[k]
	if Durum.var_mi(k) or Durum.para < int(g["fiyat"]):
		return false
	Durum.para -= int(g["fiyat"])
	Durum.gel[k] = true
	if Diyalog.YENI.has(k):
		Durum.gorulen["yeni"] = k
	if k in Veri.DEKOR:
		Durum.itibar = mini(100, Durum.itibar + 4)
	Ses.cal("mutlu")
	dukkan.yenile()
	_personel_diz()
	if k == "ekkasa" and calisan.has("kasiyer"):
		calisan["kasiyer"].position = Personel.KASA2_YANI
		if dukkan.gorunum == "kasa":
			dukkan._kamera_koy("kasa")
	raf.yenile()
	arayuz.gezinme_yenile()
	arayuz.bildir(str(g["ad"]) + Dil.t(" hazır!"), Color("2c8a55"))
	Durum.kaydet()
	return true


func urun_al(u: String) -> bool:
	var f: int = Veri.URUN[u]["lisans"]
	if Durum.urunler.has(u) or Durum.para < f or not Durum.yerlestir(u):
		return false
	Durum.para -= f
	Durum.urunler.append(u)
	# tanıtım kolisi hediye
	Durum.depo[u] = int(Durum.depo.get(u, 0)) + Veri.koli(u)
	Ses.cal("mutlu")
	for i in Veri.goz():
		dukkan.yuva_kur(i)
	dukkan.etiket_yaz()
	raf.yenile()
	arayuz.bildir(Dil.t("%s artık satışta. İlk koli toptancıdan hediye.") % Veri.URUN[u]["ad"], Color("2c8a55"))
	Durum.kaydet()
	return true


## Tablette her seviyenin ne kazandırdığı
func seviye_acik(p: String, s: int) -> String:
	if p == "tedarikci":
		return ["", Dil.t("eksik ürünlerin yaklaşık %75'ini ısmarlar"), Dil.t("eksiklerin %95'ini ısmarlar"), Dil.t("eksiklerin hepsini ısmarlar"), Dil.t("eksiklerin hepsini ısmarlar, toptancı bütün siparişlerde %5 indirim yapar"), Dil.t("eksiklerin hepsini ısmarlar, toptancı bütün siparişlerde %10 indirim yapar")][clampi(s, 0, 5)]
	if p.begins_with("kasiyer"):
		return Dil.t("ürün başına %s sn okutur") % String.num(2.3 - .36 * s, 1).replace(".", Dil.kesir_isareti())
	if p.begins_with("cirak"):
		return Dil.t("%%%d daha hızlı raf doldurur") % int(round(((1.15 + .22 * s) / 1.37 - 1.0) * 100)) if s > 1 else Dil.t("başlangıç hızında raf doldurur")
	return ""


func maas(p: String, s: int) -> int:
	return int(Veri.PERSONEL[p]["maas"]) * (100 + 15 * (s - 1)) / 100


func egitim(p: String) -> int:
	return int(Veri.PERSONEL[p]["fiyat"]) * (30 + 25 * Durum.seviye(p)) / 100


func ise_al(p: String) -> bool:
	var f: int = Veri.PERSONEL[p]["fiyat"]
	if Durum.personel.has(p) or Durum.para < f:
		return false
	Durum.para -= f
	Durum.personel[p] = 1
	Ses.cal("mutlu")
	_personel_diz()
	arayuz.gezinme_yenile()
	arayuz.bildir(Dil.t("%s işe başladı!") % Veri.PERSONEL[p]["ad"], Color("2c8a55"))
	if dukkan.gorunum == "kasa":
		dukkan._kamera_koy("kasa")
	Durum.kaydet()
	return true


func egit(p: String) -> bool:
	var f := egitim(p)
	if Durum.para < f or Durum.seviye(p) >= Veri.MAX_SEVIYE:
		return false
	Durum.para -= f
	Durum.personel[p] = Durum.seviye(p) + 1
	Ses.cal("mutlu")
	Durum.kaydet()
	return true


## Hikâye kişisi müşteri olarak gelir (müdür, dedenin dostları)
func ozel_musteri(tip: String, liste: Array, soz: String = "") -> Musteri:
	var t := {}
	for x: Dictionary in Veri.TIPLER:
		if x["model"] == tip:
			t = x.duplicate()
	if tip == "mudur":
		t = {"model": "mudur", "adlar": ["Müdür Kerem Bey"], "sabir": 1.6, "hiz": 1.0, "olcek": 1.03, "kart": 1.0, "poset": 0.0, "guven": 0.0, "defter": 0.0}
	var m := musteri_gelsin({"tip": t, "liste": liste.filter(func(u: String) -> bool: return Durum.urunler.has(u)), "kart": tip == "mudur" and Durum.var_mi("pos"), "poset": false, "veresiye": false, "telefon": false})
	m.ozel = tip if tip == "mudur" else "dost"
	m.ozel_soz = soz
	return m


## Dede ve zabıta gibi bir günlüğüne gelenler
func calisan_gelsin(g: String) -> void:
	if calisan.has(g):
		return
	var k := Personel.new()
	k.main = self
	add_child(k)
	k.ise_basla(g, rng)
	k.position = Musteri.dis()
	k.soluk(dukkan.gorunum in Dukkan.raflar())
	calisan[g] = k
	Ses.cal("kapi")


func calisan_gitti(k: Personel) -> void:
	calisan.erase(k.gorevi)
	arayuz.balon_sil(k)
	k.queue_free()


func _personel_diz() -> void:
	for g: String in calisan.keys():
		if not Durum.personel.has(g):
			calisan_gitti(calisan[g])
	for p: String in Durum.personel:
		if not calisan.has(p):
			var k := Personel.new()
			k.main = self
			add_child(k)
			k.ise_basla(p, rng)
			k.soluk(dukkan.gorunum in Dukkan.raflar())
			calisan[p] = k


func gorev_odul() -> void:
	if Durum.gorev >= Veri.GOREV.size() or not Durum.gorev_bitti(Veri.GOREV[Durum.gorev]["id"]):
		return
	var g: Dictionary = Veri.GOREV[Durum.gorev]
	Durum.para += int(g["odul"])
	Durum.gorev += 1
	if g.has("esya"):
		Durum.esya[g["esya"]] = true
		dukkan.esya_kur()
		arayuz.bildir({"radyo": Dil.t("Dedenin radyosu tezgâhta yerini aldı!"), "tabela": Dil.t("Dedenin eski tabelası duvara asıldı!")}[g["esya"]], Color("8c4a1f"), 6.0)
	Ses.cal("mutlu")
	arayuz.bildir(Dil.t("Ödül: +%s") % Veri.tl(g["odul"]), Color("c98a12"))
	Durum.kaydet()


func sahne(v: String) -> void:
	if hal in ["menu", "bitti"]:
		return
	if v == "kasa" and kasa.hal == "nakit" and kasa.ustu > 0:
		v = "odeme"
	elif v == "kasa" and kasa.hal == "kart":
		v = "kart"
	_birak_hepsi()
	dukkan.gec(v)
	arayuz.sahne_isaret("kasa" if v in ["odeme", "kart"] else v)
	var rf := v in Dukkan.raflar()
	for m in musteriler:
		m.soluk(rf)
	for p: String in calisan:
		calisan[p].soluk(rf)
	arayuz.nakit.visible = v == "odeme"
	arayuz.defterp.visible = v == "kasa" and kasa.hal == "defter"


func _process(delta: float) -> void:
	if hal == "menu":
		return
	_kayit += delta
	if _kayit > 5.0:
		_kayit = 0.0
		Durum.kaydet()
	hiz = .2 if tablet.acik and hal in ["acik", "kapaniyor"] else 1.0
	var d := delta * hiz
	# acil sipariş gerçek zamanla gelir
	if hal in ["hazirlik", "acik", "kapaniyor"]:
		_acil_isle(delta)
	for p: String in calisan:
		calisan[p].ilerle(d if hal != "bitti" else 0.0)
	if hal in ["acik", "kapaniyor"]:
		zaman += d
		dukkan.saat(saat())
		if hal == "acik":
			_dogum -= d
			_mola_isle(d)
			var h := saat()
			if not _telas and h >= 18.3:
				_telas = true
				arayuz.bildir(Dil.t("Akşam ekmek telaşı başlıyor! Rafta ve depoda %d ekmek var.") % (Durum.rafta("ekmek") + int(Durum.depo.get("ekmek", 0))), Color("b3261e"), 6.0)
			var yer := _musteri_sayisi() < 7 and sira.size() < 4
			if Durum.mekan == "market":
				yer = _musteri_sayisi() < mini(9 + 2 * Durum.un(), 18) and sira.size() < 6
			if not plan.is_empty() and yer:
				for x: Dictionary in plan:
					if h >= float(x["saat"]):
						plan.erase(x)
						var mm := musteri_gelsin({"tip": x["tip"], "liste": x["liste"]})
						mm.hergunku = true
						_dogum = maxf(_dogum, 2.5)
						break
			if _dogum <= 0.0 and yer:
				musteri_gelsin()
				var a := ara()
				if h > 18.4 and h < 20.2:
					a *= .6
				_dogum = a * rng.randf_range(.75, 1.25)
			if saat() >= Veri.SAAT_KAPA:
				hal = "kapaniyor"
		for m: Musteri in musteriler.duplicate():
			m.ilerle(d)
		_sira_isle(d)
		for o: OtoKasa in oto_kasalar:
			o.isle(d)
		olay.isle(d, saat())
		if hal == "kapaniyor" and _musteri_sayisi() == 0 and kasa.hal == "bos":
			gun_sonu()
			return
	_arayuz_isle()


func _musteri_sayisi() -> int:
	var n := 0
	for m in musteriler:
		if not m is Personel:
			n += 1
	return n


var _rozet_t := 0.0
var _hedef_t := 0.0
var _hedef_c := 0


func _arayuz_isle() -> void:
	_hedef_t -= get_process_delta_time()
	if _hedef_t <= 0.0:
		_hedef_t = 1.0
		_hedef_c = gunun_hedefi()
	arayuz.bilgi(Durum.gun, saat(), Durum.para, gunluk["ciro"], _hedef_c, hal in ["acik", "kapaniyor"])
	var v := dukkan.gorunum
	arayuz.rozet_yaz("kasa", sira.size() + (1 if kasadaki else 0) if v in Dukkan.raflar() else 0)
	# reyon rozetleri saniyede 4 kez yeter
	_rozet_t -= get_process_delta_time()
	if _rozet_t <= 0.0:
		_rozet_t = .25
		var bk := raf.bekleyen_hepsi()
		for x: String in Dukkan.raflar():
			arayuz.rozet_yaz(x, int(bk.get(x, 0)))
	arayuz.gorev_yaz()
	arayuz.rozet_yaz("tablet", 1 if Durum.gorev < Veri.GOREV.size() and Durum.gorev_bitti(Veri.GOREV[Durum.gorev]["id"]) else 0)
	arayuz.kasiyer_b.visible = Durum.personel.has(ana_kasiyer()) and v == "kasa"
	if hal in ["acik", "kapaniyor"]:
		var g := kasa.hal == "okut" and kasa.kalan() == 0 and v == "kasa" and not kasiyer_aktif()
		if g and not arayuz.ana.visible:
			arayuz.ana_yer(Dil.t("Ödemeyi al"), true)
		arayuz.ana.visible = g
	_ipucu()


func _ipucu() -> void:
	var v := dukkan.gorunum
	var t := ""
	var a := Vector3.INF
	var b := Vector3.INF
	var g := Durum.gorulen
	if hal == "gece":
		if Durum.yolda.is_empty():
			t = Dil.t("Eksiklere bak, tabletten yarının siparişini ver.")
			if not g.has("siparis"):
				arayuz.gez["tablet"].modulate = Color(1, 1, 1, .7 + .3 * sin(Time.get_ticks_msec() * .008))
		else:
			t = Dil.t("Sipariş yolda. Hazırsan günü bitir.")
			arayuz.gez["tablet"].modulate = Color.WHITE
	elif hal == "hazirlik":
		if v in Dukkan.raflar():
			var k := _ilk_koli(v)
			if k.is_empty():
				t = Dil.t("Burası tamam. Ekmeği de diz, sonra kepengi kaldır.") if v == "raf" and raf.bekleyen("dolap") > 0 else Dil.t("Hazırsan kepengi kaldır.")
			else:
				t = Dil.t("Koliye dokunup aç, ürünü parlayan göze sürükle.")
				if not g.has("raf") and raf.tut.is_empty():
					a = (k["kok"] as Node3D).global_position + Vector3(0, .2, 0)
					b = dukkan.yuva_yeri(Durum.yuva_bul(k["u"])).origin + Vector3(0, .2, 0)
	elif v in ["kasa", "odeme", "kart"]:
		if kasiyer_aktif() and kasa.hal in ["okut", "oto"]:
			t = ""
		elif kasa.hal == "okut":
			if kasa.kalan() > 0:
				if not g.has("okut") and kasa.tut.is_empty():
					t = Dil.t("Ürünü tutup kırmızı ışığın üstünden sağa kaydır.") if Durum.var_mi("barkod") or Durum.mekan == "market" else Dil.t("Ürünü tutup sağa kaydır, etiketteki fiyatı tuşlarla yaz.")
					for e in kasa.esya:
						if not e["okundu"]:
							a = (e["n"] as Node3D).global_position + Vector3(0, .12, 0)
							b = Vector3(.62, 1.07, 0)
							break
				elif kasa.esya.any(func(e: Dictionary) -> bool: return not e["okundu"] and e.has("kg")) and not g.has("tarti"):
					t = Dil.t("Sebze meyveyi tartıya koy, fiyatı kendisi hesaplar.")
				elif kasa.tut.has("u") and Veri.URUN[kasa.tut["u"]].get("agir", false):
					t = Dil.t("Ağır ürün: iki parmakla daha kolay kalkar.")
			elif kasa.m and kasa.m.poset_ister and not kasa.poset:
				t = Dil.t("Poşet istiyor: poşetliğe dokun (+0,25 TL).")
				if not g.has("poset"):
					a = Kasa.POSETLIK + Vector3(0, .25, 0)
					b = a + Vector3(0, .02, 0)
		elif kasa.hal == "nakit" and kasa.ustu > 0:
			if not g.has("nakit"):
				t = Dil.t("Verilenden toplamı çıkar, üstünü çekmeceden ver.")
			elif not Durum.var_mi("ustu") and int(g.get("ustu_ip", 0)) < 1:
				t = Dil.t("Göstergeyi tabletten alırsan üstünü kasa yazar.")
		elif kasa.hal == "kart" and kasa.tut.is_empty():
			if kasa.kart_h == "cek" and not g.has("kart"):
				t = Dil.t("Kartı tut, yandaki yuvadan aşağı çek.")
				a = Kasa.KART_EV + Vector3(-.15, .1, 0)
				b = Vector3(Kasa.YUVA_X, 1.08, .40)
			elif kasa.kart_h == "temas" and not g.has("temas"):
				t = Dil.t("Kartı cihazın ekranına yaklaştırıp tut.")
				a = Kasa.KART_EV
				b = Kasa.KP + Vector3(0, .12, -.19)
	elif kasadaki or not sira.is_empty():
		t = Dil.t("Kasada müşteri bekliyor!") if not kasiyer_aktif() else ""
	# reyonda boş göz var ama koli yoksa nedenini söyle (depoda mal kalmamış)
	if v in Dukkan.raflar() and hal in ["hazirlik", "acik", "kapaniyor", "gece"] and _ilk_koli(v).is_empty() and raf.tut.is_empty():
		var bk := 0
		for i in Veri.goz():
			if Veri.birim(i)["gor"] == v and Durum.yuvalar[i]["urun"] != "" and int(Durum.yuvalar[i]["adet"]) < Veri.kapasite(Durum.yuvalar[i]["urun"]) and int(Durum.depo.get(Durum.yuvalar[i]["urun"], 0)) <= 0:
				bk += 1
		if bk > 0 and (t == "" or t.begins_with(Dil.t("Hazırsan")) or t.begins_with(Dil.t("Burası tamam"))):
			t = Dil.t("Bu reyonda eksik var ama depoda malı yok. Tabletten sipariş ver.")
	arayuz.ipucu(t)
	arayuz.el_goster(a, b)


func _ilk_koli(v: String) -> Dictionary:
	for k: Dictionary in raf.koli[v]:
		if k["u"] != "":
			return k
	return {}


# ---------- müşteriler
func musteri_gelsin(zorla: Dictionary = {}) -> Musteri:
	var t: Dictionary
	if zorla.is_empty():
		var i := _son_tip
		var cocuk := rng.randf() < olay.cocuk_ihtimal()
		for dene in 12:
			i = rng.randi() % Veri.TIPLER.size()
			if cocuk and not Veri.TIPLER[i].get("cocuk", false):
				continue
			# müdavimler kendi saatinde gelir; aynı kişi içerideyken tekrar gelmez
			if i != _son_tip and not (Veri.TIPLER[i].has("saat") and rng.randf() < .75) and not musteriler.any(func(x: Musteri) -> bool: return x.tip.get("model", "") == Veri.TIPLER[i]["model"]):
				break
		_son_tip = i
		t = Veri.TIPLER[i]
	else:
		t = zorla["tip"]
	var m := Musteri.new()
	m.main = self
	add_child(m)
	m.kur(t, rng)
	if zorla.has("liste"):
		m.liste.assign(zorla["liste"])
	else:
		var n := rng.randi_range(1, sepet_boyu())
		if t.get("cocuk", false):
			n = mini(n, 2)
		for k in n:
			m.liste.append(_urun_sec(t, m.liste))
	m.kartla = zorla.get("kart", rng.randf() < float(t["kart"]) * .85)
	m.telefonla = zorla.get("telefon", m.kartla and t["model"] in ["mert", "selin", "derya", "burak", "kemal", "ayse"] and rng.randf() < .5)
	m.poset_ister = zorla.get("poset", rng.randf() < float(t["poset"]) * (.35 if Durum.gun < 3 else 1.0))
	m.set_meta("dogal", zorla.is_empty() or zorla.has("gazete"))
	m.set_meta("gazete", zorla.get("gazete", false))
	m.veresiye = zorla.get("veresiye", Durum.gun >= 2 and Durum.mekan != "market" and rng.randf() < float(t["defter"]) * .55)
	# sıradan müşteri ve müdavim fiyata bakar; hikâye kişileri ve özel siparişler bakmaz
	if not zorla.has("kart") and not t.has("is"):
		m.butce = AlimKarari.butce(t, m.liste, rng)
	m.soluk(dukkan.gorunum in Dukkan.raflar())
	musteriler.append(m)
	m.basla()
	Ses.cal("kapi")
	return m


func _urun_sec(t: Dictionary, var_olan: Array) -> String:
	var top := 0.0
	var l := {}
	var aksam := saat() > 18.5
	for i in Durum.yuvalar.size():
		var u: String = Durum.yuvalar[i]["urun"]
		if u == "":
			continue
		var w: float = float(Veri.URUN[u]["w"]) * Durum.fiyat_etki(u) * olay.talep(u, saat())
		if Veri.birim(i)["yer"] != "ekmek":
			var kat := ((i - Veri.birim_bas(Veri.birim(i)["ad"])) % 6) / 2
			w *= [1.3, 1.0, .8][kat]   # göz hizası daha çok satar
		if u == "ekmek" and aksam:
			w *= 3.0
		if t.get("cocuk", false) and not u in ["cips", "gazoz", "cikolata", "gofret", "ekmek", "cekirdek"]:
			w = 0.0
		if var_olan.has(u) and u != "ekmek":
			w *= .1
		l[u] = w
		top += w
	var r := rng.randf() * top
	for u: String in l:
		r -= l[u]
		if r <= 0:
			return u
	return "ekmek"


func siraya_gir(m: Musteri) -> void:
	# iki kasa varsa kısa sıraya geçer
	# kasa önü standı: sırada beklerken bir şey daha alır
	if Durum.var_mi("kasa_onu") and Dukkan.market() and rng.randf() < .4:
		var al: Array = ["sakiz", "cikolata", "gofret", "pil"].filter(func(u: String) -> bool: return Durum.urunler.has(u) and Durum.rafta(u) > 0)
		if not al.is_empty():
			var u: String = al[rng.randi() % al.size()]
			var i := Durum.yuva_bul(u)
			Durum.yuvalar[i]["adet"] = int(Durum.yuvalar[i]["adet"]) - 1
			dukkan.yuva_say(i)
			m.sepet.append(u)
	# gazete standı: sabah gelen gazeteden kapıdan geçerken bir tane alır (bakkalda)
	if Durum.mekan == "bakkal" and m.get_meta("dogal", false) and not m.tip.get("cocuk", false) and int(Durum.olay.get("gazete", 0)) > 0 and (rng.randf() < .28 or m.get_meta("gazete", false)):
		Durum.olay["gazete"] = int(Durum.olay["gazete"]) - 1
		m.sepet.append("gazete")
	# birden çok kasa varsa en kısa sıraya geçer
	var en: OtoKasa = null
	var eb := sira.size() + (1 if kasadaki else 0)
	for o: OtoKasa in oto_kasalar:
		if o.aktif() and o.boy() < eb:
			en = o
			eb = o.boy()
	if en:
		en.ekle(m)
		return
	sira.append(m)
	_sira_diz()


func _sira_diz() -> void:
	for i in sira.size():
		var y: Array[Vector3] = [Musteri.sira_yeri(i)]
		sira[i].git(y)


func _sira_isle(delta: float) -> void:
	if kasadaki == null and kasa.hal == "bos" and not sira.is_empty():
		kasadaki = sira.pop_front()
		kasadaki.hal = "kasa"
		var y: Array[Vector3] = [Musteri.KASA_YER]
		kasadaki.git(y)
		_sira_diz()
	if kasadaki and kasa.hal == "bos" and kasadaki.vardi():
		kasa.baslat(kasadaki)
		# hikâye kişisini kasiyer değil oyuncu karşılar
		if kasadaki.ozel != "" and Durum.mekan != "market" and Durum.kasiyer_acik and Durum.personel.has(ana_kasiyer()):
			arayuz.bildir(Dil.t("%s kasada: %s kasayı sana bıraktı.") % [kasadaki.ad, kasiyer_adi()], Color("b3261e"), 5.5)
		arayuz.soyle(kasadaki, Diyalog.selam(kasadaki, saat()))
		if kasadaki.poset_ister:
			arayuz.balon[kasadaki]["kalici"] = Diyalog.sec("poset", Diyalog.POSET, kasadaki)
	for m: Musteri in sira.duplicate():
		arayuz._balon(m)
		m.sabir -= delta / m.sabir_sure
		if m.sabir <= 0:
			sira.erase(m)
			_sira_diz()
			musteri_kacti(m)
	if kasadaki and kasa.hal != "bos":
		kasadaki.sabir -= delta / m_sure(kasadaki)
		if kasadaki.sabir <= 0:
			var m := kasadaki
			kasadaki = null
			kasa.birak()
			musteri_kacti(m)


func m_sure(m: Musteri) -> float:
	# elle fiyat yazmak ve para üstünü kafadan hesaplamak zaman alır: müşteri daha sabırlı
	var c := 1.6
	if not (Durum.var_mi("barkod") or Durum.mekan == "market"):
		c *= 1.6
	if not Durum.var_mi("ustu"):
		c *= 1.15
	return m.sabir_sure * c


func musteri_kacti(m: Musteri, soz: String = "", _bos: bool = false) -> void:
	gunluk["kacan"] += 1
	Durum.itibar = maxi(0, Durum.itibar - 2)
	for u in m.sepet:
		if Durum.rafta(u) + int(m.kilo.get(u, 1)) - 1 < Veri.kapasite(u):
			var y: Dictionary = Durum.yuvalar[Durum.yuva_bul(u)]
			y["adet"] = int(y["adet"]) + int(m.kilo.get(u, 1))
			dukkan.yuva_say(Durum.yuva_bul(u))
		else:
			Durum.depo[u] = int(Durum.depo.get(u, 0)) + int(m.kilo.get(u, 1))
	m.sepet.clear()
	m.sepeti_bosalt()
	arayuz.soyle(m, soz if soz != "" else Diyalog.sec("kizgin", Diyalog.KIZGIN, m), true)
	Ses.cal("hata")
	m.cik(false)


func musteri_gitti(m: Musteri) -> void:
	if m.arabali:
		dukkan.park_degis(-1)
	arayuz.balon_sil(m)
	musteriler.erase(m)
	m.queue_free()


func urun_yok(m: Musteri, u: String) -> void:
	arayuz.soyle(m, Diyalog.sec("yok", Diyalog.YOK, m) % Veri.URUN[u]["ad"], true)


func raftan_alindi(_u: String) -> void:
	gunluk["alinan"] += 1
	raf.yenile()


## Müşteri ürünü fiyatı yüzünden almadı (alim_karari.gd)
func fiyat_vazgec(m: Musteri, u: String, _neden: String) -> void:
	gunluk["vazgec"] += 1
	if rng.randf() < .4:
		arayuz.soyle(m, Diyalog.sec("pahali", Diyalog.PAHALI, m) % Veri.URUN[u]["ad"])


## Müşteri pahalı bulduğu ürünün yerine daha uygun bir benzerini almaya gidiyor
func ikame_oldu(_m: Musteri, _u: String, _v: String) -> void:
	gunluk["ikame"] += 1


## Her şeyi pahalı buldu, eli boş çıkıyor: kaçan sayılmaz ama mahallede konuşulur
func pahali_cikti(m: Musteri) -> void:
	gunluk["pahali_cikan"] += 1
	Durum.itibar = maxi(0, Durum.itibar - 1)
	m.sepeti_bosalt()
	arayuz.soyle(m, Diyalog.sec("pahali", Diyalog.PAHALI, m) % Veri.URUN[m.son_pahali]["ad"], true)
	m.cik(false)


func raf_doldu(_u: String) -> void:
	Durum.gorulen["raf"] = true


func koli_acildi() -> void:
	pass


func okutuldu(_u: String) -> void:
	Durum.gorulen["okut"] = true
	if Gorsel.kg(_u):
		Durum.gorulen["tarti"] = true


func zarar(k: int, _neden: String) -> void:
	gunluk["zarar"] += k


func satis_bitti(m: Musteri, net: int, kayip: int, hata: bool, veresiye: bool = false, oto: bool = false) -> void:
	if kasadaki == m:
		kasadaki = null
	if not kasiyer_aktif() and not oto:
		if m.kartla:
			Durum.gorulen["temas" if Durum.var_mi("temassiz") else "kart"] = true
		elif not veresiye and kasa.ustu > 0:
			Durum.gorulen["ustu_ip"] = int(Durum.gorulen.get("ustu_ip", -1)) + 1
			Durum.gorulen["nakit"] = true
		if m.poset_ister:
			Durum.gorulen["poset"] = true
	if not veresiye:
		Durum.para += net
	gunluk["ciro"] += net + kayip
	gunluk["zarar"] += kayip
	gunluk["musteri"] += 1
	Durum.say("musteri")
	Durum.say("ekmek", m.sepet.count("ekmek"))
	if m.kartla and not veresiye:
		Durum.say("kart")
	for u in m.sepet:
		gunluk["maliyet"] += Durum.alis(u) * int(m.kilo.get(u, 1))
	if hata:
		gunluk["hata"] += 1
	elif rng.randf() < .5:
		Durum.itibar = mini(100, Durum.itibar + 1)
	arayuz.balon[m]["kalici"] = ""
	if not veresiye:
		arayuz.soyle(m, Diyalog.sec("tesekkur", Diyalog.TESEKKUR, m))
	arayuz.ucan((Dil.t("Deftere ") if veresiye else "+") + Veri.tl(net), Color("ffd27a") if veresiye else Color("9dffb0"), m.kafa() + Vector3(.5, -.1, 0))
	# hızlı ve hatasız hizmete bahşiş: müdavimler ve turistler
	if not hata and not veresiye and m.sabir > .55 and (m.hergunku or m.tip.get("bahsis", false)):
		var b := 100 * (rng.randi_range(2, 6) + net / 4000)
		Durum.para += b
		gunluk["ciro"] += b
		arayuz.ucan(Dil.t("Bahşiş +") + Veri.tl(b), Color("ffe27a"), m.kafa() + Vector3(-.6, .1, 0))
	Ses.cal("mutlu")
	# poşet aldıysa poşetle, almadıysa kendi bez torbasıyla çıkar
	m.torba_al(kasa.poset if not oto and kasa.m == null and not kasiyer_aktif() else m.poset_ister)
	m.cik(true)


# ---------- dokunma
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_parmaklar[e.index] = e.position
			kasa.parmak = _parmaklar.size()
			if e.index == 0 and hal in ["hazirlik", "acik", "kapaniyor", "gece"] and not arayuz.ustunde(e.position):
				if dukkan.gorunum in ["kasa", "odeme", "kart"]:
					kasa.dokun(e.position)
				else:
					raf.dokun(e.position)
		else:
			_parmaklar.erase(e.index)
			kasa.parmak = _parmaklar.size()
			if e.index == 0:
				kasa.birakildi(e.position)
				raf.birakildi(e.position)
	elif e is InputEventScreenDrag and e.index == 0:
		kasa.surukle(e.position)
		raf.surukle(e.position)


func _birak_hepsi() -> void:
	if kasa.tut.has("n"):
		kasa.birakildi(Vector2(-999, -999))
	if raf.tut.has("n"):
		raf.birakildi(Vector2(-999, -999))


## Grafik: 0 pil dostu, 1 dengeli, 2 akıcı
func grafik() -> void:
	var g := Durum.grafik
	if PC.aktif():
		# PC: tam çözünürlük, 60 FPS, kenar yumuşatma ve daha keskin gölge
		Engine.max_fps = [30, 60, 60][g]
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		get_viewport().scaling_3d_scale = 1.0
		get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][g]
		RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096][g], true)
		return
	Engine.max_fps = [24, 30, 60][g]
	if OS.has_feature("mobile") or OS.get_environment("MOBIL_DENE") != "":
		# ısınmayı azaltmak için düşük çözünürlükte çizip büyütür
		get_viewport().scaling_3d_scale = [.6, .75, .9][g]


# ---------- şubeler (hikâye sonrası tycoon)
func sube_ciro(id: String) -> int:
	var v: Dictionary = Veri.SUBE[id]
	var d: Dictionary = Durum.subeler[id]
	return int(int(v["gelir"]) * int(d["raf"]) * (1.0 + .2 * int(d["kisi"])) * (1.0 + .12 * int(d["dekor"])))


func sube_masraf(id: String) -> int:
	var v: Dictionary = Veri.SUBE[id]
	return int(v["kira"]) + int(Durum.subeler[id]["kisi"]) * int(v["gelir"]) * 9 / 10


func sube_maliyet(id: String, ne: String) -> int:
	var f: int = Veri.SUBE[id]["fiyat"]
	return {"raf": f * 12 / 100, "kisi": f * 15 / 100, "dekor": f * 20 / 100}[ne]


## Günün şube kârı: biraz şans payı
func sube_gelir() -> int:
	var t := 0
	for id: String in Durum.subeler:
		var n := int(round((sube_ciro(id) * rng.randf_range(.85, 1.15) - sube_masraf(id)) / 100.0)) * 100
		Durum.subeler[id]["son"] = n
		t += n
	return t


func sube_al(id: String) -> bool:
	var f: int = Veri.SUBE[id]["fiyat"]
	if not Holding.sube_alinabilir() or Durum.subeler.has(id) or Durum.para < f:
		return false
	Durum.para -= f
	Durum.subeler[id] = {"raf": int(Veri.SUBE[id]["raf"]), "kisi": 0, "dekor": 0, "son": 0, "fiyat": "normal", "yelpaze": [], "mudur": {}, "adaylar": []}
	var m := Holding.mahalle_of(id)
	Holding.h()["pay"][m] = 40 if Holding.mega_var(m) else 55
	Holding.aday_uret(self, id)
	olay.rozet_kontrol()
	Ses.cal("mutlu")
	arayuz.bildir(Dil.t("%s artık senin! Kârı her akşam kasaya girer.") % Veri.SUBE[id]["ad"], Color("2c8a55"), 6.0)
	Durum.kaydet()
	return true


func sube_gelistir(id: String, ne: String) -> bool:
	if not Durum.subeler.has(id):
		return false
	var d: Dictionary = Durum.subeler[id]
	var ust: int = {"raf": Veri.SUBE[id]["max"], "kisi": Veri.SUBE_KISI, "dekor": Veri.SUBE_DEKOR}[ne]
	var f := sube_maliyet(id, ne)
	if int(d[ne]) >= ust or Durum.para < f:
		return false
	Durum.para -= f
	d[ne] = int(d[ne]) + 1
	Ses.cal("mutlu")
	Durum.kaydet()
	return true
