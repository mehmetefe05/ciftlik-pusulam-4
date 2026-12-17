extends Node
## Otomatik test ve ekran görüntüsü: oyunu gerçek ekran dokunuşlarıyla oynar.

var main: Node
var mod := "test"
var hatalar := 0
var adim := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(.5).timeout
	if mod == "test":
		await test()
	else:
		await ekranlar()


func ol(k: bool, ad: String) -> void:
	adim += 1
	print(("  tamam  " if k else "  HATA   ") + ad)
	if not k:
		hatalar += 1


func bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func kare(n: int = 2) -> void:
	for i in n:
		await get_tree().process_frame


func _ol(p: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * p


func bas(p: Vector2, b: bool, ix: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = ix
	e.position = _ol(p)
	e.pressed = b
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func kaydir(p: Vector2, q: Vector2, n: int = 8) -> void:
	bas(p, true)
	await kare(1)
	for i in range(1, n + 1):
		var e := InputEventScreenDrag.new()
		e.index = 0
		e.position = _ol(p.lerp(q, float(i) / n))
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await kare(1)
	bas(q, false)
	await kare(1)


func tikla(p: Vector2) -> void:
	bas(p, true)
	await kare(2)
	bas(p, false)
	await kare(2)


func dugme(b: Control) -> void:
	await tikla(b.get_global_rect().get_center())


func bul(ad: String) -> Button:
	return main.arayuz.find_children(ad, "Button", true, false).back()


func ekr(v: Vector3) -> Vector2:
	return main.dukkan.cam.unproject_position(v)


## Bütün kolileri gerçek sürüklemeyle rafa dizer
func raf_diz(v: String, dene: bool = false) -> void:
	await dugme(main.arayuz.gez[v])
	await bekle(.5)
	for t in 60:
		var k: Dictionary = main._ilk_koli(v)
		if k.is_empty():
			break
		var u: String = k["u"]
		var i := Durum.yuva_bul(u)
		var once := int(Durum.yuvalar[i]["adet"])
		var dp := int(Durum.depo[u])
		var p := ekr((k["kok"] as Node3D).to_global(Vector3(0, .16, .1)))
		var t3: Transform3D = main.dukkan.yuva_yeri(i)
		var q := ekr(t3.origin + Vector3(0, .18, 0))
		if dene:
			var bulunan: Dictionary = main.raf.koli_bul(p)
			ol(not bulunan.is_empty() and bulunan["u"] == u, "koli dokunuşu doğru ürünü tutuyor: " + u)
			ol(main.raf.yuva_bul(q) == i, "raf gözü dokunuşu doğru: " + u)
		await kaydir(p, q, 5)
		await bekle(.36)
		var f := int(Durum.yuvalar[Durum.yuva_bul(u)]["adet"]) - once
		if dene or f <= 0:
			ol(f > 0 and dp - int(Durum.depo[u]) == f, "rafa dizildi: %s +%d" % [u, f])
		if f <= 0:
			break


func okut_hepsi() -> void:
	var ks: Kasa = main.kasa
	await bekle(1.05)
	for g in 24:
		if ks.hal != "okut" or ks.kalan() == 0:
			break
		for e in ks.esya:
			if not e["okundu"]:
				var b: Vector3 = Veri.URUN[e["u"]]["b"]
				var p := ekr((e["n"] as Node3D).position + Vector3(0, b.y / 2, 0))
				var y := ks._yakin_esya(p)
				if y.is_empty() or y["okundu"]:
					ol(false, "bantta dokunuş boşa gitti: " + e["u"])
				await kaydir(p, p + Vector2(ekr(Vector3(.7, 1, 0)).x - p.x, 0), 7)
				break
		await bekle(.42)


## Kasadaki müşteriyi baştan sona hallet. yanlis: önce eksik para üstü dener
func musteriyi_bitir(yanlis: bool = false) -> void:
	var ks: Kasa = main.kasa
	var m: Musteri = ks.m
	await okut_hepsi()
	if ks.hal != "okut":
		return
	if m.poset_ister:
		await tikla(ekr(Kasa.POSETLIK + Vector3(0, .15, 0)))
		ol(ks.poset, "poşet verildi")
		await bekle(.4)
	var top := Veri.POSET_UCRETI if ks.poset else 0
	for u in m.sepet:
		top += int(Veri.URUN[u]["satis"])
	if top != ks.toplam:
		ol(false, "kasa toplamı yanlış: %d / %d" % [ks.toplam, top])
	var para := Durum.para
	await bekle(.1)
	await dugme(main.arayuz.ana)
	if ks.hal == "kart":
		ol(main.arayuz.posp.visible, "POS açıldı: " + Veri.tl(top))
		for c in str(top):
			await dugme(bul("tus" + c))
		await dugme(bul("onay"))
	elif ks.hal == "nakit" and ks.ustu > 0:
		await bekle(.55)
		if yanlis:
			await dugme(main.arayuz.ver_b)
			ol(ks.hal == "nakit" and ks.hata, "eksik para üstü kabul edilmedi")
		for v in Veri.bozdur(ks.ustu):
			var n := ks.tabla_toplam()
			var h := ks.cekmece.position + ks.hucre(Veri.PARALAR.find(v)) + Vector3(0, -.05, 0)
			await tikla(ekr(h))
			if ks.tabla_toplam() - n != v:
				ol(false, "çekmecede yanlış para: %d" % v)
			await bekle(.05)
		ol(ks.tabla_toplam() == ks.ustu, "para üstü tamam: " + Veri.tl(ks.ustu))
		await dugme(main.arayuz.ver_b)
	else:
		await bekle(1.3)
	await kare(3)
	ol(Durum.para - para == top, "satış kasaya girdi: " + Veri.tl(top))


func test() -> void:
	print("SELFTEST başladı")
	Engine.time_scale = 2.0
	for u: String in Veri.DUZEN:
		ol(Veri.kapasite(u) >= 4, "%s kapasite %d" % [u, Veri.kapasite(u)])
	ol(Veri.tl(123450) == "1.234,50 TL" and Veri.tl(-5000) == "-50 TL", "para yazımı")
	var t := 0
	for v in Veri.bozdur(38675):
		t += v
	ol(t == 38675, "bozdurma")
	await dugme(bul("oyna"))
	await bekle(.5)
	ol(main.hal == "hazirlik" and main.dukkan.gorunum == "raf", "oyun hazırlıkla açıldı")
	await raf_diz("raf", true)
	await raf_diz("dolap", true)
	ol(main.raf.bekleyen("raf") == 0 and main.raf.bekleyen("dolap") == 0, "bütün gözler dolu")
	# gözleri değiştir
	await dugme(main.arayuz.gez["raf"])
	await bekle(.4)
	var a: String = Durum.yuvalar[0]["urun"]
	var b: String = Durum.yuvalar[3]["urun"]
	await kaydir(ekr(main.dukkan.yuva_yeri(0).origin + Vector3(0, .15, 0)), ekr(main.dukkan.yuva_yeri(3).origin + Vector3(0, .15, 0)))
	ol(Durum.yuvalar[0]["urun"] == b and Durum.yuvalar[3]["urun"] == a, "raf düzeni değiştirildi")
	# kayıt
	Durum.kaydet()
	var once := JSON.stringify([Durum.para, Durum.yuvalar, Durum.depo])
	Durum.sifirla()
	ol(Durum.yukle() and JSON.stringify([Durum.para, Durum.yuvalar, Durum.depo]) == once, "kaydet/yükle aynı")
	await dugme(main.arayuz.ana)
	await bekle(.4)
	ol(main.hal == "acik" and main.dukkan.gorunum == "kasa", "kepenk kalktı")
	# nakit ve kart ayrı ayrı
	main._dogum = 999
	for k: Array in [[["makarna", "deterjan", "sut"], false, true], [["ekmek", "ekmek", "su", "yumurta", "cips"], true, false], [["cikolata"], false, false]]:
		main.musteri_gelsin({"tip": Veri.TIPLER[1], "liste": k[0], "kart": k[1], "poset": k[2]})
		for w in 300:
			if main.kasa.hal == "okut":
				break
			await bekle(.1)
		ol(main.kasa.hal == "okut", "müşteri kasaya geldi")
		await musteriyi_bitir(not k[1] and k[2])
		await bekle(.5)
	# fazla para üstü: zarar yazılır
	main.musteri_gelsin({"tip": Veri.TIPLER[3], "liste": ["cay"], "kart": false, "poset": false})
	for w in 300:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)
	await okut_hepsi()
	main.kasa.rng.seed = 1
	await dugme(main.arayuz.ana)
	await bekle(.6)
	if main.kasa.hal == "nakit" and main.kasa.ustu > 0:
		var pr := Durum.para
		for v in Veri.bozdur(main.kasa.ustu) + [500]:
			main.kasa.para_koy(v, Vector3.ZERO)
		await dugme(main.arayuz.ver_b)
		await kare(3)
		ol(Durum.para - pr == 11800 - 500, "fazla para üstü zarar yazıldı")
	# sabrı biten müşteri malı bırakıp gider
	await bekle(.5)
	var su := int(Durum.yuvalar[Durum.yuva_bul("salca")]["adet"])
	var kc := int(main.gunluk["kacan"])
	var kz: Musteri = main.musteri_gelsin({"tip": Veri.TIPLER[4], "liste": ["salca"], "kart": false, "poset": false})
	for w in 300:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)
	await bekle(.8)
	kz.sabir = .001
	await bekle(.4)
	ol(main.kasa.hal == "bos" and int(main.gunluk["kacan"]) == kc + 1 and int(Durum.yuvalar[Durum.yuva_bul("salca")]["adet"]) == su, "sabrı biten gitti, ürün rafa döndü")
	main.gunluk["kacan"] = kc
	# dar ekran (tablet 4:3)
	var eski: Vector2i = get_window().size
	get_window().size = Vector2i(1600, 1200)
	await kare(4)
	var s: Vector2 = get_viewport().get_visible_rect().size
	for n: String in ["kasa", "raf", "dolap"]:
		main.sahne(n)
		await bekle(.5)
		var nk: Array = [Vector3(-1.9, .95, 0), Vector3(1.9, .95, 0)] if n == "kasa" else []
		if n != "kasa":
			for i in 20:
				if main.raf.gorunum(Durum.yuvalar[i]["urun"]) == n:
					nk.append(main.dukkan.yuva_yeri(i).origin)
		var ic := true
		for p: Vector3 in nk:
			ic = ic and Rect2(Vector2.ZERO, s).has_point(ekr(p))
		ol(ic, "tablet ekranında sığıyor: " + n)
	get_window().size = eski
	await kare(4)
	main.sahne("kasa")
	# günün geri kalanını oyna
	main._dogum = 0.5
	Engine.time_scale = 4.0
	var sonra := 0.0
	var tasan := 0
	for w in 6000:
		if main.hal == "bitti":
			break
		if main.kasa.hal == "okut":
			await musteriyi_bitir()
		elif main.hal == "acik" and sonra > 12.0 and main.kasadaki == null:
			sonra = 0.0
			await raf_diz("raf")
			await raf_diz("dolap")
			await dugme(main.arayuz.gez["kasa"])
		for m: Musteri in main.arayuz.balon:
			var pn: Control = main.arayuz.balon[m]["p"]
			if pn.visible and not Rect2(Vector2(-1, -1), get_viewport().get_visible_rect().size + Vector2(2, 2)).encloses(pn.get_global_rect()):
				tasan += 1
		sonra += .1
		await bekle(.1)
	ol(main.hal == "bitti", "gün bitti")
	ol(tasan == 0, "balonlar ekran içinde")
	var g: Dictionary = main.gunluk
	print("  gün özeti: ", g, " para ", Durum.para, " yıldız ", Durum.yildiz, "")
	ol(int(g["musteri"]) >= 5, "en az 5 müşteriye satış: %d" % g["musteri"])
	ol(Durum.gun == 2 and Durum.para >= 0, "2. güne geçildi")
	await bekle(1.5)
	await dugme(bul("devam"))
	await bekle(.4)
	ol(main.hal == "hazirlik" and main._ilk_koli("dolap") != {}, "ertesi sabah yeni koliler geldi")
	print("SELFTEST %s: %d adım, %d hata" % ["OK" if hatalar == 0 else "BAŞARISIZ", adim, hatalar])
	get_tree().quit(0 if hatalar == 0 else 1)


# ---------- ekran görüntüleri
func cek(ad: String) -> void:
	await kare(6)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var y := OS.get_environment("EKRAN_KLASOR")
	im.save_png((y if y != "" else "user://") + "/" + ad + ".png")
	print("EKRAN ", ad)


func ekranlar() -> void:
	var sadece := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sadece="):
			sadece = a.trim_prefix("sadece=")
	await cek("0_menu")
	await dugme(bul("oyna"))
	await bekle(.8)
	await cek("1_raflar_sabah")
	for v: String in ["raf", "dolap"]:
		for k: Dictionary in main.raf.koli[v]:
			if k["u"] != "" and main.raf.koli[v].find(k) % 2 == 0:
				main.raf.koli_ac(k)
	for i in 20:
		Durum.yuvalar[i]["adet"] = maxi(int(Durum.yuvalar[i]["adet"]), int(Veri.kapasite(Durum.yuvalar[i]["urun"]) * (.5 if i % 3 == 0 else 1.0)))
		main.dukkan.yuva_say(i)
	Durum.yuvalar[4]["adet"] = 0
	main.dukkan.yuva_say(4)
	await bekle(.5)
	var ek: Dictionary = main.raf.koli["raf"][0]
	var p := ekr((ek["kok"] as Node3D).to_global(Vector3(0, .16, .1)))
	bas(p, true)
	await kare(2)
	var e := InputEventScreenDrag.new()
	e.position = _ol(p.lerp(ekr(main.dukkan.yuva_yeri(Durum.yuva_bul(ek["u"])).origin), .8))
	Input.parse_input_event(e)
	await cek("2_raf_dizme")
	bas(Vector2(5, 5), false)
	main.sahne("dolap")
	await bekle(.5)
	await cek("3_dolap_ekmek")
	for i in 20:
		Durum.yuvalar[i]["adet"] = Veri.kapasite(Durum.yuvalar[i]["urun"])
		main.dukkan.yuva_say(i)
	main.ana_dugme()
	main._dogum = 999
	var l := [["makarna", "cay", "sut", "cips"], ["ekmek", "yogurt"], ["gazoz", "cikolata"], ["deterjan", "biskuvi"], ["salca", "yumurta"]]
	for i in 5:
		main.musteri_gelsin({"tip": Veri.TIPLER[[0, 1, 3, 4, 2][i]], "liste": l[i], "kart": false, "poset": i == 0})
		await bekle(2.4)
	for w in 200:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)
	await bekle(1.2)
	main.zaman = Veri.GUN_SURE * .3
	await cek("4_kasa")
	for k in 2:
		for it in main.kasa.esya:
			if not it["okundu"]:
				main.kasa._okut(it)
				main.kasa._torbaya(it)
				break
		await bekle(.3)
	main.kasa.poset_ekle()
	await bekle(.5)
	await cek("5_okutma")
	for it in main.kasa.esya:
		if not it["okundu"]:
			main.kasa._okut(it)
			main.kasa._torbaya(it)
	await bekle(.6)
	main.kasa.rng.seed = 3
	main.kasa.odeme_al()
	if main.kasa.ustu == 0:
		print("UYARI: tam para")
	await bekle(.8)
	for v in Veri.bozdur(main.kasa.ustu).slice(0, -1):
		main.kasa.para_koy(v, main.kasa.cekmece.position)
	await bekle(.4)
	await cek("6_para_ustu")
	main.kasa.para_koy(Veri.bozdur(main.kasa.ustu).back(), main.kasa.cekmece.position)
	await bekle(.3)
	main.kasa.ustu_ver()
	await bekle(1.0)
	for w in 200:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)
	main.kasa.m.kartla = true
	for it in main.kasa.esya:
		main.kasa._okut(it)
		main.kasa._torbaya(it)
	await bekle(.5)
	main.zaman = Veri.GUN_SURE * .93
	main.kasa.odeme_al()
	main.arayuz.pos_tus("8")
	await bekle(.3)
	await cek("7_pos_aksam")
	main.kasa.pos_onay(main.kasa.toplam)
	main.gunluk["ciro"] = 98000
	main.gunluk["maliyet"] = 64000
	main.gunluk["musteri"] = 14
	for m: Musteri in main.musteriler.duplicate():
		main.sira.erase(m)
		main.musteri_gitti(m)
	main.kasadaki = null
	main.gun_sonu()
	await bekle(1.4)
	await cek("8_gun_sonu")
	get_tree().quit()
