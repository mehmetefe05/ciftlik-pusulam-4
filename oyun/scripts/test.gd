extends Node
## Otomatik test ve ekran görüntüsü: oyunu gerçek ekran dokunuşlarıyla oynar.

var main: Node
var mod := "test"
var hatalar := 0
var adim := 0


var _kisayol := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(.5).timeout
	if mod.begins_with("market_"):
		var d: Dictionary = Engine.get_meta("test_devam")
		Engine.remove_meta("test_devam")
		adim = int(d.get("adim", 0))
		_kisayol = d.has("kisayol")
		hatalar = int(d.get("hata", 0))
		if mod == "market_test":
			await market_test()
		elif mod == "market_pc":
			await market_pc()
		else:
			await market_ekran()
	elif mod == "test":
		await test()
	elif mod == "kus":
		await kus()
	elif mod == "portre":
		await portre()
	elif mod == "pc":
		await pc_test()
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


## Akşam hikâye sahnesi açıldıysa sayfaları geçer (seçimde ilk seçeneği alır)
func sahne_gec() -> void:
	for i in 10:
		var sb: Array = main.arayuz.find_children("secim_0", "Button", true, false)
		var hd: Array = main.arayuz.find_children("hikaye_devam", "Button", true, false)
		if not sb.is_empty() and (sb.back() as Button).is_visible_in_tree():
			await dugme(sb.back())
		elif not hd.is_empty() and (hd.back() as Button).is_visible_in_tree():
			await dugme(hd.back())
		else:
			return
		await bekle(.2)


func bul(ad: String) -> Button:
	return main.arayuz.find_children(ad, "Button", true, false).back()


func ekr(v: Vector3) -> Vector2:
	return main.dukkan.cam.unproject_position(v)


## Bütün kolileri gerçek sürüklemeyle rafa dizer
func raf_diz(v: String, dene: bool = false) -> void:
	if Dukkan.market():
		await dugme(main.arayuz.gez["reyonlar"])
		await bekle(.3)
		var rb: Array = main.arayuz.find_children("reyon_" + v, "Button", true, false)
		if rb.is_empty():
			ol(false, "reyon seçicide yok: " + v)
			return
		await dugme(rb.back())
		await bekle(.5)
		ol(main.dukkan.gorunum == v, "reyon seçiciyle geçildi: " + v)
	else:
		if not main.arayuz.gez[v].visible:
			return
		await dugme(main.arayuz.gez[v])
		await bekle(.5)
	for t in 60:
		var k: Dictionary = main._ilk_koli(v)
		if k.is_empty() or main.dukkan.gorunum != v:
			break
		var u: String = k["u"]
		var i := Durum.yuva_bul(u)
		var once := Durum.rafta(u)
		var p := ekr((k["kok"] as Node3D).to_global(Vector3(0, .16, .1)))
		var t3: Transform3D = main.dukkan.yuva_yeri(i)
		var q := ekr(t3.origin + Vector3(0, .18, 0))
		if dene:
			var bulunan: Dictionary = main.raf.koli_bul(p)
			ol(not bulunan.is_empty() and bulunan["u"] == u, "koli dokunuşu doğru ürünü tutuyor: " + u)
			ol(main.raf.yuva_bul(q) == i, "raf gözü dokunuşu doğru: " + u)
		await kaydir(p, q, 5)
		await bekle(.36)
		var f := Durum.rafta(u) - once
		if dene:
			ol(f > 0, "rafa dizildi: %s +%d" % [u, f])
		if f <= 0 and dene:
			break


var _elle_sayac := 0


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
				if e.has("kg"):
					await kaydir(p, ekr(Kasa.TERAZI + Vector3(0, .1, 0)), 9)
				else:
					await kaydir(p, p + Vector2(ekr(Vector3(.7, 1, 0)).x - p.x, 0), 7)
				# barkod okuyucu yoksa fiyat tuşlarla yazılır
				if not ks.elle.is_empty() and not main.olay.elektrik_yok():
					await bekle(.2)
					ol(not ks.elle.is_empty() and main.arayuz.ellep.visible, "fiyat girme ekranı açık kalıyor")
					_elle_sayac += 1
					for ch: String in Dil.sayi(Durum.satis(e["u"])).replace(Dil.p()["bin"], ""):
						await dugme(bul("elle_" + ({Dil.kesir_isareti(): "virgul"}.get(ch, ch) as String)))
					await dugme(bul("elle_gir"))
				break
		await bekle(.42)


## Elle fiyat girişi: tutarı seçili para biriminde tuşlar
func _fiyat_yaz(k: int) -> void:
	for ch: String in Dil.sayi(k).replace(Dil.p()["bin"], ""):
		await dugme(bul("elle_" + ({Dil.kesir_isareti(): "virgul"}.get(ch, ch) as String)))


## Kasadaki müşteriyi baştan sona hallet
func musteriyi_bitir(yanlis: bool = false, deftere: bool = true, sesli: bool = true) -> void:
	var ks: Kasa = main.kasa
	var m: Musteri = ks.m
	await okut_hepsi()
	if ks.hal != "okut" or ks.m != m or main.dukkan.gorunum != "kasa":
		return
	if m.poset_ister and not ks.poset:
		await tikla(ekr(Kasa.POSETLIK + Vector3(0, .15, 0)))
		if ks.m != m:
			return
		if not ks.poset:
			ol(false, "poşet verilemedi")
		await bekle(.4)
	if ks.m != m:
		return
	var top := Veri.POSET_UCRETI if ks.poset else 0
	for e in ks.esya:
		top += int(e.get("fiyat", Durum.satis(e["u"])))
	if top != ks.toplam:
		ol(false, "kasa toplamı yanlış: %d / %d" % [ks.toplam, top])
	await bekle(.1)
	var ciro := int(main.gunluk["ciro"])
	await dugme(main.arayuz.ana)
	if ks.hal == "defter":
		var bo := Durum.borc_toplam()
		await bekle(.2)
		await dugme(bul("defter_evet" if deftere else "defter_hayir"))
		if deftere:
			ol(Durum.borc_toplam() - bo == top, "deftere yazıldı: " + Veri.tl(top))
			return
	if ks.hal == "kart":
		await bekle(.75)
		if ks.kart_h == "cek":
			await kaydir(ekr(ks.kart.position), ekr(Vector3(Kasa.YUVA_X, 1.10, .48)), 14)
			if sesli:
				ol(ks.kart_h in ["sifre", "onay"], "kart yuvadan çekildi, şifre soruldu")
		elif ks.kart_h == "temas":
			var p := ekr(ks.kart.position)
			bas(p, true)
			await kare(1)
			var fk: Vector3 = ks.tut.get("fark", Vector3.ZERO)
			var q := ekr(Vector3(Kasa.KP.x + fk.x, Kasa.Y + .14, Kasa.KP.z - .19 + fk.z))
			for i in range(1, 9):
				var e := InputEventScreenDrag.new()
				e.position = _ol(p.lerp(q, i / 8.0))
				Input.parse_input_event(e)
				Input.flush_buffered_events()
				await kare(1)
			await bekle(.8)
			if sesli:
				ol(ks.kart_h == "onay" or ks.hal != "kart", "temassız kart okundu")
			bas(q, false)
		for w in 60:
			if ks.m != m:
				break
			await bekle(.1)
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
		await dugme(main.arayuz.ver_b)
	else:
		await bekle(1.3)
	await kare(3)
	var f := int(main.gunluk["ciro"]) - ciro
	if sesli or f < top:
		ol(f >= top, "satış yazıldı: %s" % Veri.tl(top))


func kasaya_gelsin(l: Array, ek: Dictionary = {}) -> bool:
	var z := {"tip": Veri.TIPLER[6], "liste": l, "kart": false, "poset": false, "veresiye": false, "telefon": false}
	z.merge(ek, true)
	main.musteri_gelsin(z)
	for w in 400:
		if main.kasa.hal == "okut":
			return true
		await bekle(.1)
	return false


func tab(s: String) -> void:
	if not main.tablet.acik:
		await dugme(main.arayuz.gez["tablet"])
		await bekle(.3)
	await dugme(main.tablet.find_child("sek_" + s, true, false))
	await kare(3)


func tdugme(ad: String) -> bool:
	var b: Button = main.tablet.find_child(ad, true, false)
	if b == null or b.disabled:
		if ad.begins_with("ise_"):
			print("  (", ad, " yok" if b == null else " kapalı", " para ", Durum.para, " açık ", main.tablet.acik, ")")
		return false
	if main.tablet._kay.is_ancestor_of(b):
		main.tablet._kay.ensure_control_visible(b)
	await kare(3)
	await dugme(b)
	await kare(3)
	return true


func tkapat() -> void:
	if main.tablet.acik:
		await dugme(main.tablet.find_child("tablet_kapat", true, false))
		await kare(2)


## Otomatik oyuncu: her sabah rafları doldurur, günü atlar, akşam eksikleri ısmarlar.
## Arada parası yeten geliştirme ve ürünleri alır. Günlük hesap dökümü yazar.
func ekonomi() -> void:
	main.bot = true
	Engine.time_scale = 4.0
	await bekle(.8)
	if not main.arayuz.find_children("oyna", "Button", true, false).is_empty():
		await dugme(bul("oyna"))
		await bekle(.4)
	for i in 9:
		if main.arayuz.find_children("hikaye_devam", "Button", true, false).is_empty():
			break
		await dugme(bul("hikaye_devam"))
		await bekle(.15)
	await sahne_gec()
	# hikâye sonunda markete taşınınca sahne yeniden yüklenir: ölçüm kaldığı günden sürer
	var devam: Dictionary = Engine.get_meta("eko_devam", {})
	if Engine.has_meta("eko_devam"):
		Engine.remove_meta("eko_devam")
	if Durum.mekan == "market" and devam.is_empty():
		Durum.para = 5000000
	var gunler := int(OS.get_environment("GUN")) if OS.get_environment("GUN") != "" else 40
	# oyuncu tipi: dengeli, ucuz (fiyatlar %80), pahali (%120, fahiş sınırı), erken (personel ve kasa
	# geliştirmelerini ilk fırsatta alır), stok (önerilenin iki katı sipariş verir)
	var profil := OS.get_environment("PROFIL") if OS.get_environment("PROFIL") != "" else "dengeli"
	var eko: Dictionary = devam.get("eko", {"en_az": Durum.para, "en_az_gun": 0, "kar": [0, 0], "ciro": [0, 0], "musteri": [0, 0], "yok": [0, 0], "ilk_kar": -1, "zarf": 0, "olay": {}})
	for g in range(int(devam.get("g", 0)), gunler):
		await sahne_gec()
		for w in 40:
			if main.hal == "hazirlik":
				break
			await sahne_gec()
			await bekle(.25)
		if main.hal != "hazirlik":
			print("EKO HATA: takıldı hal=%s gün=%d" % [main.hal, Durum.gun])
			get_tree().quit(1)
			return
		# raflar depodan doldurulur (oyuncu dizmiş gibi)
		for i in Durum.yuvalar.size():
			var u: String = Durum.yuvalar[i]["urun"]
			if u == "":
				continue
			var e := mini(int(Durum.depo.get(u, 0)), Veri.kapasite(u) - int(Durum.yuvalar[i]["adet"]))
			if e > 0:
				Durum.depo[u] = int(Durum.depo[u]) - e
				Durum.yuvalar[i]["adet"] = int(Durum.yuvalar[i]["adet"]) + e
		var fy := {"ucuz": 80, "pahali": 120}.get(profil, 100) as int
		for u: String in Durum.urunler:
			if fy == 100:
				Durum.fiyat.erase(u)
			else:
				Durum.fiyat[u] = fy
		var p0 := Durum.para
		main.gunu_atla()
		await bekle(.4)
		var s: Dictionary = main.son_rapor
		print("EKO gün %d | ciro %d | kâr %d | kira %d | maaş %d | müşteri %d | kaçan %d | para %d | ürün %d | ün %d | yok %d | pay %d | %s | vazgeç %d ikame %d pahalı çıkan %d | fiyat ünü %d" % [s.get("gun", 0), int(s.get("ciro", 0)) / 100, int(s.get("kar", 0)) / 100, int(s.get("kira", 0)) / 100, int(s.get("maas", 0)) / 100, int(s.get("musteri", 0)), int(s.get("kacan", 0)), Durum.para / 100, Durum.urunler.size(), Durum.un(), int(s.get("yok", 0)), Durum.pay, Durum.mekan, int(s.get("vazgec", 0)), int(s.get("ikame", 0)), int(s.get("pahali_cikan", 0)), Durum.fiyat_un])
		var yari := 0 if int(s.get("gun", 0)) <= Veri.FINAL_GUN else 1
		eko["kar"][yari] += int(s.get("kar", 0))
		eko["ciro"][yari] += int(s.get("ciro", 0))
		eko["musteri"][yari] += int(s.get("musteri", 0))
		eko["yok"][yari] += int(s.get("yok", 0))
		if int(s.get("kar", 0)) > 0 and int(eko["ilk_kar"]) < 0:
			eko["ilk_kar"] = int(s.get("gun", 0))
		if s.get("zarf", false):
			eko["zarf"] += 1
		if Durum.para < int(eko["en_az"]):
			eko["en_az"] = Durum.para
			eko["en_az_gun"] = int(s.get("gun", 0))
		if int(s.get("gun", 0)) == Veri.FINAL_GUN:
			eko["para30"] = Durum.para
		for x: String in s.get("olay", []):
			print("     olay: ", x)
		# büyüme: kasanın üçte birini geçmeyen en ucuz geliştirme ve ürün
		if Durum.para < -500000:
			print("EKO HATA: para çok eksiye düştü gün=%d" % Durum.gun)
			get_tree().quit(1)
			return
		# personel: şartı tutan ve parası yeten ilk kişi
		for pk: String in Veri.PERSONEL:
			var pv: Dictionary = Veri.PERSONEL[pk]
			if Durum.mekan != "market" and Durum.gun < int(pv.get("gun", 0)):
				continue
			if not Durum.personel.has(pk) and Durum.sart_tamam(pv["sart"]) and int(pv["fiyat"]) * (1 if profil == "erken" else 3) < Durum.para and not (pk == "cirak2" and Durum.mekan != "market"):
				if main.ise_al(pk):
					print("     işe aldı: ", pk)
					eko["olay"][pk] = Durum.gun
				break
		# Halil Holding: zincir, şube, müdür, yelpaze, kamyon, depo
		if Durum.mekan == "market" and not Holding.zincir() and Holding.zincir_kurulabilir() == "" and Durum.para > Holding.ZINCIR_FIYAT * 1.3:
			if Holding.zincir_kur(main):
				print("     ZİNCİR KURULDU")
		if Holding.sube_alinabilir():
			for sid: String in Veri.SUBE:
				if not Durum.subeler.has(sid) and Durum.para > int(Veri.SUBE[sid]["fiyat"]) * 2:
					if main.sube_al(sid):
						var sd := Holding.sube(sid)
						var en := {}
						for a: Dictionary in sd["adaylar"]:
							if en.is_empty() or float(a["hiz"]) * float(a["durust"]) > float(en["hiz"]) * float(en["durust"]):
								en = a
						sd["mudur"] = en.duplicate()
						sd["yelpaze"] = (Holding.MAHALLE[Holding.mahalle_of(sid)]["talep"] as Array).duplicate()
						print("     ŞUBE: ", sid)
					break
		if Holding.zincir():
			for sid: String in Durum.subeler:
				Holding.sube(sid)["fiyat"] = "ucuz" if Holding.mega_var(Holding.mahalle_of(sid)) else "normal"
				for ne: String in ["raf", "kisi", "dekor"]:
					if Durum.para > main.sube_maliyet(sid, ne) * 4:
						main.sube_gelistir(sid, ne)
				var mm := Holding.mahalle_of(sid)
				if Holding.mega_var(mm) and int(Holding.h()["kampanya"].get(mm, 0)) < Durum.gun and Durum.para > Holding.KAMPANYA_FIYAT * 6:
					Holding.kampanya(mm)
				if Holding.mega_var(mm) and bool(Holding.h()["guclu"].get(mm, false)) and Durum.para > Holding.mega_satin_fiyat(mm) * 2:
					if Holding.mega_satin_al(mm):
						print("     MEGAMART SATIN ALINDI: ", mm)
			var hd := Holding.h()
			if Holding.tasima_kapasitesi() < Durum.subeler.size() and Durum.para > Holding.KAMYON_FIYAT * 2:
				Durum.para -= Holding.KAMYON_FIYAT
				hd["kamyon"] = int(hd["kamyon"]) + 1
			if int(hd["depo"]) < 3 and Durum.para > int(Holding.DEPO_FIYAT[int(hd["depo"])]) * 3:
				Durum.para -= int(Holding.DEPO_FIYAT[int(hd["depo"])])
				hd["depo"] = int(hd["depo"]) + 1
				print("     DEPO ", hd["depo"])
			if g % 5 == 0:
				var pl := []
				for m: String in Holding.MAHALLE:
					pl.append("%s:%d%s" % [m.substr(0, 4), Holding.pay(m), "M" if Holding.mega_var(m) else ""])
				print("     HOLDING şube %d · şehir %%%d · %s · unvan %s" % [Durum.subeler.size(), Holding.sehir_payi(), " ".join(pl), Durum.unvan])
		var adaylar := []
		for k: String in Veri.GELISTIRME:
			var gv: Dictionary = Veri.GELISTIRME[k]
			if Durum.var_mi(k) or (Durum.mekan == "market" and k in Durum.BAKKAL_YAPI) or (gv.get("mekan", "") == "market" and Durum.mekan != "market"):
				continue
			if gv.has("sart") and not Durum.sart_tamam(gv["sart"]):
				continue
			# oyuncu tabletten günü gelmeden alamaz (tablet.gd ile aynı kural)
			if Durum.mekan != "market" and Durum.gun < int(gv.get("gun", 0)):
				continue
			adaylar.append([int(gv["fiyat"]), k])
		# erken otomasyon: kasa geliştirmeleri fiyatına bakılmadan önce gelir
		adaylar.sort_custom(func(a: Array, b: Array) -> bool:
			var ka := 0 if profil == "erken" and Veri.GELISTIRME[a[1]].get("ik", "") == "kasa" else 1
			var kb := 0 if profil == "erken" and Veri.GELISTIRME[b[1]].get("ik", "") == "kasa" else 1
			return [ka, a[0]] < [kb, b[0]])
		if not adaylar.is_empty() and float(adaylar[0][0]) * (1.2 if profil == "erken" else 3.0) < Durum.para:
			if main.gelistirme_al(adaylar[0][1]):
				print("     aldı: ", adaylar[0][1])
				eko["olay"][adaylar[0][1]] = Durum.gun
		for u: String in Veri.URUN:
			if Durum.urunler.has(u) or (Veri.URUN[u].get("mekan", "") == "market" and Durum.mekan != "market"):
				continue
			if int(Veri.URUN[u]["lisans"]) * 4 < Durum.para and main.urun_al(u):
				print("     ürün: ", u)
				break
		main.gece_basla()
		await bekle(.4)
		await sahne_gec()
		var sepet := {}
		var kal := Durum.para
		for tur in 3:
			for u: String in Durum.urunler:
				if int(sepet.get(u, 0)) < Durum.oneri(u, true) * (2 if profil == "stok" else 1) and Veri.koli_fiyat(u, false) <= kal:
					var dene := sepet.duplicate()
					dene[u] = int(dene.get(u, 0)) + 1
					if not main.depoya_sigar(dene):
						eko["sigmadi"] = int(eko.get("sigmadi", 0)) + 1
						continue
					sepet[u] = int(sepet.get(u, 0)) + 1
					kal -= Veri.koli_fiyat(u, false)
		eko["depo_en"] = maxi(int(eko.get("depo_en", 0)), main.depo_koli(sepet))
		if not sepet.is_empty():
			main.siparis(sepet, false)
		Engine.set_meta("eko_devam", {"eko": eko, "g": g + 1})
		main.gunu_bitir()
		await bekle(.6)
	var ol_s := []
	for k: String in ["barkod", "okuyucu", "ototarti", "otookuyucu", "cirak", "tedarikci", "kasiyer", "genislet"]:
		ol_s.append("%s:%s" % [k, str(eko["olay"].get(k, "-"))])
	print("EKO ÖZET %s | gün30 para %d | 1-30 ciro %d kâr %d müşteri %d yok %d | 31+ ciro %d kâr %d müşteri %d yok %d | ilk kârlı gün %d | en düşük para %d (gün %d) | dede zarfı %d | depo en %d koli, sığmayan %d | %s" % [profil, int(eko.get("para30", 0)) / 100, int(eko["ciro"][0]) / 100, int(eko["kar"][0]) / 100, eko["musteri"][0], eko["yok"][0], int(eko["ciro"][1]) / 100, int(eko["kar"][1]) / 100, eko["musteri"][1], eko["yok"][1], eko["ilk_kar"], int(eko["en_az"]) / 100, eko["en_az_gun"], eko["zarf"], int(eko.get("depo_en", 0)), int(eko.get("sigmadi", 0)), " ".join(ol_s)])
	if Engine.has_meta("eko_devam"):
		Engine.remove_meta("eko_devam")
	print("EKO bitti: para %d TL, ün %d" % [Durum.para / 100, Durum.un()])
	get_tree().quit(0)


func test() -> void:
	if OS.get_environment("EKONOMI") != "":
		await ekonomi()
		return
	print("SELFTEST başladı")
	Engine.time_scale = 2.0
	for u: String in Veri.URUN:
		if Veri.kapasite(u) < 3 and not Veri.URUN[u].get("ozel", false):
			ol(false, "%s kapasite %d" % [u, Veri.kapasite(u)])
	ol(Veri.URUN.keys().filter(func(u: String) -> bool: return Veri.URUN[u].get("mekan", "") != "market" and not Veri.URUN[u].get("ozel", false)).size() == Veri.goz(), "her ürüne bir göz")
	ol(Dil.kod != "tr" or (Veri.tl(123450) == "1.234,50 TL" and Veri.tl(-5000) == "-50 TL"), "para yazımı")
	var gm := {}
	for i in 60:
		gm[Diyalog.sec("deneme", Diyalog.TESEKKUR)] = true
	ol(gm.size() == Diyalog.TESEKKUR.size(), "sözler bitmeden tekrar etmiyor")
	for t: Dictionary in Veri.TIPLER:
		if not Diyalog.SELAM.has(t["model"]) or (Diyalog.SELAM[t["model"]] as Array).size() < 6:
			ol(false, "diyalog eksik: " + t["model"])
	await dugme(bul("oyna"))
	await bekle(.4)
	for i in 9:
		if main.arayuz.find_children("hikaye_devam", "Button", true, false).is_empty():
			break
		await dugme(bul("hikaye_devam"))
		await bekle(.15)
	await bekle(.4)
	ol(main.hal == "hazirlik" and main.dukkan.gorunum == "raf", "hikâyeden sonra hazırlık başladı")
	ol(Durum.urunler.size() == 5 and not Durum.birim_acik("dolap1") and not Durum.birim_acik("raf2"), "dededen kalma küçük dükkân")
	await raf_diz("raf", true)
	await raf_diz("dolap", true)
	ol(main.raf.bekleyen("raf") == 0 and main.raf.bekleyen("dolap") == 0, "bütün gözler dolu")
	# boş göze taşıma
	await dugme(main.arayuz.gez["raf"])
	await bekle(.4)
	var a: String = Durum.yuvalar[0]["urun"]
	await kaydir(ekr(main.dukkan.yuva_yeri(0).origin + Vector3(0, .15, 0)), ekr(main.dukkan.yuva_yeri(5).origin + Vector3(0, .15, 0)))
	ol(Durum.yuvalar[5]["urun"] == a and Durum.yuvalar[0]["urun"] == "", "ürün boş göze taşındı")
	# kayıt
	Durum.kaydet()
	var once := JSON.stringify([Durum.para, Durum.yuvalar, Durum.depo, Durum.urunler, Durum.gel])
	Durum.sifirla()
	ol(Durum.yukle() and JSON.stringify([Durum.para, Durum.yuvalar, Durum.depo, Durum.urunler, Durum.gel]) == once, "kaydet/yükle aynı")
	ol(not main.dukkan.kapi_acik and not main.dukkan.kepenk_acik and main.dukkan.kepenk_n.size() == 2 and main.dukkan.kepenk_n[0].visible and absf(main.dukkan.kapi_n.rotation.y) < .01, "hazırlıkta kepenk inik, kapı kapalı")
	await dugme(main.arayuz.ana)
	await bekle(.4)
	ol(main.hal == "acik" and main.dukkan.gorunum == "kasa", "kepenk kalktı")
	# kepenk ve kapı animasyonu beklenirken rastgele müşteri gelmesin
	main._dogum = 9999
	main.plan = []
	await bekle(1.6)
	ol(main.dukkan.kapi_acik and main.dukkan.kepenk_acik and not main.dukkan.kepenk_n[0].visible and main.dukkan.kapi_n.rotation.y > 1.5, "kepenk kalktı, kapı tam açıldı")
	# mola menüsü: düğmeler oyun dururken de çalışır
	main.arayuz.ayar_ac()
	await kare(3)
	var mz0 := Durum.muzik
	var gr0 := Durum.grafik
	await dugme(bul("ayar_muzik"))
	await dugme(bul("ayar_grafik"))
	ol(Durum.muzik != mz0 and Durum.grafik != gr0 and get_tree().paused, "mola menüsü düğmeleri çalışıyor")
	ol(bul("ana_menu") != null, "mola menüsünde ana menüye dön var")
	await dugme(bul("ayar_muzik"))
	for i in 2:
		await dugme(bul("ayar_grafik"))
	await dugme(bul("devam"))
	await kare(2)
	ol(not get_tree().paused and Durum.grafik == gr0, "mola menüsünden devam edildi")
	main._dogum = 9999
	main.plan = []
	# nakit, gösterge kapalıyken
	ol(await kasaya_gelsin(["makarna", "cay"], {"poset": true}), "müşteri kasaya geldi")
	await kare(3)
	ol(main.kasa.poset_uyari.visible, "poşet isteyen müşteri gelince poşet uyarısı çıktı")
	ol(not Durum.var_mi("barkod") and main.tablet._durum("barkod") == Dil.t("%d. günde açılır") % 3, "barkod okuyucu 3. günde açılır")
	_elle_sayac = 0
	await musteriyi_bitir(true)
	ol(Durum.gorulen.has("okut") and _elle_sayac >= 2, "barkod okuyucusuz: fiyatlar elle yazıldı (%d)" % _elle_sayac)
	ol(main.kasa.son_ses == "", "barkod okuyucusuz elle yazınca barkod sesi çalmadı")
	# ilk müşteriden sonra okuyucu verilir (testi hızlandırmak için) ve gün kilitleri kalkar
	Durum.gel["barkod"] = true
	Durum.gun_kilidi = false
	ol(main.arayuz.n_l["u"].text == Dil.t("Sen hesapla") or main.kasa.ustu == 0, "para üstü göstergesi baştan kapalı")
	# kartı olan ama POS yok
	await kasaya_gelsin(["seker"], {"kart": true})
	await musteriyi_bitir()
	# veresiye kabul ve ret
	await kasaya_gelsin(["cay"], {"tip": Veri.TIPLER[0], "veresiye": true})
	await musteriyi_bitir(false, true)
	await kasaya_gelsin(["biskuvi"], {"tip": Veri.TIPLER[3], "veresiye": true})
	await musteriyi_bitir(false, false)
	# acil sipariş 10 sn
	Durum.para = 5000000
	var mk := int(Durum.depo.get("makarna", 0))
	await tab("siparis")
	ol(await tdugme("arti_makarna"), "koli eklendi")
	ol(await tdugme("acil"), "acil sipariş verildi")
	await tkapat()
	ol(main.acil.size() == 1 and Durum.para == 5000000 - Veri.koli_fiyat("makarna", true), "acil ücreti: " + Veri.tl(Veri.koli_fiyat("makarna", true)))
	await bekle(7.0)
	ol(main.acil.size() == 1, "kurye hâlâ yolda")
	await bekle(4.0)
	ol(main.acil.is_empty() and int(Durum.depo["makarna"]) == mk + 6, "10 saniyede geldi")
	# geliştirmeler
	await tab("gelistir")
	for k: String in ["ustu", "pos", "dolap1", "boya", "manav"]:
		ol(await tdugme("al_" + k) and Durum.var_mi(k), "alındı: " + k)
	await tab("urun")
	for u: String in ["sut", "gazoz", "domates"]:
		ol(await tdugme("urun_" + u) and Durum.urunler.has(u), "yeni çeşit: " + u)
	await tkapat()
	for d: String in ["sut", "gazoz", "domates"]:
		main.raf.doldur(d, true)
	ol(Durum.rafta("domates") > 0, "manav sandığı doldu")
	await tab("gorunum")
	var pr0 := Durum.para
	ol(await tdugme("koz_mavi") and Durum.sec("duvar") == "mavi" and Durum.para == pr0 - 15000, "duvar mavi boyandı")
	await tkapat()
	await dugme(main.arayuz.gez["kasa"])
	await bekle(.3)
	await kasaya_gelsin(["domates", "cay"])
	ol(main.kasa.esya.any(func(e: Dictionary) -> bool: return e.has("kg")), "domates kesekâğıdında geldi")
	await musteriyi_bitir()
	await dugme(main.arayuz.gez["kasa"])
	await bekle(.3)
	await kasaya_gelsin(["sut", "gazoz"], {"kart": true})
	await musteriyi_bitir()
	Durum.gel["temassiz"] = true
	main.kasa.rng.seed = 4
	for q in 3:
		await kasaya_gelsin(["ekmek"], {"kart": true, "telefon": q == 0})
		await musteriyi_bitir()
	# gazete standından alan müşteri
	Durum.olay["gazete"] = 3
	await kasaya_gelsin(["cay"], {"gazete": true})
	ol(main.kasa.esya.any(func(e: Dictionary) -> bool: return e["u"] == "gazete") and int(Durum.olay["gazete"]) == 2, "müşteri standdan gazete aldı")
	await musteriyi_bitir()
	# fazla para üstü
	await kasaya_gelsin(["cay"])
	await okut_hepsi()
	await dugme(main.arayuz.ana)
	await bekle(.6)
	if main.kasa.hal == "nakit" and main.kasa.ustu > 0:
		var pr := Durum.para
		for v in Veri.bozdur(main.kasa.ustu) + [500]:
			main.kasa.para_koy(v, Vector3.ZERO)
		await dugme(main.arayuz.ver_b)
		await kare(3)
		ol(Durum.para - pr in [11800, 11300], "fazla para üstü: ya geri geldi ya zarar")
	# sabrı biten müşteri
	await bekle(.5)
	var su := Durum.rafta("cay")
	var kc := int(main.gunluk["kacan"])
	await kasaya_gelsin(["cay"])
	await bekle(.8)
	main.kasa.m.sabir = .001
	await bekle(.4)
	ol(main.kasa.hal == "bos" and int(main.gunluk["kacan"]) == kc + 1 and Durum.rafta("cay") == su, "sabrı biten gitti, ürün rafa döndü")
	# fiyat ayarlama
	main.zaman = minf(main.zaman, Veri.GUN_SURE * .35)
	await tab("urun")
	var cf := Durum.satis("cay")
	ol(await tdugme("pahali_cay") and await tdugme("pahali_cay") and Durum.fiyat_yuzde("cay") == 110 and Durum.satis("cay") > cf, "çay fiyatı %10 artırıldı")
	await tkapat()
	await kasaya_gelsin(["cay"])
	await musteriyi_bitir()
	# hikâye: müdür
	await kasaya_gelsin(["ekmek"], {})
	await musteriyi_bitir()
	main.ozel_musteri("mudur", ["ekmek"])
	for w in 400:
		if main.kasa.hal == "okut" and main.kasa.m.ozel == "mudur":
			break
		await bekle(.1)
	ol(main.kasa.m != null and main.kasa.m.ozel == "mudur" and main.olay.son_mudur != "", "müdür geldi ve laf attı: " + main.olay.son_mudur)
	await musteriyi_bitir()
	# zabıta
	Durum.para = 5000000
	main.calisan_gelsin("zabita")
	for w in 300:
		if Durum.rozet.has("zabita") or not main.calisan.has("zabita"):
			break
		await bekle(.1)
	ol(Durum.rozet.has("zabita") or int(main.gunluk["zarar"]) > 0, "zabıta denetledi")
	# dede gelir, tabureye oturur
	main.calisan_gelsin("dede")
	for w in 300:
		if main.calisan["dede"].oturur > .95:
			break
		await bekle(.1)
	ol(main.calisan["dede"].oturur > .95, "Halil Dede tabureye oturdu")
	main.calisan_gitti(main.calisan["dede"])
	# düğün siparişi
	main.olay._dugun_hazirla()
	for u: String in main.olay.dugun["liste"]:
		Durum.depo[u] = int(Durum.depo.get(u, 0)) + 30
	var dp := Durum.para
	await tab("mahalle")
	ol(await tdugme("dugun") and main.olay.dugun["bitti"] and Durum.para > dp, "düğün siparişi gönderildi")
	# şubeler sekmesi hikâye bitmeden ne olacağını söylemez
	await tab("sube")
	var sy := ""
	for l: Label in main.tablet.find_children("*", "Label", true, false):
		sy += l.text + "\n"
	ol(not Durum.hikaye_bitti and Dil.t("Gün 30'u bekle.") in sy and not "MegaMart" in sy and not Dil.t("Halil Zinciri'ni kur") in sy and main.tablet.find_child("zincir_kur", true, false) == null, "şubeler hikâye bitmeden sır vermiyor")
	await tkapat()
	# büyüme ve personel
	main.zaman = minf(main.zaman, Veri.GUN_SURE * .35)
	await tab("gelistir")
	Durum.yildiz = 20
	for k: String in ["raf2", "genislet", "raf3", "dolap2", "raf4"]:
		main.tablet._doldur()
		await kare(2)
		ol(await tdugme("al_" + k) and Durum.var_mi(k), "alındı: " + k)
	await tab("personel")
	# Kasiyer Elif ancak kayan bant, otomatik tartı ve otomatik etiket okuyucudan sonra açılır
	ol(not Durum.sart_tamam(Veri.PERSONEL["kasiyer"]["sart"]), "Elif otomatik etiket okuyucu alınmadan açılmıyor")
	ol(Veri.GELISTIRME["otookuyucu"]["sart"] == "ototarti" and Veri.GELISTIRME["ototarti"]["sart"] == "eltipi" and Veri.GELISTIRME["eltipi"]["sart"] == "okuyucu", "sıra: kayan bant > el tipi okuyucu > otomatik tartı > etiket okuyucu > Elif")
	for k: String in ["okuyucu", "ototarti", "otookuyucu"]:
		Durum.gel[k] = true
	main.tablet._doldur()
	await kare(2)
	for k: String in ["cirak", "tedarikci", "kasiyer"]:
		ol(await tdugme("ise_" + k) and Durum.personel.has(k), "işe alındı: " + k)
	# geri kalan testler bantı ayrıca sınar
	for k: String in ["okuyucu", "ototarti", "otookuyucu"]:
		Durum.gel.erase(k)
	ol(await tdugme("egit_kasiyer") and Durum.seviye("kasiyer") == 2, "kasiyer eğitildi")
	# bakkalda Elif molaya çıkar; hikâye kişisini kasiyer değil oyuncu karşılar
	var ka_acik := Durum.kasiyer_acik
	Durum.kasiyer_acik = true
	if main.kasa.m != null and main.kasa.m.ozel != "":
		# kasada bekleyen hikâye kişisini (dedenin dostu) Elif değil oyuncu karşılar
		print("  bilgi  kasada hikâye kişisi: ", main.kasa.m.ad)
		ol(not main.kasiyer_aktif(), "dedenin dostu kasada: Elif kasayı oyuncuya bıraktı")
		main.tablet.kapat()
		main.sahne("kasa")
		await bekle(.6)
		await musteriyi_bitir()
		ol(main.kasa.m == null or main.kasa.m.ozel == "", "hikâye kişisini oyuncu karşıladı")
	ol(main.kasiyer_aktif(), "Elif kasada")
	main._molalar.assign([0.0])
	main._mola_isle(.1)
	ol(main.mola_kalan > 0.0 and not main.kasiyer_aktif(), "Elif molaya çıktı, kasa oyuncunun")
	main.mola_kalan = .01
	main._mola_isle(.1)
	ol(not main.kasiyer_aktif(), "Elif moladan dönerken kasa hâlâ oyuncunun")
	(main.calisan["kasiyer"] as Personel)._yol.clear()
	main._mola_isle(.1)
	ol(main.kasiyer_aktif(), "Elif moladan döndü, kasaya geçti")
	var hk := Musteri.new()
	hk.ozel = "dost"
	var eski_m = main.kasa.m
	main.kasa.m = hk
	ol(not main.kasiyer_aktif(), "hikâye kişisi kasada: Elif kasayı oyuncuya bıraktı")
	hk.ozel = ""
	ol(main.kasiyer_aktif(), "sıradan müşteride kasa yine Elif'in")
	main.kasa.m = eski_m
	hk.free()
	Durum.kasiyer_acik = ka_acik
	# depo kapasitesi: yarım koli bir koli sayılır, ekmek sayılmaz, sığmayan sipariş verilmez
	var eski_depo := Durum.depo.duplicate()
	var eski_yolda := Durum.yolda.duplicate()
	var eski_para := Durum.para
	var eski_acil: Array = main.acil.duplicate()
	main.acil.clear()
	Durum.depo = {"makarna": 7, "ekmek": 30}
	Durum.yolda = {"cay": 6}
	ol(main.depo_koli() == 3, "depo kolisi sayıldı: 7 makarna 2 koli, 6 çay 1 koli, ekmek sayılmaz (%d)" % main.depo_koli())
	Durum.para = 100000000
	var kap := Veri.depo_kapasite()
	ol(kap == Veri.DEPO_KOLI[0] or Durum.var_mi("depo1"), "bakkalda depo başta %d koli" % kap)
	ol(not main.siparis({"makarna": kap}, false) and int(Durum.yolda.get("makarna", 0)) == 0, "depoya sığmayan sipariş verilmedi")
	ol(main.siparis({"makarna": kap - 3}, false) and main.depo_koli() == kap, "depoyu tam dolduran sipariş verildi")
	ol(main.siparis({"ekmek": 2}, false), "depo doluyken de ekmek sipariş edilir")
	Durum.gel["depo1"] = true
	ol(Veri.depo_kapasite() == Veri.DEPO_KOLI[1] and main.siparis({"makarna": 1}, false), "Depo rafları alınınca yer açıldı")
	Durum.gel.erase("depo1")
	Durum.depo = eski_depo
	Durum.yolda = eski_yolda
	Durum.para = eski_para
	main.acil.assign(eski_acil)
	await tab("urun")
	var n := 0
	for u: String in Veri.URUN:
		if not Durum.urunler.has(u) and await tdugme("urun_" + u):
			n += 1
	ol(Durum.urunler.size() == Veri.URUN.keys().filter(func(u: String) -> bool: return Veri.URUN[u].get("mekan", "") != "market" and not Veri.URUN[u].get("ozel", false)).size() - 7, "bütün çeşitler alındı (%d)" % Durum.urunler.size())
	# akıllı müşteri: fiyata bakar, benzerine geçer ya da vazgeçer (alim_karari.gd)
	var tr := RandomNumberGenerator.new()
	tr.seed = 11
	var mert: Dictionary = Veri.TIPLER.filter(func(t: Dictionary) -> bool: return t["model"] == "mert")[0]
	var derya: Dictionary = Veri.TIPLER.filter(func(t: Dictionary) -> bool: return t["model"] == "derya")[0]
	ol(AlimKarari.kabul(mert, "cay", 1.0) == 1.0 and AlimKarari.kabul(derya, "cay", 1.3) > AlimKarari.kabul(mert, "cay", 1.3), "fiyat hassasiyeti: zengin müşteri pahalıya daha kolay katlanır")
	var cift := []
	for g: Array in AlimAyar.GRUP:
		var var_olan := g.filter(func(u: String) -> bool: return Durum.yuva_bul(u) >= 0)
		if var_olan.size() >= 2:
			cift = [var_olan[0], var_olan[1]]
			break
	ol(cift.size() == 2, "benzer ürün çifti dükkânda var")
	if cift.size() == 2:
		var eski_f := Durum.fiyat.duplicate()
		var yi := Durum.yuva_bul(cift[1])
		var eski_a := int(Durum.yuvalar[yi]["adet"])
		Durum.yuvalar[yi]["adet"] = 6
		Durum.fiyat[cift[0]] = 140
		Durum.fiyat.erase(cift[1])
		var say := {"al": 0, "ikame": 0, "vazgec": 0}
		for k in 300:
			var kr := AlimKarari.karar(mert, cift[0], tr, 1000000)
			say[kr["ne"]] += 1
		ol(say["ikame"] > 20 and say["vazgec"] > 20 and say["al"] < 200, "pahalı üründe öğrenci benzerine geçiyor ya da vazgeçiyor (%s)" % str(say))
		Durum.fiyat.erase(cift[0])
		var hep_al := true
		for k in 100:
			if AlimKarari.karar(mert, cift[0], tr, 1000000)["ne"] != "al":
				hep_al = false
		ol(hep_al, "normal fiyatta herkes alıyor")
		ol(AlimKarari.karar(mert, cift[0], tr, 10)["ne"] != "al", "bütçesi yetmeyen almıyor")
		var fu := Durum.fiyat_un
		for u: String in Durum.urunler:
			Durum.fiyat[u] = 120
		AlimKarari.un_guncelle(100, 30)
		ol(Durum.fiyat_un < fu and AlimKarari.ara_carpan() > 1.0, "pahalı fiyat ünü düşürüyor, müşteri seyrekleşiyor")
		Durum.fiyat_un = fu
		Durum.fiyat = eski_f
		Durum.yuvalar[yi]["adet"] = eski_a
	ol("fiyat_un" in Durum.ALAN, "fiyat ünü kayda yazılıyor")
	await tab("gorev")
	var gs := 0
	while await tdugme("odul"):
		gs += 1
		if gs > 20:
			break
	ol(Durum.gorev >= 1, "görev ödülleri alındı: %d" % Durum.gorev)
	await tkapat()
	# çırak boş rafları kendi doldurur
	main.zaman = minf(main.zaman, Veri.GUN_SURE * .35)
	Durum.yuvalar[Durum.yuva_bul("cay")]["adet"] = 0
	Durum.depo["cay"] = 12
	for w in 200:
		if Durum.rafta("cay") > 0:
			break
		await bekle(.2)
	ol(Durum.rafta("cay") > 0, "çırak rafı doldurdu")
	for u: String in Durum.urunler:
		Durum.yuvalar[Durum.yuva_bul(u)]["adet"] = Veri.kapasite(u)
		Durum.depo[u] = 6
		main.dukkan.yuva_say(Durum.yuva_bul(u))
	# kasiyer tek başına satış yapar
	await dugme(main.arayuz.gez["kasa"])
	var ms := int(main.gunluk["musteri"])
	main.musteri_gelsin({"tip": Veri.TIPLER[8], "liste": ["sut", "peynir", "bal"], "kart": true, "poset": true})
	for w in 400:
		if int(main.gunluk["musteri"]) > ms:
			break
		await bekle(.1)
	ol(int(main.gunluk["musteri"]) == ms + 1, "kasiyer kendi başına satış yaptı")
	# 6. aşama geliştirmeleri
	main.zaman = minf(main.zaman, Veri.GUN_SURE * .35)
	Durum.para = 50000000
	await tab("gelistir")
	for k: String in ["isik", "araba", "klima", "dondurucu", "jenerator", "neon", "ekkasa", "manav2"]:
		main.tablet._doldur()
		await kare(2)
		ol(await tdugme("al_" + k) and Durum.var_mi(k), "alındı: " + k)
	ol(main.calisan["kasiyer"].position.distance_to(Personel.KASA2_YANI) < .1, "Elif ek kasaya geçti")
	ol(not main.kasiyer_aktif(), "ana kasa yine oyuncunun")
	await tab("urun")
	ol(await tdugme("urun_kiyma") and Durum.urunler.has("kiyma"), "dondurucuya kıyma geldi")
	for u: String in ["salatalik", "biber", "limon"]:
		main.tablet._doldur()
		await kare(2)
		ol(await tdugme("urun_" + u) and Durum.yuva_bul(u) >= Veri.birim_bas("manav2"), "manavın ön basamağına geldi: " + u)
	await tkapat()
	for u: String in Durum.urunler:
		Durum.yuvalar[Durum.yuva_bul(u)]["adet"] = Veri.kapasite(u)
		Durum.depo[u] = 6
		main.dukkan.yuva_say(Durum.yuva_bul(u))
	# ana kasa doluyken müşteri ek kasaya gider
	main._dogum = 9999
	await kasaya_gelsin(["ekmek"])
	var m2: Musteri = main.musteri_gelsin({"tip": Veri.TIPLER[9], "liste": ["kiyma", "cay"], "kart": false, "poset": false, "veresiye": false, "telefon": false})
	for w in 80:
		if m2.arabali:
			break
		await bekle(.1)
	ol(m2.arabali and main.dukkan.park_kullan >= 1, "müşteri girişte market arabası aldı")
	var ms2 := int(main.gunluk["musteri"])
	for w in 500:
		if int(main.gunluk["musteri"]) > ms2:
			break
		await bekle(.1)
	ol(int(main.gunluk["musteri"]) == ms2 + 1, "ek kasada Elif satış yaptı")
	for w in 200:
		if not is_instance_valid(m2) or not m2.arabali:
			break
		await bekle(.1)
	ol(not is_instance_valid(m2) or not m2.arabali, "müşteri çıkarken arabayı girişe bıraktı")
	await musteriyi_bitir()
	for w in 200:
		if main.dukkan.park_kullan == 0:
			break
		await bekle(.1)
	ol(main.dukkan.park_kullan == 0, "boş arabalar girişteki yerine döndü")
	# jeneratörlü kesinti
	main.olay.kes_plan = Vector2(main.saat() - .1, main.saat() + .3)
	main.olay._yapildi.erase("kes")
	main.olay._yapildi.erase("gel")
	await bekle(.5)
	ol(main.olay.kesinti_var() and not main.olay.elektrik_yok(), "kesintide jeneratör devrede")
	main.olay._kes_bitir()
	# jeneratörsüz kesinti: barkod okumaz, fiyat elle girilir, ürün bozulmaz
	Durum.gel.erase("jenerator")
	main._dogum = 9999
	var kyy := int(Durum.yuvalar[Durum.yuva_bul("kiyma")]["adet"])
	main.olay.kes_plan = Vector2.ZERO
	main.olay._kes_basla()
	ol(main.olay.elektrik_yok(), "jeneratör yokken elektrik kesildi")
	ol(await kasaya_gelsin(["cay"]), "kesintide müşteri kasada")
	ol(main.olay.elektrik_yok(), "kesinti sürüyor")
	await kare(2)
	ol(not main.kasa.ekran_l.visible, "kesintide kasa ekranı söndü")
	main.sahne("kasa")
	await bekle(1.1)
	var ec: Dictionary = main.kasa.esya[0]
	var pc := ekr((ec["n"] as Node3D).position + Vector3(0, .1, 0))
	await kaydir(pc, pc + Vector2(ekr(Vector3(.7, 1, 0)).x - pc.x, 0), 7)
	await kare(3)
	ol(not ec["okundu"] and main.arayuz.ellep.visible, "barkod okumadı, tuş takımı açıldı")
	var fc := Durum.satis("cay")
	await _fiyat_yaz(fc + 1000)
	await dugme(bul("elle_gir"))
	ol(not ec["okundu"] and main.arayuz.ellep.visible, "fazla fiyat girilince müşteri itiraz etti")
	await _fiyat_yaz(fc)
	await dugme(bul("elle_gir"))
	ol(ec["okundu"] and main.kasa.toplam == fc and not main.arayuz.ellep.visible, "elle girilen fiyat doğru okundu (%s)" % Veri.tl(main.kasa.toplam))
	ol(main.kasa.son_ses == "", "elektrik kesikken barkod sesi çalmadı")
	main.kasa.bip_cal({"u": "cay"})
	ol(main.kasa.son_ses == "", "kesintide okutma (kasiyer de olsa) sessiz")
	var mkes: Musteri = main.kasa.m
	mkes.kartla = true
	main.kasa.odeme_al()
	ol(main.kasa.hal == "nakit" and not mkes.kartla, "kesintide kart yerine nakit")
	await bekle(.5)
	if main.kasa.hal == "nakit" and main.kasa.ustu > 0:
		for v in Veri.bozdur(main.kasa.ustu):
			main.kasa.para_koy(v, main.kasa.cekmece.position)
		main.kasa.ustu_ver()
	for w in 40:
		if is_instance_valid(mkes) and mkes.hal == "cik":
			break
		await bekle(.1)
	ol(is_instance_valid(mkes) and mkes.hal == "cik" and mkes.torba != "", "müşteri elinde torbayla çıktı (%s)" % (mkes.torba if is_instance_valid(mkes) else "?"))
	main.olay._kes_bitir()
	await kare(2)
	ol(main.kasa.ekran_l.visible, "elektrik gelince kasa ekranı yandı")
	main.kasa.bip_cal({"u": "cay"})
	ol(main.kasa.son_ses == "bip", "elektrik gelince okuyucu yine bip diyor")
	ol(int(Durum.yuvalar[Durum.yuva_bul("kiyma")]["adet"]) == kyy, "kesintide ürün bozulmadı")
	Durum.gel["jenerator"] = true
	await bant_testi()
	await torba_testi()
	soz_testi()
	await nuri_testi()
	await yeni_testler()
	ol(Dukkan.DONDUR.z - .58 > -1.17, "dondurucu içecek dolabının içine girmiyor")
	# dikey dondurucuya ve manava koli dizme
	for u: String in ["kiyma", "domates", "salatalik"]:
		Durum.yuvalar[Durum.yuva_bul(u)]["adet"] = 0
		Durum.depo[u] = 12
		main.dukkan.yuva_say(Durum.yuva_bul(u))
	main.raf.yenile()
	await raf_diz("dondurucu", true)
	await raf_diz("manav", true)
	for v: String in ["manav", "dondurucu"]:
		main.sahne(v)
		await bekle(.3)
		for k: Dictionary in main.raf.koli[v]:
			if (k["kok"] as Node3D).is_visible_in_tree():
				var kp := ekr((k["kok"] as Node3D).global_position + Vector3(0, .1, 0))
				ol(not main.arayuz.ustunde(kp) and Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(kp), "koli düğmelerin altında değil: " + v)
				break
	# toplu fiyat ve fahiş fiyat cezası
	await tab("urun")
	await tdugme("toplu_normal")
	for i in 5:
		await tdugme("toplu_pahali")
	ol(Durum.urunler.all(func(u: String) -> bool: return Durum.fiyat_yuzde(u) == 125), "toplu zam: hepsi %125")
	ol(Olay.fahisler().size() == Durum.urunler.size(), "fahiş fiyatlar işaretlendi")
	await tkapat()
	_doldur()
	var pz := Durum.para
	main.calisan_gelsin("zabita")
	main.olay.zabita_karar()
	ol(Durum.para == pz - 5 * 7500, "zabıta fahiş fiyata ceza yazdı (%s)" % Veri.tl(pz - Durum.para))
	main.calisan_gitti(main.calisan["zabita"])
	await tab("urun")
	await tdugme("toplu_normal")
	ol(Durum.fiyat.is_empty(), "toplu fiyat normale döndü")
	await tdugme("toplu_dondurucu")
	await tdugme("toplu_ucuz")
	ol(Durum.fiyat_yuzde("kiyma") == 95 and Durum.fiyat_yuzde("cay") == 100, "yalnız dondurucu reyonu indirildi")
	await tdugme("toplu_normal")
	# PC'de fiyat para olarak yazılır, en yakın yüzdeye çevrilir (yüzde adımı 1)
	var taban := float(Veri.URUN["cay"]["satis"]) * Durum.zam / 100.0
	main.tablet.fiyat_yaz("cay", Dil.sayi(int(round(taban * 1.07 / 25.0)) * 25))
	ol(absi(Durum.fiyat_yuzde("cay") - 107) <= 1, "yazılan fiyat yüzdeye çevrildi (%%%d)" % Durum.fiyat_yuzde("cay"))
	var fy_once := Durum.fiyat_yuzde("cay")
	main.tablet.fiyat_yaz("cay", "abc")
	main.tablet.fiyat_yaz("cay", "")
	ol(Durum.fiyat_yuzde("cay") == fy_once, "geçersiz ya da boş fiyat eski fiyatta kaldı")
	main.tablet.fiyat_yaz("cay", Dil.sayi(int(taban * 5)))
	ol(Durum.fiyat_yuzde("cay") == 140, "çok yüksek yazılan fiyat %140'a çekildi")
	main.tablet.fiyat_yaz("cay", Dil.sayi(int(taban * .3)))
	ol(Durum.fiyat_yuzde("cay") == 80, "çok düşük yazılan fiyat %80'e çekildi")
	await tdugme("toplu_normal")
	await tkapat()
	await tab("personel")
	ol(await tdugme("ise_kasiyer2") and main.kasiyer_aktif(), "Sinan ana kasayı devraldı")
	await tkapat()
	# dar ekran
	main.zaman = minf(main.zaman, Veri.GUN_SURE * .35)
	var eski: Vector2i = get_window().size
	get_window().size = Vector2i(1600, 1200)
	await kare(4)
	var s: Vector2 = get_viewport().get_visible_rect().size
	for v: String in ["kasa", "raf", "dolap", "raf2", "dolap2", "manav", "dondurucu"]:
		main.sahne(v)
		await bekle(.5)
		var nk: Array = [Vector3(-1.9, .95, 0), Vector3(1.9, .95, 0)] if v == "kasa" else []
		for i in Veri.goz():
			if Veri.birim(i)["gor"] == v:
				nk.append(main.dukkan.yuva_yeri(i).origin)
		ol(nk.all(func(p: Vector3) -> bool: return Rect2(Vector2.ZERO, s).has_point(ekr(p))), "tablet ekranında sığıyor: " + v)
	get_window().size = eski
	await kare(4)
	# (final gününe denk gelmesin: o akşam markete taşınma başlar)
	if Durum.gun >= Veri.FINAL_GUN - 1:
		Durum.gun = 18
	# günün kalanı: personel çalışır, oyuncu izler
	main.sahne("kasa")
	main._dogum = .5
	Engine.time_scale = 4.0
	var tasan := 0
	for w in 6000:
		if main.hal == "bitti":
			break
		for m: Musteri in main.arayuz.balon:
			var pn: Control = main.arayuz.balon[m]["p"]
			if pn.visible and not Rect2(Vector2(-1, -1), s + Vector2(2, 2)).encloses(pn.get_global_rect()):
				tasan += 1
		await bekle(.1)
	ol(main.hal == "bitti", "gün bitti")
	ol(tasan == 0, "balonlar ekran içinde")
	print("  gün özeti: ", main.gunluk, " hedef ", main.hedef(), " ara ", main.ara())
	await bekle(1.5)
	await dugme(bul("devam"))
	await bekle(.4)
	await sahne_gec()
	ol(main.hal == "gece", "akşam sipariş ekranı")
	Durum.personel.erase("tedarikci")
	await tab("siparis")
	ol(main.tablet.find_child("acil", true, false) == null, "akşam acil sipariş yok")
	await tdugme("oner")
	ol(await tdugme("yarin"), "yarına sipariş verildi")
	await tkapat()
	ol(not Durum.yolda.is_empty() and int(Durum.depo.get("ekmek", 0)) == 0, "mal yolda, henüz gelmedi")
	var ek := int(Durum.yolda.get("ekmek", 0))
	Durum.kaydet()
	Durum.yukle()
	ol(Durum.gece and int(Durum.yolda.get("ekmek", 0)) == ek, "akşam kaydı doğru yüklendi")
	await dugme(main.arayuz.ana)
	await bekle(.5)
	ol(main.hal == "hazirlik" and Durum.gun == 2 and int(Durum.depo.get("ekmek", 0)) == ek and ek > 0, "sipariş ertesi sabah geldi")
	# hikâye cümleleri ve akşam seçimi
	var og := Durum.gun
	Durum.gun = 6
	Durum.olay.erase("ark_bekci")
	var a1 := Hikaye.ark_soz("bekci")
	ol(a1 == Dil.t("Yirmi beş nöbet daha. Hanım şimdiden bahçe planı yapıyor.") and Hikaye.ark_soz("bekci") == "", "bekçinin hikâyesi sırayla ve bir kez")
	Durum.gun = 8
	Durum.olay["aksam"] = 0
	Durum.olay.erase("cuzdan")
	main.hal = "bitti"
	main.gece_basla()
	await bekle(.4)
	ol(bul("secim_0") != null and not bul("hikaye_devam").is_visible_in_tree(), "akşam sahnesinde seçim düğmeleri")
	var ita := Durum.itibar
	await dugme(bul("secim_0"))
	await bekle(.3)
	ol(Durum.olay.get("cuzdan", "") == "verdi" and Durum.itibar > ita and main.hal == "gece", "cüzdan sahibine verildi, itibar arttı")
	Durum.gun = 4
	Durum.olay["aksam"] = 0
	main.hal = "bitti"
	main.gece_basla()
	await bekle(.4)
	await dugme(bul("secim_0"))
	await bekle(.3)
	ol(Durum.olay.get("kedi", false) and main.dukkan.sabit_n.get_child_count() > 0, "Pamuk dükkânın kedisi oldu")
	Durum.gun = og
	# final: 30. gün
	Durum.olay["kerem"] = 1
	main.olay.final_bekliyor = true
	await dugme(main.arayuz.ana)
	await bekle(.6)
	main.hal = "bitti"
	main.gece_basla()
	await bekle(.4)
	for i in 8:
		var sb: Array = main.arayuz.find_children("secim_0", "Button", true, false)
		if not sb.is_empty() and (sb.back() as Button).is_visible_in_tree():
			break
		await dugme(bul("hikaye_devam"))
		await bekle(.15)
	var pm := Durum.para
	await dugme(bul("secim_0"))
	await bekle(.3)
	ol(Durum.hikaye_bitti and Durum.zincir() == "kapali" and Durum.esya.has("saat"), "final: zincir kapandı, saat verildi")
	ol(Durum.olay.has("market") and Durum.olay.get("kerem_yardimci", false) and Durum.para <= pm, "Ucuz Zincir devralındı, Kerem yardımcı oldu")
	# şubeler
	Durum.para = 50000000
	await tab("sube")
	ol(main.tablet.find_child("zincir_kur", true, false) != null and not main.sube_al("cami"), "şubeler Halil Zinciri kurulmadan kilitli")
	await tkapat()
	# gün atlama: hikâye bitti, senaryosuz gün (taşınma en sonda denenir)
	Durum.olay.erase("market")
	Durum.gun = 53
	main.sabah()
	await kare(3)
	ol(main.arayuz.atla_b.visible, "hikâye sonrası sabah: günü atla düğmesi var")
	_doldur()
	var yz := Durum.yildiz
	var rz := Durum.rozet.size()
	var pa := Durum.para
	await dugme(bul("gunu_atla"))
	await bekle(.5)
	ol(main.hal == "bitti" and int(main.gunluk["musteri"]) > 3 and Durum.gun == 53, "gün atlandı (%d müşteri, ciro %s)" % [int(main.gunluk["musteri"]), Veri.tl(int(main.gunluk["ciro"]))])
	ol(Durum.yildiz == yz and Durum.rozet.size() == rz, "atlanan günde yıldız/rozet yok")
	ol(Durum.para != pa, "atlanan günün geliri ve giderleri işlendi")
	await dugme(bul("devam"))
	await bekle(.5)
	Durum.gun = 55
	main.sabah()
	await kare(3)
	ol(not main.arayuz.atla_b.visible, "senaryo gününde atlama yok")
	# Halil Market: ertesi sabah taşınma (sahne yeniden kurulur, test orada sürer)
	Engine.set_meta("test_devam", {"adim": adim, "hata": hatalar})
	Durum.olay["market"] = Durum.gun
	main.markete_tasin()
	return
	print("SELFTEST %s: %d adım, %d hata" % ["OK" if hatalar == 0 else "BAŞARISIZ", adim, hatalar])
	get_tree().quit(0 if hatalar == 0 else 1)


# ---------- ekran görüntüleri
## Kayan bant: dokunmak okutmaz, kaydırmak okutur; elektrik yokken bant durur
func bant_testi() -> void:
	Durum.gel["okuyucu"] = true
	main._dogum = 9999
	main.sahne("kasa")
	ol(await kasaya_gelsin(["cay", "seker", "biskuvi"]), "bant testi: müşteri kasada")
	await bekle(1.2)
	var ks: Kasa = main.kasa
	var e0: Dictionary = ks.esya[0]
	var b: Vector3 = Veri.URUN[e0["u"]]["b"]
	var p0 := ekr((e0["n"] as Node3D).position + Vector3(0, b.y / 2, 0))
	await tikla(p0)
	await bekle(.4)
	ol(not e0["okundu"], "banttaki ürüne dokunmak okutmuyor")
	await kaydir(p0, p0 + Vector2(ekr(Vector3(.7, 1, 0)).x - p0.x, 0), 7)
	await bekle(.4)
	ol(e0["okundu"], "ürün kaydırınca okundu")
	# elektrik kesik: bant ürünleri yaklaştırmaz
	Durum.gel.erase("jenerator")
	main.olay.kes_plan = Vector2.ZERO
	main.olay._kes_basla()
	await kare(3)
	var e1: Dictionary = ks.esya[1]
	var e2: Dictionary = ks.esya[2]
	var x2 := (e2["n"] as Node3D).position.x
	ks._okut(e1)
	ks._torbaya(e1)
	await bekle(.6)
	ol(absf((e2["n"] as Node3D).position.x - x2) < .01 and not ks.bant_calisir(), "elektrik yokken bant durdu, ürün yaklaşmadı")
	main.olay._kes_bitir()
	await bekle(.7)
	ol((e2["n"] as Node3D).position.x > x2 + .1, "elektrik gelince bant ürünü yaklaştırdı")
	Durum.gel["jenerator"] = true
	await musteriyi_bitir()
	# otomatik tartı sebze meyveyi kendisi okutur
	Durum.gel["ototarti"] = true
	ol(await kasaya_gelsin(["domates"]), "otomatik tartı: müşteri kasada")
	for w in 40:
		if ks.kalan() == 0:
			break
		await bekle(.1)
	ol(ks.kalan() == 0 and ks.toplam > 0, "otomatik tartı domatesi kendisi tarttı")
	await musteriyi_bitir()
	# tartı domatesi götürürken başka ürün okutulursa domates banta geri çekilmez, yine tartılır
	ol(await kasaya_gelsin(["domates", "makarna"]), "tartı + paketli: müşteri kasada")
	var et: Dictionary = {}
	for w in 40:
		for e in ks.esya:
			if e.get("tartida", false):
				et = e
		if not et.is_empty():
			break
		await bekle(.05)
	ol(not et.is_empty(), "tartı domatesi almaya başladı")
	for e in ks.esya:
		if not e["okundu"] and not Gorsel.kg(e["u"]):
			ks._okut(e)
			ks._torbaya(e)
	for w in 60:
		if ks.kalan() == 0:
			break
		await bekle(.1)
	ol(ks.kalan() == 0, "tartıya giderken başka ürün okutuldu: domates yine tartıldı")
	await musteriyi_bitir()
	# tartıya giden domatesin hareketi kesilirse (oyuncu tutup bıraktı) tartı yeniden dener
	ol(await kasaya_gelsin(["domates"]), "tartı kesilme: müşteri kasada")
	et = {}
	for w in 40:
		for e in ks.esya:
			if e.get("tartida", false):
				et = e
		if not et.is_empty():
			break
		await bekle(.05)
	if not et.is_empty():
		(et["tw"] as Tween).kill()
		ks._git(et, et["ev"])
	for w in 60:
		if ks.kalan() == 0:
			break
		await bekle(.1)
	ol(not et.is_empty() and ks.kalan() == 0, "tartı hareketi kesildi: domates yeniden tartıldı")
	ol(absf(float(et.get("kg", 0.0)) * Durum.satis("domates") - int(et.get("fiyat", 0))) <= 25, "tartı fiyatı ekrandaki ağırlıkla hesaplandı")
	await musteriyi_bitir()
	Durum.gel.erase("ototarti")
	# el tipi okuyucu yokken dokunmak okutmaz; varken paketli ürüne bir dokunuş yeter
	# (bu test günün saatini harcamaz: sonraki testler dükkân açıkken sürer)
	var z_el: float = main.zaman
	ol(await kasaya_gelsin(["makarna"]), "el tipi okuyucu: müşteri kasada")
	await bekle(.4)
	var eo: Dictionary = ks.esya[0]
	for el in [false, true]:
		if el:
			Durum.gel["eltipi"] = true
		var ep: Vector2 = main.dukkan.cam.unproject_position((eo["n"] as Node3D).global_position + Vector3(0, .04, 0))
		ks.dokun(ep)
		ks.birakildi(ep)
		for w in 12:
			if ks.kalan() == 0:
				break
			await bekle(.05)
		if el:
			ol(ks.kalan() == 0 and ks.toplam == Durum.satis("makarna"), "el tipi okuyucu: bir dokunuşla okundu")
		else:
			ol(ks.kalan() == 1, "el tipi okuyucu yokken dokunmak okutmuyor")
	await musteriyi_bitir()
	await kalabalik_testi()
	main.zaman = minf(main.zaman, z_el)
	Durum.gel.erase("eltipi")
	Durum.gel.erase("okuyucu")


## Kalabalık: aynı rafa giden müşteriler raf önünde ayrı yerlerde durur,
## üst üste binmez, ekranda birbirinin içinden geçmez ve alışverişini bitirir
func kalabalik_testi() -> void:
	var u: String = "makarna"
	var yi := Durum.yuva_bul(u)
	if yi < 0:
		return
	Durum.yuvalar[yi]["adet"] = Veri.kapasite(u)
	main.dukkan.yuva_say(yi)
	# test boyunca günün saati ilerlemez: sonraki testler dükkân açıkken sürer
	var z_k: float = main.zaman
	main.zaman = Veri.GUN_SURE * .3
	var ml: Array = []
	for i in 7:
		ml.append(main.musteri_gelsin({"tip": Veri.TIPLER[6], "liste": [u], "kart": false, "poset": false, "veresiye": false, "telefon": false}))
		await bekle(.3)
	var bin := 0
	var olcum := 0
	var gecis := 0
	var kapi_gecis := 0
	var duraklar := 0
	for w in 350:
		await bekle(.1)
		var gezen := ml.filter(func(m) -> bool: return is_instance_valid(m) and (m as Musteri).hal == "gez")
		for i in gezen.size():
			var a: Musteri = gezen[i]
			if a._gec > 0.0 and a.ekranda():
				# tek kişilik kapı ağzında uzun sıkışan son çare olarak geçebilir; dükkân içinde geçmez
				if a.position.distance_to(Musteri.kapi()) > 1.6:
					print("  bilgi  geçiş: ", a.ad, " poz ", a.position, " yol ", a._yol)
					gecis += 1
				else:
					kapi_gecis += 1
			for j in range(i + 1, gezen.size()):
				var b: Musteri = gezen[j]
				olcum += 1
				if a.position.distance_to(b.position) < .3:
					bin += 1
				if a.durak != Vector3.INF and b.durak != Vector3.INF and a.durak.distance_to(b.durak) >= .4:
					duraklar += 1
		if gezen.is_empty():
			break
	ol(olcum > 0 and bin * 100 <= olcum * 3, "kalabalıkta müşteriler üst üste binmiyor (%d / %d ölçüm)" % [bin, olcum])
	ol(duraklar > 0, "raf önünde ayrı durma yerleri seçildi")
	ol(gecis == 0, "dükkân içinde kimse birinin içinden geçmedi (kapı ağzında son çare: %d kare)" % kapi_gecis)
	for m in ml:
		if is_instance_valid(m) and m.hal == "gez":
			print("  bilgi  kalabalık: takılan ", m.ad, " poz ", m.position, " yol ", m._yol, " çözüm ", m._cozum, " liste ", m.liste)
	ol(ml.all(func(m) -> bool: return not is_instance_valid(m) or (m as Musteri).hal != "gez"), "kalabalıkta herkes alışverişini bitirdi")
	main.sahne("kasa")
	for w in 40:
		if main.kasa.m == null and main.sira.is_empty() and main.kasadaki == null:
			break
		if main.kasa.hal == "okut":
			await musteriyi_bitir()
		else:
			await bekle(.2)
	main.zaman = z_k


## Poşet elde: yürürken el ve kolla birlikte sallanır, havada asılı kalmaz
func torba_testi() -> void:
	for arabali in [false, true]:
		var m: Musteri = main.musteri_gelsin({"tip": Veri.TIPLER[6], "liste": ["cay"], "kart": false, "poset": true, "veresiye": false, "telefon": false})
		await bekle(.3)
		m._yol.clear()
		m.liste.clear()
		m._park_bekle = false
		m.hal = "cik"
		m.position = Vector3(-1.6, 0, -1.9)
		if arabali and not m.arabali and Durum.var_mi("araba") and main.dukkan.park_al():
			m.arabali = true
			m._araba_n = Musteri.araba_model()
			m._araba_n.position = Vector3(0, 0, .46)
			m.add_child(m._araba_n)
		m.sepet.append("cay")
		m.torba_al(true)
		if arabali:
			ol(m._torba_n.get_parent() == m._araba_n, "arabalı müşterinin poşeti arabada")
			m.araba_birak()
		ol(m._torba_n.get_parent() is BoneAttachment3D, "poşet elde (%s)" % ("arabayı bıraktıktan sonra" if arabali else "sepetle"))
		m._yol = [Vector3(1.6, 0, -1.9)]
		await kare(2)
		var yer: Vector3 = m.global_transform.affine_inverse() * m._torba_n.global_position
		ol(yer.x < -.15 and yer.x > -.32 and yer.y > .45 and yer.y < .7, "poşet sağ elde, sapı elin içinde (%.2f, %.2f)" % [yer.x, yer.y])
		var zs: Array[float] = []
		for f in 45:
			await kare(1)
			if not is_instance_valid(m) or m._yol.is_empty():
				break
			if m.ekranda():
				zs.append((m.global_transform.affine_inverse() * m._torba_n.global_position).z)
		ol(zs.size() > 10 and zs.max() - zs.min() > .06, "yürürken poşet sallanıyor (%.2f m)" % ((zs.max() - zs.min()) if zs.size() > 0 else 0.0))
		if is_instance_valid(m):
			main.musteri_gitti(m)


## Nuri Abi'nin seviyeleri: 4. seviyede %5, 5. seviyede %10 toptancı indirimi
func nuri_testi() -> void:
	var sv := Durum.seviye("tedarikci")
	var u := "cay"
	Durum.personel["tedarikci"] = 3
	var f3: int = Veri.koli_fiyat(u, false)
	Durum.personel["tedarikci"] = 4
	ol(Veri.koli_fiyat(u, false) == Durum.alis(u) * Veri.koli(u) * 95 / 100, "Nuri Abi 4. seviyede toptancı %5 indirim yapıyor")
	Durum.personel["tedarikci"] = 5
	ol(Veri.koli_fiyat(u, false) == Durum.alis(u) * Veri.koli(u) * 90 / 100 and Veri.koli_fiyat(u, false) < f3, "Nuri Abi 5. seviyede toptancı %10 indirim yapıyor")
	ol(main.seviye_acik("tedarikci", 5).contains("10"), "tablette 5. seviyenin faydası yazıyor")
	Durum.personel["tedarikci"] = sv


## Çocuk ve turist kendi ağızlarından konuşur
## v0.14.8: hedef kilidi, dedenin yardımı, zincir cephesi
func yeni_testler() -> void:
	# fiyat yükseltilince hedef artar; gün içinde fiyat düşürmek hedefi indirmez
	var hal0: String = main.hal
	var gh0: int = main.gun_hedef
	var fy0: Dictionary = Durum.fiyat.duplicate()
	main.hal = "acik"
	main.gun_hedef = 0
	var h0: int = main.gunun_hedefi()
	for u: String in Durum.urunler:
		Durum.fiyat[u] = 200
	var h1: int = main.gunun_hedefi()
	Durum.fiyat = fy0.duplicate()
	var h2: int = main.gunun_hedefi()
	ol(h1 > h0 and h2 == h1 and main.hedef() < h1, "fiyatı düşürünce günün hedefi düşmedi (%d %d %d)" % [h0, h1, h2])
	main.hal = hal0
	main.gun_hedef = gh0
	Durum.fiyat = fy0
	# dede: para yok, mal yok
	var yd := JSON.stringify([Durum.yuvalar, Durum.depo, Durum.yolda, Durum.para])
	var eski_y: Array = Durum.yuvalar.duplicate(true)
	var eski_d: Dictionary = Durum.depo.duplicate()
	var eski_yo: Dictionary = Durum.yolda.duplicate()
	var eski_p := Durum.para
	for y: Dictionary in Durum.yuvalar:
		y["adet"] = 0
	Durum.depo = {}
	Durum.yolda = {}
	Durum.para = 500
	ol(main.dede_yardim_gerek(), "parasız ve malsız dükkânda dede yardımı gerekiyor")
	var t: int = main.dede_yardim_tutar()
	ol(t >= main.en_ucuz_koli() * 4, "dedenin harçlığı birkaç koliye yetiyor (%s)" % Veri.tl(t))
	Durum.para = 10000000
	ol(not main.dede_yardim_gerek(), "para varken dede gelmiyor")
	Durum.yuvalar = eski_y
	Durum.depo = eski_d
	Durum.yolda = eski_yo
	Durum.para = eski_p
	ol(JSON.stringify([Durum.yuvalar, Durum.depo, Durum.yolda, Durum.para]) == yd, "dede testi durumu geri yükledi")
	# zincir: açıkken 3D cephe, tabela yazısı var
	var g0 := Durum.gun
	Durum.gun = 6
	main.dukkan.zincir_kur()
	var zn: Node3D = main.dukkan.zincir_n
	var yaz := false
	if zn:
		for l in zn.find_children("*", "Label3D", true, false):
			if (l as Label3D).text == Dil.t("UCUZ ZİNCİR"):
				yaz = true
	ol(Durum.zincir() == "acik" and zn != null and zn.visible and not main.dukkan.zincir_q.visible and yaz, "Ucuz Zincir açıkken tabelalı 3D cephe")
	Durum.gun = g0
	main.dukkan.zincir_kur()


func soz_testi() -> void:
	var tur: Musteri = main.musteri_gelsin({"tip": Veri.TIPLER.filter(func(t: Dictionary) -> bool: return t["model"] == "turist")[0], "liste": ["cay"]})
	var coc: Musteri = main.musteri_gelsin({"tip": Veri.TIPLER[4], "liste": ["cips"]})
	var kotu := ["Ocakta yemek var", "Ayaklarım", "Helal lokma", "Allah", "Dedenin", "Komşum", "Maaş", "Belediye", "Muhtar"]
	var hata := []
	for k: String in ["kizgin", "tesekkur", "fazla", "eksik", "elektrik", "poset", "bulamadim"]:
		for i in 12:
			for x: Musteri in [tur, coc]:
				var l := Diyalog.sec(k, {"kizgin": Diyalog.KIZGIN, "tesekkur": Diyalog.TESEKKUR, "fazla": Diyalog.FAZLA_DURUST, "eksik": Diyalog.EKSIK, "elektrik": Diyalog.ELEKTRIK, "poset": Diyalog.POSET, "bulamadim": Diyalog.BULAMADIM}[k], x)
				for kt: String in kotu:
					if l.contains(kt):
						hata.append(l)
	ol(hata.is_empty(), "çocuk ve turist başkasının sözünü söylemiyor %s" % str(hata))
	ol((Diyalog.GRUP["turist"] as Dictionary).size() >= 12, "turistin kendi sözleri var")
	main.musteri_gitti(tur)
	main.musteri_gitti(coc)


func cek(ad: String) -> void:
	await kare(6)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var y := OS.get_environment("EKRAN_KLASOR")
	im.save_png((y if y != "" else "user://") + "/" + ad + ".png")
	print("EKRAN ", ad)


func _doldur(oran: float = 1.0) -> void:
	for u: String in Durum.urunler:
		var i := Durum.yuva_bul(u)
		if i >= 0:
			Durum.yuvalar[i]["adet"] = int(ceil(Veri.kapasite(u) * oran))
			Durum.depo[u] = 6
	for i in Veri.goz():
		main.dukkan.yuva_kur(i)


func _gelsin(l: Array) -> void:
	for x: Array in l:
		main.musteri_gelsin({"tip": Veri.TIPLER[x[0]], "liste": x[1], "kart": false, "poset": false, "veresiye": false, "telefon": false})
		await bekle(2.0)


func _kasa_bekle() -> void:
	for w in 400:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)


func _okut() -> void:
	for it in main.kasa.esya:
		if not it["okundu"]:
			main.kasa._okut(it)
			main.kasa._torbaya(it)
	await bekle(.6)


func ekranlar() -> void:
	if OS.get_environment("KISAYOL") != "":
		await kisayol()
		return
	await cek("00_menu")
	await dugme(bul("oyna"))
	await bekle(.3)
	await dugme(bul("hikaye_devam"))
	await dugme(bul("hikaye_devam"))
	await bekle(1.8)
	await cek("01_hikaye")
	for i in 3:
		await dugme(bul("hikaye_devam"))
	await bekle(.8)
	await cek("02_dede_dukkani")
	_doldur(.8)
	main.ana_dugme()
	main._dogum = 9999
	main.plan = []
	await _gelsin([[0, ["ekmek", "cay"]], [12, ["biskuvi"]], [10, ["seker"]], [5, ["makarna"]]])
	await _kasa_bekle()
	await bekle(1.2)
	await cek("03_kasa_ilk_gun")
	await _okut()
	main.kasa.rng.seed = 3
	main.kasa.odeme_al()
	await bekle(.8)
	main.kasa.para_koy(1000, main.kasa.cekmece.position)
	await bekle(.4)
	await cek("04_para_ustu_gizli")
	main.kasa._bitir(0)
	await bekle(1.0)
	# kartla ödeme
	Durum.gel["pos"] = true
	await _kasa_bekle()
	await bekle(1.0)
	await _okut()
	main.kasa.m.kartla = true
	main.kasa.odeme_al()
	main.kasa.kart_h = "cek"
	main.kasa.pos_yaz(Veri.tl(main.kasa.toplam), "Kartı çek")
	await bekle(.8)
	main.kasa._kart_surukle(Vector3(Kasa.YUVA_X, 1.0, -.02))
	await cek("05_kart_cekme")
	main.kasa._sifre()
	await bekle(.85)
	await cek("06_sifre")
	await bekle(2.0)
	Durum.gel["temassiz"] = true
	await _kasa_bekle()
	await bekle(1.0)
	await _okut()
	main.kasa.m.veresiye = true
	main.kasa.odeme_al()
	await bekle(.4)
	await cek("07_veresiye")
	main.kasa.defter_cevap(true)
	await bekle(.5)
	# tablet
	Durum.para = 240000
	Durum.yolda["ekmek"] = 10
	main.tablet.ac("siparis")
	await bekle(.4)
	main.tablet._oner()
	await cek("08_tablet_siparis")
	main.tablet.sekme = "gelistir"
	main.tablet._doldur()
	await cek("09_tablet_gelistir")
	main.tablet.sekme = "urun"
	main.tablet._doldur()
	await cek("10_tablet_urun")
	main.tablet.kapat()
	# ileri oyun
	Durum.para = 60000000
	Durum.yildiz = 30
	for k: String in Veri.GELISTIRME:
		main.gelistirme_al(k)
	for u: String in Veri.URUN:
		main.urun_al(u)
	for p: String in Veri.PERSONEL:
		main.ise_al(p)
		main.egit(p)
	for m: Musteri in main.musteriler.duplicate():
		main.sira.erase(m)
		main.musteri_gitti(m)
	main.kasadaki = null
	main.kasa.birak()
	_doldur()
	Durum.para = 1284050
	main.sahne("raf")
	main.sahne("kasa")
	for c in main.arayuz._bildir_v.get_children():
		c.queue_free()
	await _gelsin([[13, ["bal", "peynir", "kola"]], [11, ["ekmek"]], [14, ["su"]], [17, ["dondurma"]], [15, ["sucuk"]], [9, ["cips"]]])
	await bekle(2.5)
	main.calisan_gelsin("dede")
	main.calisan["dede"].position = Personel.TABURE
	main.calisan["dede"]._yol.clear()
	await bekle(2.0)
	main.arayuz.soyle(main.calisan["dede"], Diyalog.DEDE[0])
	await bekle(.3)
	await cek("11_buyuk_dukkan_kasiyer")
	Durum.yuvalar[Durum.yuva_bul("bal")]["adet"] = 0
	Durum.depo["bal"] = 12
	main.dukkan.yuva_say(Durum.yuva_bul("bal"))
	main.sahne("raf2")
	await bekle(3.2)
	await cek("12_raflar2_cirak")
	main.sahne("dolap2")
	await bekle(.6)
	await cek("13_soguk_reyon")
	main.sahne("manav")
	await bekle(.6)
	await cek("13b_manav")
	main.sahne("dondurucu")
	await bekle(.6)
	await cek("13c_dondurucu")
	main.tablet.ac("personel")
	await bekle(.4)
	await cek("14_tablet_personel")
	Durum.gun = 20
	Durum.pay = 57
	main.olay.son_mudur = Diyalog.MUDUR_ONDE[0]
	main.olay._dugun_hazirla()
	main.tablet.sekme = "mahalle"
	main.tablet._doldur()
	await cek("15_tablet_mahalle")
	main.olay.rozet_ver("siftah")
	main.olay.rozet_ver("usta")
	main.olay.rozet_ver("m100")
	main.tablet.sekme = "urun"
	main.tablet._doldur()
	await cek("15b_tablet_fiyat")
	main.tablet.sekme = "gorunum"
	main.tablet._doldur()
	await cek("15c_tablet_gorunum")
	main.tablet.kapat()
	Durum.esya["radyo"] = true
	Durum.esya["tabela"] = true
	main.dukkan.esya_kur()
	main.sahne("raf")
	main.sahne("kasa")
	main.musteri_gelsin({"tip": Veri.TIPLER[0], "liste": ["domates", "patates"], "kart": false, "poset": false, "veresiye": false, "telefon": false})
	Durum.personel.erase("kasiyer")
	main.calisan_gitti(main.calisan["kasiyer"])
	main.dukkan._kamera_koy("kasa")
	for w in 300:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)
	await bekle(1.2)
	for it in main.kasa.esya:
		if it.has("kg"):
			it["n"].position = Kasa.TERAZI + Vector3(0, .06, 0)
			main.kasa._okut(it)
			break
	await bekle(.5)
	await cek("15d_terazi")
	main.tablet.ac("gorev")
	main.tablet.kapat()
	for m: Musteri in main.musteriler.duplicate():
		main.sira.erase(m)
		main.musteri_gitti(m)
	main.kasadaki = null
	main.kasa.birak()
	main.gunluk["ciro"] = 742000
	main.gunluk["maliyet"] = 396000
	main.gunluk["musteri"] = 31
	main.gun_sonu()
	await bekle(1.5)
	await cek("16_gun_sonu")
	Durum.gun = 21
	Durum.olay["aksam"] = 0
	await dugme(bul("devam"))
	await bekle(1.8)
	await cek("17a_aksam_sahne")
	await dugme(bul("secim_0"))
	await bekle(.6)
	await cek("17_aksam")
	Durum.olay["final"] = 30
	main.olay.final_bekliyor = true
	main.hal = "bitti"
	main.gece_basla()
	for i in 6:
		if bul("secim_0").is_visible_in_tree():
			break
		await dugme(bul("hikaye_devam"))
	await bekle(1.6)
	await cek("18_final_saat")
	await dugme(bul("secim_0"))
	await bekle(.6)
	main.sahne("kasa")
	await bekle(.6)
	await cek("19_saat_tezgahta")
	Durum.para = 30000000
	main.sube_al("cami")
	main.sube_al("carsi")
	main.sube_gelistir("cami", "raf")
	main.sube_gelistir("cami", "kisi")
	main.sube_gelir()
	main.tablet.ac("sube")
	await bekle(.4)
	await cek("20_subeler")
	Engine.set_meta("test_devam", {})
	Durum.olay["market"] = Durum.gun
	main.markete_tasin()


## Geliştirme aracı: her şey alınmış dükkânı yukarıdan ve önemli açılardan çeker (yerleşim kontrolü)
func kus() -> void:
	await dugme(bul("oyna"))
	for i in 5:
		await dugme(bul("hikaye_devam"))
	await bekle(.5)
	Durum.para = 60000000
	Durum.yildiz = 30
	for k: String in Veri.GELISTIRME:
		main.gelistirme_al(k)
	for u: String in Veri.URUN:
		main.urun_al(u)
	main.ise_al("cirak")
	Durum.olay["kedi"] = true
	main.dukkan.esya_kur()
	_doldur()
	main.ana_dugme()
	main._dogum = 9999
	main.plan = []
	var on := Camera3D.new()
	main.add_child(on)
	on.fov = 62
	on.position = Vector3(.2, 2.4, Durum.on_z() + 3.6)
	on.look_at(Vector3(2.8, .5, Durum.on_z() + .8))
	on.make_current()
	for c in main.arayuz._bildir_v.get_children():
		c.queue_free()
	await bekle(.5)
	await cek("kus_on")
	main.dukkan.cam.make_current()
	main.tablet.ac("urun")
	await bekle(.5)
	await cek("kus_tablet")
	main.tablet.kapat()
	for i in 9:
		main.musteri_gelsin({"tip": Veri.TIPLER[i % Veri.TIPLER.size()], "liste": ["kiyma", "domates", "sut", "cips"], "kart": false, "poset": false, "veresiye": false, "telefon": false})
		await bekle(1.3)
	await bekle(6.0)
	main.calisan_gelsin("dede")
	main.calisan["dede"].position = Personel.TABURE
	main.calisan["dede"]._yol.clear()
	for u: String in ["domates", "salatalik", "kiyma", "sut", "makarna"]:
		Durum.yuvalar[Durum.yuva_bul(u)]["adet"] = 0
		Durum.depo[u] = 12
		main.dukkan.yuva_say(Durum.yuva_bul(u))
	main.raf.yenile()
		
	for v: String in (["sol1", "a1", "soguk1", "dondurucu", "manav", "firin"] if Dukkan.market() else ["manav", "dondurucu", "dolap"]):
		main.sahne(v)
		await bekle(.8)
		await cek("kus_" + v)
	main.sahne("kasa")
	await bekle(.8)
	# elektrik kesintisi: barkod okumaz, tuş takımı açılır
	Durum.gel.erase("jenerator")
	main.olay._kesinti = true
	for w in 300:
		if main.kasa.hal == "okut":
			break
		await bekle(.1)
	await bekle(1.0)
	for it in main.kasa.esya:
		if not Gorsel.kg(it["u"]):
			main.kasa._tara(it)
			it["n"].position = Kasa.ELLE_YER
			break
	await kare(3)
	for t: String in ["2", "4", "virgul", "5"]:
		await dugme(bul("elle_" + t))
	await cek("kus_kasa")

	var gizli := []
	for a: String in ["ust", "yan"]:
		var c := Camera3D.new()
		main.add_child(c)
		if a == "ust":
			c.projection = Camera3D.PROJECTION_ORTHOGONAL
			c.size = 18.5 if Dukkan.market() else 11.5
			c.position = Vector3(0, 12, -6.3 if Dukkan.market() else -3.4)
			c.rotation_degrees = Vector3(-90, 0, 0)
		else:
			c.fov = 70
			c.position = Vector3(6.5, 3.3, -14.0) if Dukkan.market() else Vector3(-1.2, 3.4, -4.6)
			c.look_at(Vector3(-2.0, .6, -4.0) if Dukkan.market() else Vector3(2.4, .6, -1.2))
		c.make_current()
		for d in main.dukkan.find_children("*", "MeshInstance3D", true, false):
			if a == "ust" and (d as Node3D).global_position.y > 2.6 and (d as Node3D).visible:
				(d as Node3D).visible = false
				gizli.append(d)
		await cek("kus_" + a)
		for d: Node3D in gizli:
			d.visible = true
		gizli.clear()
	var ms: Array = main.musteriler.filter(func(x: Musteri) -> bool: return not x is Personel)
	for i in mini(2, ms.size()):
		var x: Musteri = ms[i]
		x.sepet.append("cay")
		x.torba_al(i == 0)
		x._yol.clear()
		x.position = Vector3(-.4 + i * .8, 0, -3.0)
		x.rotation.y = 0.0
		x._bak = Vector3(0, 0, 1)
	var tc := Camera3D.new()
	main.add_child(tc)
	tc.fov = 40
	tc.position = Vector3(0, 1.3, -.6)
	tc.look_at(Vector3(0, .7, -3.0))
	tc.make_current()
	await bekle(.6)
	await cek("kus_torba")
	get_tree().quit()


## Geliştirme aracı: hikâye sahneleri için karakter portreleri (oyundaki modellerden)
func portre() -> void:
	await dugme(bul("oyna"))
	for i in 5:
		await dugme(bul("hikaye_devam"))
	await bekle(.5)
	Durum.gel["isik"] = true
	main.dukkan.yenile()
	main.dukkan.saat(11.0)
	var y := OS.get_environment("EKRAN_KLASOR")
	main.arayuz.visible = false
	var fon := Gorsel.yuzey(Vector2(3, 3), Vector3(-.6, 1.3, -3.75), Gorsel.isiksiz("", Color(.86, .76, .58)), main)
	fon.visible = true
	for md: String in ["mudur", "bekci", "cemal", "hasan", "riza", "osman", "kemal", "fatma"]:
		var m := Musteri.new()
		m.main = main
		main.add_child(m)
		var t: Dictionary = {"model": md, "adlar": ["x"], "sabir": 1.0, "hiz": 1.0, "olcek": 1.0, "is": true}
		for x: Dictionary in Veri.TIPLER:
			if x["model"] == md:
				t["olcek"] = x["olcek"]
		var r := RandomNumberGenerator.new()
		r.seed = 1
		m.kur(t, r)
		m.position = Vector3(-.6, 0, -3.3)
		m.rotation.y = 0.0
		m._bak = Vector3(0, 0, 1)
		m._poz(.5, false, 1.0)
		var c := Camera3D.new()
		main.add_child(c)
		var h := m.boy
		c.fov = 30
		c.position = Vector3(-.6, h * .9, -3.3 + 1.7)
		c.look_at(Vector3(-.6, h * .82, -3.3))
		c.make_current()
		await kare(8)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var w := im.get_width()
		var hh := im.get_height()
		var pw := int(hh * .8)
		im = im.get_region(Rect2i((w - pw) / 2, 0, pw, hh))
		im.save_png((y if y != "" else "user://") + "/portre_" + md + ".png")
		print("EKRAN portre_", md)
		m.queue_free()
		c.queue_free()
		await kare(2)
	get_tree().quit()


# ---------- Halil Market
var _olc_t := 0.0
var _olc_m := 0.0
var _olc_n := 0


func market_test() -> void:
	await bekle(.6)
	ol(main.arayuz.find_children("hikaye_devam", "Button", true, false).size() > 0, "market açılış sahnesi")
	await sahne_gec()
	await bekle(.4)
	ol(Durum.mekan == "market" and main.hal == "hazirlik", "Halil Market'e taşınıldı")
	ol(Durum.yuvalar.size() == Veri.goz() and Durum.urunler.all(func(u: String) -> bool: return Durum.yuva_bul(u) >= 0), "bütün ürünler market raflarında (%d göz)" % Veri.goz())
	ol(main.arayuz.gez["reyonlar"].visible and not main.arayuz.gez["raf"].visible, "markette Reyonlar düğmesi")
	await dugme(main.arayuz.gez["reyonlar"])
	await bekle(.3)
	var rs: int = main.arayuz.find_children("reyon_*", "Button", true, false).size()
	ol(rs >= 6, "reyon seçicide %d reyon" % rs)
	await dugme(bul("reyon_a1"))
	await bekle(.4)
	ol(main.dukkan.gorunum == "a1", "koridora geçildi")
	var s: Vector2 = get_viewport().get_visible_rect().size
	for v: String in ["sol1", "sol2", "a1", "soguk1", "firin", "dondurucu", "manav"]:
		if not main.dukkan.gor_acik(v):
			continue
		main.sahne(v)
		await bekle(.4)
		var nk := []
		for i in Veri.goz():
			if Veri.birim(i)["gor"] == v and Durum.birim_acik(Veri.birim(i)["ad"]):
				nk.append(main.dukkan.yuva_yeri(i).origin)
		ol(nk.all(func(p: Vector3) -> bool: return Rect2(Vector2.ZERO, s).has_point(ekr(p)) and main.dukkan.cam.is_position_in_frustum(p)), "reyon ekrana sığıyor: " + v)
	# reyonlara koli dizme
	for u: String in [Durum.yuvalar[Veri.birim_bas("m_raf5")]["urun"], Durum.yuvalar[Veri.birim_bas("m_dolap1")]["urun"]]:
		if u == "":
			continue
		Durum.yuvalar[Durum.yuva_bul(u)]["adet"] = 0
		Durum.depo[u] = 12
		main.dukkan.yuva_say(Durum.yuva_bul(u))
	main.raf.yenile()
	await raf_diz("a1", true)
	await raf_diz("soguk1", true)
	# market geliştirmeleri, yeni kasalar ve kasiyerler, yeni ürünler
	Durum.para = 50000000
	await tab("gelistir")
	for k: String in ["koridor_a2", "koridor_b", "sol3", "soguk2", "sag_duvar", "kasa_onu", "kasa3", "kasa4", "kasa5", "kasa6"]:
		main.tablet._doldur()
		await kare(2)
		ol(await tdugme("al_" + k) and Durum.var_mi(k), "markette alındı: " + k)
	ol(main.tablet.find_child("al_genislet", true, false) == null, "bakkala ait geliştirmeler markette yok")
	await tab("personel")
	main.tablet._doldur()
	await kare(2)
	ol(await tdugme("ise_cirak2") and Durum.personel.has("cirak2") and main.calisan.has("cirak2"), "ikinci çırak işe alındı")
	for k in range(3, 7):
		main.tablet._doldur()
		await kare(2)
		ol(await tdugme("ise_kasiyer%d" % k) and Durum.personel.has("kasiyer%d" % k), "kasiyer işe alındı: %d. kasa" % k)
	await tab("urun")
	var yeni := 0
	for u: String in Veri.URUN:
		if Veri.URUN[u].get("mekan", "") == "market":
			main.tablet._doldur()
			await kare(2)
			if await tdugme("urun_" + u) and Durum.yuva_bul(u) >= 0:
				yeni += 1
	ol(yeni >= 40, "markete özel ürünler raflarda (%d)" % yeni)
	await tkapat()
	ol(main.oto_kasalar.filter(func(o: OtoKasa) -> bool: return o.aktif()).size() == 5, "6 kasa açık (ana + 5)")
	ol(main.dukkan.gor_acik("b2") and main.dukkan.gor_acik("soguk2") and main.dukkan.gor_acik("sol3"), "yeni reyonlar açıldı")
	for v: String in ["a2", "b1", "b2", "sol3", "soguk2", "sag1", "sag2"]:
		main.sahne(v)
		await bekle(.3)
		var nk2 := []
		for i in Veri.goz():
			if Veri.birim(i)["gor"] == v:
				nk2.append(main.dukkan.yuva_yeri(i).origin)
		ol(nk2.all(func(p: Vector3) -> bool: return Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(ekr(p)) and main.dukkan.cam.is_position_in_frustum(p)), "yeni reyon ekrana sığıyor: " + v)
	_doldur()
	# her reyonda koli dizilebiliyor (şarküteri, kırtasiye, manav dahil)
	for v: String in ["b2", "soguk2", "manav", "sag1", "b1", "sol3", "dondurucu", "firin"]:
		var bos_u := ""
		for i in Veri.goz():
			if Veri.birim(i)["gor"] == v and Durum.yuvalar[i]["urun"] != "":
				bos_u = Durum.yuvalar[i]["urun"]
				break
		if bos_u == "":
			print("BILGI reyonda ürün yok: ", v)
			continue
		Durum.yuvalar[Durum.yuva_bul(bos_u)]["adet"] = 0
		Durum.depo[bos_u] = 12
		main.dukkan.yuva_say(Durum.yuva_bul(bos_u))
		main.raf.yenile()
		await raf_diz(v, true)
	main.sahne("kasa")
	_doldur()
	# müşteriler koridorlarda dolanır, raf adasının içinden geçmez
	main.sahne("kasa")
	main.ana_dugme()
	main._dogum = 9999
	main.plan = []
	var ms := int(main.gunluk["musteri"])
	var hedefler := []
	for g: String in ["sol2", "a1", "soguk1", "firin"]:
		for i in Veri.goz():
			if Veri.birim(i)["gor"] == g and Durum.yuvalar[i]["urun"] != "":
				hedefler.append(Durum.yuvalar[i]["urun"])
				break
	for k in 8:
		main.musteri_gelsin({"tip": Veri.TIPLER[3 + k], "liste": hedefler.slice(k % 2, k % 2 + 3), "kart": false, "poset": false, "veresiye": false, "telefon": false})
		await bekle(.8)
	var icinde := 0
	Durum.kasiyer_acik = true
	for w in 900:
		for m: Musteri in main.musteriler:
			for r: Rect2 in Dukkan.engeller().slice(1):
				if r.grow(-.12).has_point(Vector2(m.position.x, m.position.z)):
					icinde += 1
		if int(main.gunluk["musteri"]) >= ms + 8:
			break
		if main.kasa.hal == "okut" and not main.kasiyer_aktif():
			await musteriyi_bitir()
		_olc_t += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_olc_m = maxf(_olc_m, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		_olc_n += 1
		await bekle(.1)
	print("OLCUM işlem ort %.2f ms, en çok %.2f ms, düğüm %d, nesne %d, bellek %.1f MB" % [_olc_t / maxf(1, _olc_n), _olc_m, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	ol(int(main.gunluk["musteri"]) >= ms + 6, "markette müşteriler alışveriş yaptı (%d)" % (int(main.gunluk["musteri"]) - ms))
	ol(icinde == 0, "müşteriler raf adalarının içinden geçmedi")
	ol(main.gun_atlanabilir(), "markette her gün atlanabilir")
	var un0 := Durum.un()
	Durum.un_kar = Durum.UN_ESIK[0] - 1
	main.gunluk["ciro"] = int(main.gunluk["ciro"]) + 5000000
	main.gun_sonu()
	await bekle(1.0)
	ol(main.son_rapor.get("olay", []).any(func(x: String) -> bool: return x.begins_with(Dil.t("Dedenin bakkalı (Osman Abi bakıyor): +%s").get_slice("%", 0))), "eski bakkal gelir getiriyor")
	ol(Durum.un() >= 1 and main.son_rapor.get("olay", []).any(func(x: String) -> bool: return x.begins_with(Dil.t("Halil Market'in ünü yayıldı: %d. seviye! Daha çok müşteri geliyor, sepetler daha dolu.").get_slice("%", 0))), "kâr edince market ünü yükseldi (%d → %d)" % [un0, Durum.un()])
	await holding_test()
	if Dil.kod != "tr":
		print("DIL %s eksik çeviri: %d" % [Dil.kod, Dil.eksik.size()])
		for e: String in Dil.eksik:
			print("DIL EKSIK: ", e.c_escape())
	print("SELFTEST %s: %d adım, %d hata" % ["OK" if hatalar == 0 else "BAŞARISIZ", adim, hatalar])
	get_tree().quit(0 if hatalar == 0 else 1)


# oyuncunun yolu: ilk gün mola menüsünden "Test: Halil Market'e geç"
func kisayol() -> void:
	await dugme(bul("oyna"))
	await bekle(.3)
	for i in 5:
		if bul("hikaye_devam"):
			await dugme(bul("hikaye_devam"))
			await bekle(.5)
	await bekle(1.0)
	main.arayuz.ayar_ac()
	await kare(3)
	Engine.set_meta("test_devam", {"kisayol": true})
	await dugme(bul("test_market"))


func kisayol_ekran() -> void:
	await bekle(1.0)
	await cek("k1_acilis")
	await sahne_gec()
	await bekle(1.5)
	await cek("k2_hazirlik")
	main.sahne("kasa")
	await bekle(1.5)
	await cek("k3_kasa")
	main.ana_dugme()
	await bekle(6.0)
	await cek("k4_kasa_acik")
	Durum.para = 50000000
	for k: String in ["koridor_a2", "soguk2", "manav", "manav2", "dondurucu", "sol3"]:
		main.gelistirme_al(k)
	for u: String in ["kasar", "salam", "sosis", "kefir", "labne", "domates", "patates", "dondurma"]:
		main.urun_al(u)
	for u: String in Durum.urunler:
		Durum.depo[u] = 10
	main.raf.yenile()
	for v: String in ["sol1", "a1", "soguk1", "soguk2", "manav", "dondurucu", "firin", "sol3"]:
		main.sahne(v)
		await bekle(1.0)
		await cek("k5_" + v)
	main.sahne("kasa")
	await bekle(1.0)
	await cek("k6_kasa_son")
	print("KISAYOL paused=%s" % get_tree().paused)
	get_tree().quit()


## Halil Holding: zincir, şube, müdür, yelpaze, fiyat, MegaMart, olaylar, harita
func holding_test() -> void:
	await bekle(.6)
	await sahne_gec()
	ol(Holding.zincir_kurulabilir() != "" or Durum.subeler.size() >= Holding.ZINCIR_SUBE, "zincir şartı denetleniyor")
	Durum.un_kar = Durum.UN_ESIK[3]
	Durum.para = 200000000
	ol(main.sube_al("cami") and main.sube_al("sanayi") and not main.sube_al("carsi"), "zincirsiz 2 şube açılır, üçüncüsü açılmaz")
	ol(Holding.zincir_kur(main) and Holding.zincir() and Holding.mega_var("merkez"), "zincir kuruldu, MegaMart merkezde")
	ol(Durum.unvan == "Zincir Sahibi", "unvan: Zincir Sahibi")
	ol(main.sube_al("kampus") and main.sube_al("merkez") and Durum.subeler.size() == 4, "zincirle şube sayısı sınırı kalktı")
	var d := Holding.sube("cami")
	d["mudur"] = (d["adaylar"] as Array)[0].duplicate()
	d["yelpaze"] = ["gida", "kahvalti"]
	var b0 := Holding.sube_brut(main, "cami")
	d["yelpaze"] = ["temizlik", "kisisel"]
	ol(Holding.sube_brut(main, "cami") < b0, "mahalleye uyan ürün yelpazesi daha çok kazandırır")
	Holding.sube("kampus")["fiyat"] = "ucuz"
	var p0 := Holding.pay("kampus")
	var hl: Array = []
	for g in 8:
		Durum.gun += 1
		Holding.gun_sonu(main, hl)
	ol(Holding.pay("kampus") > p0, "ucuz fiyat payı artırdı (%d → %d)" % [p0, Holding.pay("kampus")])
	ol(hl.any(func(x: String) -> bool: return x.begins_with(Dil.t("Kamyonlar yetmedi: %s yarım mal ile çalıştı. Kamyon al.").get_slice("%", 0))), "kamyon yetmeyince uyarı")
	ol(hl.any(func(x: String) -> bool: return "MegaMart" in x), "MegaMart yeni mahalleye açıldı")
	ol(Holding.sehir_payi() > 0 and Holding.sehir_payi() <= 100, "şehir payı hesaplanıyor (%%%d)" % Holding.sehir_payi())
	# haftalık olaylar: her biri iki seçenekle çalışıyor
	var ok := true
	for i in 14:
		Holding.h()["son_olay"] = Durum.gun - 7
		if i == 0:
			ol(Holding.olay_bekliyor(), "haftalık olay hazır")
		var ho: Array = Holding.olay_hazirla(main)
		if (ho[0] as Array).is_empty() or (ho[1] as Array).size() != 2:
			ok = false
		((ho[1] as Array)[i % 2][2] as Callable).call()
	ol(ok, "olaylar sayfa ve iki seçenek veriyor")
	# MegaMart'ı satın alma
	Holding.h()["pay"]["merkez"] = 80
	Holding.h()["guclu"]["merkez"] = true
	Holding.h()["mega"]["merkez"] = true
	ol(Holding.mega_satin_al("merkez") and not Holding.mega_var("merkez"), "MegaMart mağazası satın alındı")
	# tablette harita
	Durum.para = 200000000
	if bul("devam"):
		await dugme(bul("devam"))
	await bekle(.5)
	await sahne_gec()
	await bekle(.3)
	await tab("sube")
	await kare(3)
	ol(main.tablet.find_child("sehir_harita", true, false) != null, "tablette şehir haritası")
	var hr: SehirHarita = main.tablet.find_child("sehir_harita", true, false)
	hr.sec("irmak")
	await kare(3)
	ol(main.tablet.find_child("sube_al_sahil", true, false) != null, "haritadan mahalle seçilip şube kartı açıldı")
	ol(await tdugme("hol_kamyon") and int(Holding.h()["kamyon"]) == 1, "kamyon alındı")
	ol(await tdugme("hol_depo") and int(Holding.h()["depo"]) == 1, "merkez depo alındı")
	await tkapat()
	# kral sahnesi
	for m: String in Holding.MAHALLE:
		if m != "bizim":
			Holding.h()["pay"][m] = 90
	Holding.unvan_kontrol(main, [])
	ol(Durum.unvan == "Şehrin Perakende Kralı" and bool(Holding.h().get("kral_sahne", false)), "şehir payı %70'i geçince kral unvanı")


func market_ekran() -> void:
	if _kisayol:
		await kisayol_ekran()
		return
	await bekle(.6)
	await cek("21_market_acilis")
	await sahne_gec()
	await bekle(.4)
	Durum.para = 50000000
	for k: String in ["koridor_a2", "koridor_b", "sol3", "soguk2", "sag_duvar", "kasa_onu", "kasa3", "kasa4", "kasa5", "kasa6"]:
		main.gelistirme_al(k)
	for k in range(3, 7):
		main.ise_al("kasiyer%d" % k)
	main.ise_al("cirak")
	main.ise_al("cirak2")
	for u: String in Veri.URUN:
		main.urun_al(u)
	_doldur()
	main.ana_dugme()
	main._dogum = 9999
	main.plan = []
	for k in 12:
		main.musteri_gelsin({"tip": Veri.TIPLER[3 + k % 14], "liste": [Durum.urunler[(k * 7) % Durum.urunler.size()], Durum.urunler[(k * 5 + 3) % Durum.urunler.size()]], "kart": false, "poset": false, "veresiye": false, "telefon": false})
		await bekle(.9)
	await bekle(3.0)
	main.sahne("kasa")
	await bekle(.6)
	await cek("22_market_kasa")
	main.sahne("sol1")
	await bekle(.6)
	await cek("23_market_reyon")
	main.sahne("soguk1")
	await bekle(.6)
	await cek("24_market_soguk")
	main.sahne("manav")
	await bekle(.6)
	await cek("24b_market_manav")
	main.sahne("b1")
	await bekle(.6)
	await cek("24c_market_koridor_b")
	main.sahne("sag1")
	await bekle(.6)
	await cek("24d_market_sag_duvar")
	main.sahne("soguk2")
	await bekle(.6)
	await cek("24e_market_sarkuteri")
	await dugme(main.arayuz.gez["reyonlar"])
	await bekle(.4)
	await cek("25_market_reyonlar")
	main.arayuz.reyon_p.queue_free()
	var c := Camera3D.new()
	main.add_child(c)
	c.fov = 64
	c.position = Vector3(6.5, 3.3, -14.0)
	c.look_at(Vector3(-2.0, .6, -4.0))
	c.make_current()
	await bekle(.4)
	await cek("26_market_genel")
	# Halil Holding ekranları
	Durum.un_kar = Durum.UN_ESIK[3]
	Durum.para = 300000000
	main.sube_al("cami")
	main.sube_al("kampus")
	Holding.zincir_kur(main)
	main.sube_al("carsi")
	Holding.sube("cami")["mudur"] = (Holding.sube("cami")["adaylar"] as Array)[0].duplicate()
	Holding.sube("cami")["yelpaze"] = ["gida", "kahvalti"]
	var hl: Array = []
	for g in 7:
		Holding.gun_sonu(main, hl)
	main.hal = "gece"
	main.sahne("kasa")
	await bekle(.4)
	await tab("sube")
	await bekle(.6)
	await cek("27_holding_harita")
	var hr: SehirHarita = main.tablet.find_child("sehir_harita", true, false)
	if hr:
		hr.sec("yesilova")
		await bekle(.6)
		var kay: ScrollContainer = main.tablet._kay
		kay.scroll_vertical = 900
		await bekle(.4)
		await cek("28_holding_sube")
	await tkapat()
	var ho: Array = Holding.olay_hazirla(main)
	main.arayuz.hikaye(ho[0], func() -> void: pass, ho[1])
	await bekle(2.0)
	await cek("29_holding_olay")
	get_tree().quit()



# ---------- PC sürümü: sayı tuşları, köşe numaraları, Esc, ayarlar
func tus(k: int) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.pressed = b
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await kare(2)


func _pc_ekran() -> bool:
	return DisplayServer.get_name() != "headless" and OS.get_environment("EKRAN_KLASOR") != ""


func _numaralar_dogru(a: Node) -> bool:
	var sira: Array = a._tus_sira
	for i in sira.size():
		var b: Button = sira[i]
		var tk: Control = b.find_child("tus", false, false)
		if tk == null or not tk.visible or (tk.get_child(0) as Label).text != str(i + 1):
			return false
	return not sira.is_empty()


func pc_test() -> void:
	print("PC TEST başladı")
	ol(PC.aktif(), "PC modu açık")
	ol(Durum.grafik == 2, "PC'de grafik varsayılanı Yüksek")
	if _pc_ekran():
		await cek("pc_00_menu")
	await tus(KEY_1)
	await tus(KEY_ESCAPE)
	ol(main.hal == "menu" and main.arayuz.ayar_p == null, "ana menüde sayı tuşu ve Esc bir şey yapmaz")
	await dugme(bul("oyna"))
	await bekle(.4)
	for i in 9:
		if main.arayuz.find_children("hikaye_devam", "Button", true, false).is_empty():
			break
		await dugme(bul("hikaye_devam"))
		await bekle(.15)
	await bekle(.4)
	ol(main.hal == "hazirlik", "hikâyeden sonra oyun başladı")
	ol(get_viewport().msaa_3d == Viewport.MSAA_4X and Engine.max_fps == 60, "PC grafik: 4x kenar yumuşatma, 60 FPS")
	var a: Node = main.arayuz
	ol(_numaralar_dogru(a), "sol düğmelerin köşesinde sırayla 1, 2, 3 yazıyor (%d düğme)" % a._tus_sira.size())
	ol((a.gez["kasa"] as Button).mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND, "düğmelerin üstünde el imleci")
	await tus(KEY_1)
	await bekle(.3)
	ol(main.dukkan.gorunum == "kasa", "1 tuşu kasaya geçiyor")
	# tablette fiyatı klavyeyle yazma: kutu seçiliyken sayı tuşları kısayol değil, Esc yalnız kutudan çıkar
	await dugme(a.gez["tablet"])
	await bekle(.3)
	await dugme(main.tablet.find_child("sek_urun", true, false))
	await bekle(.3)
	var le := main.tablet.find_child("fiyatgir_cay", true, false) as LineEdit
	ol(le != null and le.is_visible_in_tree(), "ürünler sekmesinde fiyat kutusu var")
	if le != null:
		le.grab_focus()
		await kare(2)
		await tus(KEY_2)
		ol(main.tablet.acik and main.dukkan.gorunum == "kasa", "fiyat kutusu seçiliyken 2 tuşu raflara geçmiyor")
		await tus(KEY_ESCAPE)
		ol(main.tablet.acik and get_viewport().gui_get_focus_owner() != le, "Esc önce yalnız fiyat kutusundan çıkıyor")
		var taban := float(Veri.URUN["cay"]["satis"]) * Durum.zam / 100.0
		le.grab_focus()
		await kare(2)
		le.text = Dil.sayi(int(round(taban * 1.13 / 25.0)) * 25)
		le.text_submitted.emit(le.text)
		await kare(2)
		ol(absi(Durum.fiyat_yuzde("cay") - 113) <= 1, "Enter ile yazılan fiyat kaydedildi (%%%d)" % Durum.fiyat_yuzde("cay"))
		ol(le.focus_next != NodePath(""), "Tab sonraki ürünün fiyat kutusuna geçecek şekilde bağlı")
		le.release_focus()
		Durum.fiyat.erase("cay")
	await tus(KEY_ESCAPE)
	await bekle(.3)
	ol(not main.tablet.acik, "Esc ikinci kez basılınca tableti kapatıyor")
	await tus(KEY_2)
	await bekle(.3)
	ol(main.dukkan.gorunum == "raf", "2 tuşu raflara geçiyor")
	await tus(KEY_KP_1)
	await bekle(.3)
	ol(main.dukkan.gorunum == "kasa", "sayı tuş takımındaki 1 de kasaya geçiyor")
	await tus(KEY_3)
	await bekle(.3)
	ol(main.dukkan.gorunum == "dolap", "3 tuşu dolaba geçiyor")
	# fareyle tıklama da aynı işi yapar
	await dugme(a.gez["raf"])
	await bekle(.3)
	ol(main.dukkan.gorunum == "raf", "fareyle Raflar düğmesi")
	# tablet: kendi numarası açar, aynı tuş kapatır; Esc de kapatır
	var ti: int = a._tus_sira.find(a.gez["tablet"]) + 1
	await tus(KEY_0 + ti)
	await bekle(.3)
	ol(main.tablet.acik, "%d tuşu tableti açıyor" % ti)
	if _pc_ekran():
		await cek("pc_02_tablet")
	await tus(KEY_0 + ti)
	await bekle(.2)
	ol(not main.tablet.acik, "aynı tuş tableti kapatıyor")
	await tus(KEY_0 + ti)
	await bekle(.2)
	await tus(KEY_1)
	await bekle(.3)
	ol(not main.tablet.acik and main.dukkan.gorunum == "kasa", "tablet açıkken 1 tuşu tableti kapatıp kasaya geçiyor")
	await tus(KEY_0 + ti)
	await bekle(.2)
	await tus(KEY_ESCAPE)
	await bekle(.2)
	ol(not main.tablet.acik, "Esc tableti kapatıyor")
	# Esc: mola menüsü
	await tus(KEY_ESCAPE)
	await bekle(.2)
	ol(a.ayar_p != null and get_tree().paused, "Esc mola menüsünü açıyor")
	ol(a.ayar_p.find_child("ayar_ekran", true, false) != null and a.ayar_p.find_child("ayar_olcek", true, false) != null, "molada ekran ve yazı boyu ayarı")
	var gr := a.ayar_p.find_child("ayar_grafik", true, false) as Button
	ol(gr.text == Dil.t("Grafik: %s") % Dil.t("Yüksek (60 FPS, keskin kenar)"), "grafik ayarı PC adlarıyla: " + gr.text)
	if _pc_ekran():
		await cek("pc_03_mola")
	var once: String = main.dukkan.gorunum
	await tus(KEY_2)
	ol(main.dukkan.gorunum == once, "molada sayı tuşu ekran değiştirmiyor")
	await dugme(a.ayar_p.find_child("ayar_olcek", true, false))
	await kare(3)
	ol(PC.olcek == 1 and is_equal_approx(get_window().content_scale_factor, 1.15), "yazı boyu Büyük")
	ol((a.ayar_p.find_child("ayar_olcek", true, false) as Button).text == Dil.t("Yazı boyu: %s") % Dil.t("Büyük"), "yazı boyu düğmesi güncellendi")
	await dugme(a.ayar_p.find_child("ayar_olcek", true, false))
	await dugme(a.ayar_p.find_child("ayar_olcek", true, false))
	await kare(3)
	ol(PC.olcek == 0 and is_equal_approx(get_window().content_scale_factor, 1.0), "yazı boyu tekrar Normal")
	var tam := PC.tam_ekran
	await tus(KEY_F11)
	ol(PC.tam_ekran != tam and (a.ayar_p.find_child("ayar_ekran", true, false) as Button).text == Dil.t("Ekran: %s") % (Dil.t("Pencere") if tam else Dil.t("Tam ekran")), "F11 tam ekran / pencere değiştiriyor")
	await tus(KEY_F11)
	await tus(KEY_ESCAPE)
	await bekle(.2)
	ol(a.ayar_p == null and not get_tree().paused, "Esc molayı kapatıp oyuna dönüyor")
	# yeni ekranlar açılınca numaralar kayar
	Durum.para = 50000000
	for k: String in ["genislet", "manav", "dondurucu"]:
		main.gelistirme_al(k)
	await kare(3)
	ol(a._tus_sira.size() >= 7 and _numaralar_dogru(a), "yeni düğmelerle numaralar sırayla (%d düğme)" % a._tus_sira.size())
	var mi: int = a._tus_sira.find(a.gez["manav"]) + 1
	await tus(KEY_0 + mi)
	await bekle(.4)
	ol(main.dukkan.gorunum == "manav", "%d tuşu manava geçiyor" % mi)
	var di: int = a._tus_sira.find(a.gez["dondurucu"]) + 1
	await tus(KEY_0 + di)
	await bekle(.4)
	ol(main.dukkan.gorunum == "dondurucu", "%d tuşu dondurucuya geçiyor" % di)
	if _pc_ekran():
		_doldur(.8)
		main.ana_dugme()
		main._dogum = 9999
		main.plan = []
		await _gelsin([[0, ["ekmek", "cay"]], [12, ["biskuvi"]], [10, ["seker"]]])
		await tus(KEY_1)
		await _kasa_bekle()
		await bekle(1.5)
		await cek("pc_01_kasa")
		await tus(KEY_2)
		await bekle(1.0)
		await cek("pc_04_raflar")
	Engine.set_meta("test_devam", {"adim": adim, "hata": hatalar})
	Durum.olay["market"] = Durum.gun
	Durum.hikaye_bitti = true
	Durum.esya["saat"] = true
	main.markete_tasin()


func market_pc() -> void:
	await bekle(.6)
	await sahne_gec()
	await bekle(.4)
	var a: Node = main.arayuz
	ol(Durum.mekan == "market" and main.hal == "hazirlik", "PC: Halil Market'e taşınıldı")
	ol(_numaralar_dogru(a) and a._tus_sira.size() == 3, "markette Kasa, Reyonlar, Tablet: 1, 2, 3")
	await tus(KEY_2)
	await bekle(.3)
	ol(a.reyon_p != null, "2 tuşu reyon seçiciyi açıyor")
	var rs: Array = a._reyon_sira
	var numarali := 0
	for b: Button in rs:
		if b.find_child("tus", false, false) != null:
			numarali += 1
	ol(numarali == mini(10, rs.size()), "reyon düğmelerinde numara var (%d / %d)" % [numarali, rs.size()])
	if _pc_ekran():
		await cek("pc_05_reyonlar")
	var hedef: Button = rs[1]
	var ad := hedef.name.substr(6)
	await tus(KEY_2)
	await bekle(.4)
	ol(a.reyon_p == null and main.dukkan.gorunum == ad, "reyon seçicide 2 tuşu ikinci reyona geçiyor (%s)" % ad)
	await tus(KEY_2)
	await bekle(.2)
	await tus(KEY_ESCAPE)
	await bekle(.2)
	ol(a.reyon_p == null and not get_tree().paused, "Esc reyon seçiciyi kapatıyor")
	await tus(KEY_1)
	await bekle(.4)
	ol(main.dukkan.gorunum == "kasa", "markette 1 tuşu kasaya geçiyor")
	if _pc_ekran():
		Durum.para = 50000000
		for u: String in Veri.URUN:
			main.urun_al(u)
		_doldur()
		main.ana_dugme()
		main._dogum = 9999
		main.plan = []
		for k in 8:
			main.musteri_gelsin({"tip": Veri.TIPLER[3 + k % 14], "liste": [Durum.urunler[(k * 7) % Durum.urunler.size()]], "kart": false, "poset": false, "veresiye": false, "telefon": false})
			await bekle(.8)
		await bekle(2.0)
		await cek("pc_06_market_kasa")
		main.sahne("a1")
		await bekle(1.0)
		await cek("pc_07_market_koridor")
	print("PC TEST bitti: %d adım, %d hata" % [adim, hatalar])
	if hatalar == 0:
		print("PC TEST OK")
	get_tree().quit(1 if hatalar > 0 else 0)
