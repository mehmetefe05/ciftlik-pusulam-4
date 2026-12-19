extends Node
## Otomatik testler ve ekran görüntüleri.
##   godot --headless -- selftest   : oyun kendi kendine sürer, galeriye girer, çarpar, tur atar
##   godot -- ekran                  : (görüntülü) ekran görüntüleri alır, EKRAN_KLASOR'a yazar

var oyun: Oyun
var hatalar: Array[String] = []
var inceleme_bulunan := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if OS.get_environment("KALITE") != "":
		Ayar.kalite = int(OS.get_environment("KALITE"))
	oyun = Oyun.new()
	oyun.kayit_kullan = false
	oyun.olaylar_acik = false
	get_parent().add_child.call_deferred(oyun)
	await get_tree().process_frame
	await get_tree().process_frame
	if args.has("ekran"):
		await _ekran()
	elif args.has("surus_olc"):
		await _surus_olc()
	else:
		await _selftest()
	get_tree().quit()


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _kontrol(kosul: bool, metin: String) -> void:
	if kosul:
		print("TEST tamam: ", metin)
	else:
		print("TEST HATA: ", metin)
		hatalar.append(metin)


# ------------------------------------------------------------------ Aşama 2: alım satım
## Arayüz bir cevap bekleyene kadar bekler; beklenen türü döner ("" = görüşme bitti).
func _ui_bekle(sure := 20.0) -> String:
	var gi := oyun.galeri_is
	var t := 0.0
	while t < sure:
		if gi.ui.bekleyen != "":
			await _bekle(0.15)
			return gi.ui.bekleyen
		if not gi.mesgul:
			return ""
		await get_tree().process_frame
		t += get_process_delta_time()
	return "zaman_asimi"


## Görüşmeyi otomatik yürütür. ekran: adım adım ekran görüntüsü alır (ad önekiyle).
func _gorusmeyi_yurut(onek: String, ekran: bool) -> Array:
	var gi := oyun.galeri_is
	var ui := gi.ui
	var adimlar := []
	var parcalar := ["kaporta", "lastik", "ic", "bitti"]
	var teklif_verildi := false
	var cekilen := {}
	while true:
		var tur := await _ui_bekle()
		if tur == "" or tur == "zaman_asimi":
			adimlar.append(tur)
			break
		adimlar.append(tur)
		if ekran and not cekilen.has(tur):
			cekilen[tur] = true
			await _bekle(0.6)
			await _cek("%s_%s" % [onek, tur])
		match tur:
			"bildirim":
				ui.cevapla("Görüş")
			"soru":
				var sec: Variant = ui.son_secenekler[0]
				for tercih in ["incele", "soyle", "tamam"]:
					if ui.son_secenekler.has(tercih):
						sec = tercih
						break
				ui.cevapla(sec)
			"incele":
				# kamerayla arabanın etrafında dön: sol ön, sol yan, sol teker, arka, sağ, ön, tavan
				var ins: AracInceleme = gi.inceleme
				var bulunan := [0]
				ins.bulundu.connect(func(_s: String) -> void: bulunan[0] += 1)
				# [açı, eğim, gövdeden uzaklık]: açı -PI/2 sol yan, PI ön, 0 arka, PI/2 sağ yan
				var bakislar := [[-2.3, 0.3, 2.6], [-1.57, 0.15, 1.6], [-1.95, 0.0, 0.8], [-1.57, 0.25, 0.7], [0.0, 0.3, 2.0],
					[1.57, 0.15, 1.6], [1.15, 0.0, 0.8], [1.57, 0.25, 0.7], [3.14, 0.15, 0.8], [2.8, 0.1, 1.0], [0.4, 1.1, 1.6]]
				for k in bakislar.size():
					ins.bak(bakislar[k][0], bakislar[k][1], bakislar[k][2])
					await _bekle(1.1)
					if ekran and k == 2:
						await _cek("%s_inceleme_lastik" % onek)
				if ekran:
					# önden yakından bakış: kaputtaki ve tampondaki kusurlar parlar
					ins.bak(3.0, 0.15, 0.8)
					await _bekle(1.0)
					await _cek("%s_inceleme_on" % onek)
				parcalar.clear()
				inceleme_bulunan = bulunan[0]
				ui.cevapla("bitti")
			"pazarlik":
				if adimlar.count("pazarlik") > 6:
					ui.cevapla("vazgec")
				elif not teklif_verildi:
					teklif_verildi = true
					ui.cevapla("teklif")
				else:
					ui.cevapla("kabul")
			"odeme":
				var tutar: int = ui.get_meta("odeme_tutar")
				while ui.masadaki + 10000 <= tutar and tutar >= 10000:
					ui.para_koy(10000)
				while ui.masadaki + 1000 <= tutar:
					ui.para_koy(1000)
				while ui.masadaki + 100 <= tutar:
					ui.para_koy(100)
				await _bekle(0.5)
				if ekran:
					await _cek("%s_odeme_sayildi" % onek)
				ui.cevapla("ver" if ui.masadaki == tutar else "vazgec")
			"sayma":
				ui.hepsini_say()
				var bek := 0.0
				while not gi.para_masa.bitti_mi() and bek < 40.0:
					await _bekle(0.1)
					bek += 0.1
				if ekran:
					await _cek("%s_sayma_bitti" % onek)
				var anlasilan: int = gi.get_meta("son_anlasma", 0)
				ui.cevapla("eksik" if ui.makine < anlasilan else "tamam")
			"imza":
				ui.imza_alani.otomatik_imza()
				await _bekle(0.1)
				if ekran:
					await _cek("%s_imza_atildi" % onek)
				ui.cevapla("imzala")
			"fiyat":
				ui.cevapla("tamam")
			"liste":
				ui.cevapla("kapat")
	return adimlar


func _ticaret_testi(ekran: bool) -> void:
	var gi := oyun.galeri_is
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# satıcı: ucuz bir araç, acil paraya ihtiyacı olan
	var a := AracVeri.uret(rng, 2700, AracVeri.SATICILAR[0])
	var para0 := oyun.para
	gi.satici_gorusmesi({"tip": AracVeri.SATICILAR[0], "arac": a})
	var adimlar := await _gorusmeyi_yurut("12_alis", ekran)
	print("satıcı adımları: ", adimlar, " sonuç: ", gi.son_sonuc)
	_kontrol(gi.son_sonuc == "alindi", "satıcıdan araç alındı (%s)" % gi.son_sonuc)
	if gi.son_sonuc != "alindi":
		return
	_kontrol(adimlar.has("incele") and adimlar.has("pazarlik") and adimlar.has("odeme") and adimlar.has("imza"),
		"göz kontrolü, pazarlık, ödeme ve imza adımları geçildi")
	var b: Dictionary = gi.araclar[0]
	_kontrol(oyun.para == para0 - int(b["alis"]), "kasadan ödendi (₺ %d)" % int(b["alis"]))
	_kontrol(gi.kartlar.has(int(b["yer"])) and int(b["ilan"]) > 0, "araç sahada, fiyat kartı asılı (₺ %d)" % int(b["ilan"]))
	_kontrol((b["incelenen"] as Array).has("lastik") and (b["incelenen"] as Array).has("kaporta"),
		"kamerayla dönülünce lastik ve kaporta incelendi (%s)" % str(b["incelenen"]))
	var gorulen := 0
	for kus: Dictionary in b["kusurlar"]:
		if kus["gorulur"]:
			gorulen += 1
	print("inceleme: bulunan satır %d, görülebilir kusur %d, bilinen %s" % [inceleme_bulunan, gorulen, str(b["bilinen"])])
	if ekran:
		oyun.gorunume_gec(0)
		await _bekle(0.8)
		await _cek("13_saha_fiyat_karti")
	# alıcı: dolandırıcı (para sayma makinesinde eksik ya da sahte çıkmalı)
	var para1 := oyun.para
	gi.alici_gorusmesi({"tip": AracVeri.ALICILAR[7]})
	adimlar = await _gorusmeyi_yurut("14_satis", ekran)
	print("alıcı adımları: ", adimlar, " sonuç: ", gi.son_sonuc, " anlaşma: ", gi.get_meta("son_anlasma", 0))
	_kontrol(gi.son_sonuc == "satildi", "araç alıcıya satıldı (%s)" % gi.son_sonuc)
	_kontrol(adimlar.has("sayma") and adimlar.has("imza"), "para sayma ve imza adımları geçildi")
	_kontrol(gi.araclar.is_empty(), "satılan araç sahadan kalktı")
	_kontrol(oyun.para == para1 + int(gi.get_meta("son_anlasma", 0)), "eksik para fark edildi, kasaya tam girdi (₺ %d)" % (oyun.para - para1))


## Sürüş fiziğinin ölçümleri (geliştirme için): ivmelenme, fren, viraj, el freni.
func _surus_olc() -> void:
	var a := oyun.arac
	oyun.hud.kontroller.set_process(false)
	var bos := Vector3(2000, 0, 0)
	# 0-100
	a.konumla(bos, 0.0)
	a.gaz = 1.0
	var t := 0.0
	var t60 := -1.0
	while a.km_saat() < 100.0 and t < 40.0:
		await get_tree().physics_frame
		t += 1.0 / 30.0
		if t60 < 0 and a.km_saat() >= 60.0:
			t60 = t
	print("OLC 0-60: %.1f sn  0-100: %.1f sn  vites=%d devir=%d" % [t60, t, a.vites, a.devir])
	# fren 100-0
	a.gaz = 0.0
	a.fren = 1.0
	var p0 := a.global_position
	t = 0.0
	while a.hiz > 0.3 and t < 20.0:
		await get_tree().physics_frame
		t += 1.0 / 30.0
	print("OLC 100-0 fren mesafesi: %.1f m (%.1f sn)" % [(a.global_position - p0).length(), t])
	a.fren = 0.0
	# sabit hızda tam direksiyon: 30, 60, 90 km/s
	for hedef_kmh in [30.0, 60.0, 90.0]:
		a.konumla(bos + Vector3(0, 0, 400), 0.0)
		a.hiz = hedef_kmh / 3.6
		a.direksiyon_girdi = 0.0
		for i in 20:
			await get_tree().physics_frame
		a.direksiyon_girdi = 1.0
		var en_yatis := 0.0
		for i in 120:
			# hızı sabit tut
			a.gaz = 1.0 if a.km_saat() < hedef_kmh else 0.0
			await get_tree().physics_frame
			en_yatis = maxf(en_yatis, absf(a.model.rotation.z))
		var beta := rad_to_deg(atan2(a.yanal, maxf(absf(a.hiz), 0.1)))
		print("OLC %d km/s tam sağ: teker açısı %.1f°, yanal ivme %.2f g, dönüş yarıçapı %.1f m, kayma %.1f°, gövde yatışı %.2f°" % [
			int(hedef_kmh), rad_to_deg(absf(a.direksiyon)), absf(a._ay) / 9.81, absf(a.hiz / a.yaw_hiz) if absf(a.yaw_hiz) > 0.01 else 0.0, beta,
			rad_to_deg(en_yatis)])
		a.direksiyon_girdi = 0.0
		a.gaz = 0.0
	# yüksek hızda ani direksiyon ve bırakma: kararlılık
	a.konumla(bos + Vector3(0, 0, 800), 0.0)
	a.hiz = 100.0 / 3.6
	a.direksiyon_girdi = 1.0
	for i in 15:
		await get_tree().physics_frame
	a.direksiyon_girdi = 0.0
	for i in 60:
		await get_tree().physics_frame
	print("OLC 100 km/s ani direksiyon sonrası: yaw hızı %.3f rad/s, kayma %.1f° (sıfıra yakın olmalı)" % [a.yaw_hiz, rad_to_deg(atan2(a.yanal, a.hiz))])
	# el freni ile kaydırma
	a.konumla(bos + Vector3(0, 0, 1200), 0.0)
	a.hiz = 50.0 / 3.6
	a.direksiyon_girdi = 1.0
	a.el_freni = true
	var en_beta := 0.0
	for i in 30:
		await get_tree().physics_frame
		en_beta = maxf(en_beta, absf(rad_to_deg(atan2(a.yanal, maxf(absf(a.hiz), 0.5)))))
	a.el_freni = false
	a.direksiyon_girdi = 0.0
	print("OLC 50 km/s el freni + direksiyon: en büyük kayma açısı %.1f°, hız %.0f km/s" % [en_beta, a.km_saat()])
	# geri vites
	a.konumla(bos + Vector3(0, 0, 1600), 0.0)
	a.fren = 1.0
	for i in 90:
		await get_tree().physics_frame
	print("OLC frene basılı 3 sn: hız %.1f km/s, vites %d" % [a.hiz * 3.6, a.vites])
	a.fren = 0.0


## Tabletteki gibi bir parmak dokunuşu gönderir (fare değil, ekran dokunuşu).
func _dokun(c: Control) -> void:
	# arayüz koordinatını pencere (dokunma) koordinatına çevir
	var orta := c.get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = orta
	t.pressed = true
	Input.parse_input_event(t)
	await _bekle(0.1)
	var t2 := InputEventScreenTouch.new()
	t2.index = 0
	t2.position = orta
	t2.pressed = false
	Input.parse_input_event(t2)
	await _bekle(0.2)


func _git(noktalar: Array, sure: float) -> bool:
	var op := OtoPilot.new(oyun.arac, noktalar, sure, false)
	op.bitis_yaricap = 3.0
	oyun._oto_pilot = op
	var t := 0.0
	while t < sure and not op.hedefe_vardi:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	oyun._oto_pilot = null
	oyun.arac.gaz = 0.0
	oyun.arac.fren = 1.0
	await _bekle(0.8)
	oyun.arac.fren = 0.0
	return op.hedefe_vardi


func _selftest() -> void:
	print("SELFTEST başladı")
	oyun.hud.kontroller.set_process(false)  # girdileri otomatik pilot verir
	_kontrol(oyun.kasaba.veri["binalar"].size() > 80, "kasaba yüklendi (%d bina)" % oyun.kasaba.veri["binalar"].size())
	_kontrol(oyun.arac.model.tekerler.size() == 4, "pikabın 4 tekeri var")
	# 1) galerinin önüne sür
	var g: Dictionary = oyun.kasaba.yer("galeri1")
	var pk := Vector2(g["park"][0], g["park"][1])
	var vardi := await _git([Vector2(-176, -2.0), Vector2(g["kapi"][0], 4.0), pk], 25.0)
	_kontrol(vardi, "araç galerinin önüne sürüldü")
	await _bekle(0.3)
	_kontrol(oyun._bolge == "galeri1", "galeri bölgesi algılandı")
	_kontrol(oyun.hud.eylem_dugme.visible, "'Park et ve galeriye gir' düğmesi göründü")
	# 2) galeriye gir, görünümleri dolaş, arabaya bin
	oyun.galeriye_gir()
	await _bekle(1.2)
	_kontrol(oyun.mod == "galeri", "galeri görünümüne geçildi")
	_kontrol(oyun.sabit_kamera.current, "sabit kamera etkin")
	_kontrol(not oyun.hud.kontroller.is_processing_input() and not oyun.arac.is_physics_processing(),
		"galeride araba tuşları ve sürüş fiziği kapalı")
	for k in oyun.gorunumler.size():
		oyun.gorunume_gec(k)
		await _bekle(0.2)
	_kontrol(oyun.ofis_isigi.visible, "ofis görünümünde ışık açık")
	# gerçek parmak dokunuşu: tablet gibi ekrana dokunup arayüz düğmesine basılabilmeli
	oyun.gorunume_gec(0)
	await _bekle(0.2)
	await _dokun(oyun.hud.gorunum_dugmeleri[2])
	_kontrol(oyun.gorunum_i == 2, "dokunmatik ekranda 'Ofis' düğmesi çalıştı")
	await _dokun(oyun.hud.gorunum_dugmeleri[0])
	_kontrol(oyun.gorunum_i == 0, "dokunmatik ekranda 'Saha' düğmesi çalıştı")
	await _ticaret_testi(false)
	# büyük tutar: 10.000'lik paket makinede sayılır, kâğıdın üstüne konan para kâğıdın altına girmez
	var pm := oyun.galeri_is.para_masa
	pm.sayma_kur([{"tur": "paket", "deger": 100}, {"tur": "deste", "deger": 100}, {"tur": "tek", "deger": 100}])
	await _bekle(0.5)
	pm.hepsini_besle()
	var bk := 0.0
	while not pm.bitti_mi() and bk < 20.0:
		await _bekle(0.1)
		bk += 0.1
	_kontrol(pm.toplam == 11100, "paket, deste ve tek banknot sayıldı (₺ %d)" % pm.toplam)
	_kontrol(pm.zemin(pm.masa + Vector3(-0.05, 0, 0.02)) > pm.masa.y, "kâğıdın üstü masadan yüksek")
	pm.temizle()
	pm.odeme_kur()
	for k in 7:
		pm.ekle(1000)
	await _bekle(0.6)
	var en_yuksek := 0.0
	for o: Dictionary in pm.ogeler:
		en_yuksek = maxf(en_yuksek, (o["n"] as Node3D).global_position.y - pm.masa.y)
	_kontrol(en_yuksek < 0.05, "ödemede para masaya oturdu, havada değil (en yüksek %.3f m)" % en_yuksek)
	pm.temizle()
	oyun.arabaya_bin()
	await _bekle(1.2)
	_kontrol(oyun.mod == "surus" and oyun.kamera.current, "arabaya binildi")
	_kontrol(oyun.hud.kontroller.is_processing_input() and oyun.arac.is_physics_processing(), "binince tuşlar ve fizik açıldı")
	oyun.hud.kontroller.set_process(false)  # girdileri yine test verir
	# 3) çarpma testi: binaya doğru hızlan
	var carpma := [0]
	oyun.arac.carpti.connect(func(_s: float) -> void: carpma[0] += 1)
	oyun.arac.konumla(Vector3(-60, 0, 3.0), PI)  # güneye, binalara doğru
	oyun.arac.gaz = 1.0
	await _bekle(4.0)
	oyun.arac.gaz = 0.0
	_kontrol(carpma[0] > 0, "binaya çarpınca çarpma algılandı (%d)" % carpma[0])
	var p := oyun.arac.global_position
	_kontrol(p.z < 9.5, "araç binanın içinden geçmedi (z=%.1f)" % p.z)
	# 4) kasabada tur: ilerleme ve takılma
	oyun.arac.konumla(Vector3(-140, 0, 2.5), -PI / 2)
	var op := OtoPilot.new(oyun.arac, OtoPilot.TUR, 40.0)
	oyun._oto_pilot = op
	await op.bitti
	oyun._oto_pilot = null
	_kontrol(op.i >= 6, "tur testinde %d yol noktası geçildi" % op.i)
	# 5) tepe yolunda yükseklik
	oyun.arac.konumla(Vector3(168, 0, -165), PI)
	await _bekle(0.3)
	_kontrol(oyun.arac.global_position.y > 2.0, "tepe yolunda araç yerden yükseldi (y=%.1f)" % oyun.arac.global_position.y)
	# 6) saat ilerliyor
	_kontrol(oyun.dakika > Oyun.ACILIS, "oyun saati ilerliyor")
	if hatalar.is_empty():
		print("SELFTEST OK")
	else:
		print("SELFTEST HATALI: ", hatalar)


func _cek(ad: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var cagri := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ucgen := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("CIZIM %s çağrı=%d üçgen=%d" % [ad, cagri, ucgen])
	var klasor := OS.get_environment("EKRAN_KLASOR")
	if klasor == "":
		klasor = "user://"
	var img := get_viewport().get_texture().get_image()
	img.save_png(klasor.path_join(ad + ".png"))
	print("EKRAN ", ad)


func _ekran() -> void:
	oyun.hud.kontroller.set_process(false)
	Ayar.fps_goster = false
	Ayar.kalite = int(OS.get_environment("KALITE")) if OS.get_environment("KALITE") != "" else 2
	oyun._kalite()
	oyun.dakika = 9.5 * 60
	oyun.ortam.saat_ayarla(9.5)
	await _bekle(1.0)
	# 1) sürüş: galeriye doğru giderken
	var op := OtoPilot.new(oyun.arac, [Vector2(-178, -2.5)], 30.0, false)
	oyun._oto_pilot = op
	await _bekle(2.5)
	await _cek("01_surus_ana_cadde")
	oyun._oto_pilot = null
	# 2) galerinin önü
	var g: Dictionary = oyun.kasaba.yer("galeri1")
	await _git([Vector2(g["kapi"][0], 4.0), Vector2(g["park"][0], g["park"][1])], 20.0)
	await _bekle(1.0)
	await _cek("02_galeri_onu")
	# 3) galeri görünümleri
	oyun.galeriye_gir()
	await _bekle(1.2)
	var adlar := ["03_galeri_saha", "04_galeri_giris", "05_galeri_ofis", "05b_galeri_masa"]
	for k in oyun.gorunumler.size():
		oyun.gorunume_gec(k)
		await _cek(adlar[k] if k < adlar.size() else "05_galeri_%d" % k)
	if OS.get_environment("GALERI_SADECE") != "":
		await _ticaret_testi(true)
		return
	await _ticaret_testi(true)
	oyun.arabaya_bin()
	await _bekle(1.0)
	oyun.hud.kontroller.set_process(false)
	# 4) meydan
	oyun.arac.konumla(Vector3(-75, 0, 2.5), -PI / 2)
	var tur := OtoPilot.new(oyun.arac, OtoPilot.TUR, 30.0)
	tur.i = 1
	oyun._oto_pilot = tur
	await _bekle(4.6)
	await _cek("06_meydan")
	oyun._oto_pilot = null
	# 5) oto pazarı: araç modelleri yakından
	oyun.arac.konumla(Vector3(117.5, 0, 128), PI)
	oyun.arac.gaz = 0
	oyun.kamera.bakis_aci = PI * 0.62
	await _bekle(1.5)
	await _cek("07_oto_pazari")
	oyun.kamera.bakis_aci = 0
	# 6) tepedeki villa yolu, akşam
	oyun.dakika = 18.5 * 60
	oyun.ortam.saat_ayarla(18.5)
	oyun.arac.konumla(Vector3(150, 0, -130), PI * 0.85)
	oyun._oto_pilot = OtoPilot.new(oyun.arac, [Vector2(168, -165), Vector2(180, -200)], 20.0, false)
	await _bekle(3.0)
	await _cek("08_villa_yolu_aksam")
	oyun._oto_pilot = null
	oyun.dakika = 10 * 60
	oyun.ortam.saat_ayarla(10)
	# 7) direksiyon kontrolü ve ayarlar
	Ayar.kontrol = "direksiyon"
	Ayar.degisti.emit()
	oyun.arac.konumla(Vector3(-100, 0, -2.5), PI / 2)
	await _bekle(1.0)
	await _cek("09_direksiyon_kontrolu")
	Ayar.kontrol = "oklar"
	Ayar.degisti.emit()
	oyun.hud.ayar_panel.visible = true
	await _cek("10_ayarlar")
	oyun.hud.ayar_panel.visible = false
	# 8) düşük kalite ile aynı sahne
	Ayar.kalite = 0
	oyun._kalite()
	oyun.arac.konumla(Vector3(-60, 0, -2.5), PI / 2)
	await _bekle(1.2)
	await _cek("11_dusuk_kalite")
