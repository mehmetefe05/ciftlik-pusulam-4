extends Node
## Otomatik testler ve ekran görüntüleri.
##   godot --headless -- selftest   : oyun kendi kendine sürer, galeriye girer, çarpar, tur atar
##   godot -- ekran                  : (görüntülü) ekran görüntüleri alır, EKRAN_KLASOR'a yazar

var oyun: Oyun
var hatalar: Array[String] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	oyun = Oyun.new()
	oyun.kayit_kullan = false
	oyun.olaylar_acik = false
	get_parent().add_child.call_deferred(oyun)
	await get_tree().process_frame
	await get_tree().process_frame
	if args.has("ekran"):
		await _ekran()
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
				var p: String = parcalar.pop_front() if not parcalar.is_empty() else "bitti"
				ui.cevapla(p)
				if p == "lastik" and ekran:
					await _bekle(0.8)
					await _cek("%s_inceleme_lastik" % onek)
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
				while not gi.para_masa.bitti_mi() and bek < 15.0:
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
	_kontrol((b["incelenen"] as Array).has("lastik"), "lastikler incelendi")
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
	for k in oyun.gorunumler.size():
		oyun.gorunume_gec(k)
		await _bekle(0.2)
	_kontrol(oyun.ofis_isigi.visible, "ofis görünümünde ışık açık")
	await _ticaret_testi(false)
	oyun.arabaya_bin()
	await _bekle(1.2)
	_kontrol(oyun.mod == "surus" and oyun.kamera.current, "arabaya binildi")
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
