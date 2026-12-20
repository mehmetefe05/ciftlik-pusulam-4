"""Para birimi ve dil seçimi için elle yazılmış değişiklikler (ceviri_uygula.py'den sonra çalışır, tekrar çalıştırılabilir)."""
import re, sys
R = sys.argv[1] + '/scripts/'
def yama(dosya, eski, yeni, say=1, regex=False):
    p = R + dosya; t = open(p, encoding='utf8').read()
    if yeni in t: return
    n = len(re.findall(eski, t)) if regex else t.count(eski)
    if n < say: raise SystemExit(f'BULUNAMADI {dosya}: {eski[:70]}')
    t = re.sub(eski, yeni, t) if regex else t.replace(eski, yeni)
    open(p, 'w', encoding='utf8').write(t)

# --- veri.gd
yama('veri.gd', 'const PARALAR := [20000, 10000, 5000, 2000, 1000, 500, 100, 50, 25]', 'static var PARALAR: Array[int] = [20000, 10000, 5000, 2000, 1000, 500, 100, 50, 25]')
yama('veri.gd', r'static func tl\(k: int\) -> String:\n(\t.*\n)+?\treturn \("-" if eksi else ""\) \+ s \+ [^\n]*\n', 'static func tl(k: int) -> String:\n\treturn Dil.tl(k)\n', regex=True)
yama('veri.gd', 'for m: int in [500, 1000, 2000, 5000, 10000, 20000]:', 'for m: int in notlar():')
yama('veri.gd', 'static func bozdur(tutar: int, en_buyuk: int = 20000)', '## Kâğıt paralar, küçükten büyüğe (müşterinin yuvarladığı tutarlar)\nstatic func notlar() -> Array[int]:\n\tvar l: Array[int] = []\n\tfor p: int in PARALAR:\n\t\tif Dil.kagit_mi(p):\n\t\t\tl.push_front(p)\n\treturn l\n\n\nstatic func bozdur(tutar: int, en_buyuk: int = 1 << 30)')
# --- gorsel.gd: paralar
yama('gorsel.gd', 'var k := "para%d" % v\n\tif not _mesh.has(k):\n\t\tif v >= 500:', 'var k := "para%d" % v\n\tif not _mesh.has(k):\n\t\tif Dil.kagit_mi(v):')
yama('gorsel.gd', 'var r: float = {100: .050, 50: .045, 25: .039}[v]', 'var r := Dil.madeni_r(v)')
yama('gorsel.gd', '\tif v >= 500:\n\t\tvar s := resim("para_%d" % (v / 100), .8)', '\tif Dil.kagit_mi(v):\n\t\tvar s := resim(Dil.para_doku(v), .8)')
yama('gorsel.gd', 'm.material_override = duz(Color("a87d1f") if v == 100 else (Color("8d7430") if v == 50 else Color("7f878c")), .35, .6)', 'm.material_override = duz(Dil.madeni_renk(v), .35, .6)')
yama('gorsel.gd', 'q.material_override = resim("madeni_%d" % v, .4)', 'q.material_override = resim(Dil.para_doku(v), .4)')
# --- kasa.gd: çekmece ve paralar
yama('kasa.gd', '\tcekmece.add_child(Gorsel.esya("cekmece"))', '\tcekmece.add_child(Gorsel.esya("cekmece") if Dil.kod == "tr" else _cekmece_govde())')
yama('kasa.gd', '\tfor i in 9:\n\t\tvar d: int = Veri.PARALAR[i]', '\tfor i in Veri.PARALAR.size():\n\t\tvar d: int = Veri.PARALAR[i]')
yama('kasa.gd', 'for k in (7 if i < 6 else 9):', 'for k in (7 if i < Dil.kagit_sayisi() else 9):')
yama('kasa.gd', '\t\t\tif i < 6:\n\t\t\t\tp.position = h +', '\t\t\tif i < Dil.kagit_sayisi():\n\t\t\t\tp.position = h +')
yama('kasa.gd', 'p.position = h + Vector3(rng.randf_range(-.17, .17), -.11 + k * .006', 'p.position = h + Vector3(rng.randf_range(-.17, .17) * _goz_en() / .62, -.11 + k * .006')
yama('kasa.gd', 'func hucre(i: int) -> Vector3:\n\tif i < 6:\n\t\treturn Vector3(-.93 + (i + .5) * .31, 0, .15)\n\treturn Vector3(-.93 + (i - 6 + .5) * .62, 0, .41)',
 'func hucre(i: int) -> Vector3:\n\tvar nk := Dil.kagit_sayisi()\n\tif i < nk:\n\t\treturn Vector3(-.93 + (i + .5) * 1.86 / nk, 0, .15)\n\treturn Vector3(-.93 + (i - nk + .5) * _goz_en(), 0, .41)\n\n\n## Madeni para gözünün genişliği\nfunc _goz_en() -> float:\n\treturn 1.86 / maxi(1, Veri.PARALAR.size() - Dil.kagit_sayisi())\n\n\n## Çekmece gövdesi: göz sayısı para birimine göre (Türkçede hazır model)\nfunc _cekmece_govde() -> Node3D:\n\tvar n := Node3D.new()\n\tvar w := .94\n\tvar d := .52\n\tvar koyu := Gorsel.duz(Gorsel.RENK["koyu"], .5)\n\tvar metal := Gorsel.duz(Gorsel.RENK["metal"], .3, .5)\n\tGorsel.kutu(Vector3(w * 2, .02, d), Vector3(0, -.12, d / 2), koyu, n)\n\tGorsel.kutu(Vector3(w * 2 + .06, .185, .03), Vector3(0, -.0575, d + .015), Gorsel.resim("ahsap", .6), n)\n\tGorsel.kutu(Vector3(.28, .02, .02), Vector3(0, -.04, d + .04), metal, n)\n\tfor x: float in [-w + .0075, w - .0075]:\n\t\tGorsel.kutu(Vector3(.015, .15, d), Vector3(x, -.055, d / 2), koyu, n)\n\tvar nk := Dil.kagit_sayisi()\n\tfor i in nk + 1:\n\t\tGorsel.kutu(Vector3(.012, .11, .30), Vector3(-.93 + i * 1.86 / nk, -.065, .15), metal, n)\n\tGorsel.kutu(Vector3(w * 2, .11, .012), Vector3(0, -.065, .301), metal, n)\n\tvar nm := Veri.PARALAR.size() - nk\n\tfor i in range(1, nm):\n\t\tGorsel.kutu(Vector3(.012, .10, d - .30), Vector3(-.93 + i * 1.86 / nm, -.07, .30 + (d - .30) / 2), metal, n)\n\treturn n')
yama('kasa.gd', '\t\tfor i in 9:\n\t\t\tvar h := hucre(i)\n\t\t\tvar b := Vector2(.155, .16) if i < 6 else Vector2(.31, .12)', '\t\tfor i in Veri.PARALAR.size():\n\t\t\tvar h := hucre(i)\n\t\t\tvar b := Vector2(.93 / Dil.kagit_sayisi(), .16) if i < Dil.kagit_sayisi() else Vector2(_goz_en() / 2, .12)')
yama('kasa.gd', 'var b := Vector2(.17, .09) if int(tabla[i]["v"]) >= 500 else Vector2(.055, .055)', 'var b := Vector2(.17, .09) if Dil.kagit_mi(int(tabla[i]["v"])) else Vector2(.055, .055)')
yama('kasa.gd', '\tif v >= 500:\n\t\treturn TABLA + Vector3(-.20', '\tif Dil.kagit_mi(v):\n\t\treturn TABLA + Vector3(-.20')
yama('kasa.gd', 'Ses.cal("kagit" if v >= 500 else "madeni"', 'Ses.cal("kagit" if Dil.kagit_mi(v) else "madeni"')
# --- arayuz.gd: elle fiyat girişi
yama('arayuz.gd', 'elle_g.text = Dil.t("0 TL")', 'elle_g.text = Dil.isaretli("0")')
yama('arayuz.gd', 'elle_g.text = (elle_s if elle_s != "" else "0") + Dil.t(" TL")', 'elle_g.text = Dil.isaretli(elle_s if elle_s != "" else "0")')
yama('arayuz.gd', 'Veri.tl(ciro - ciro % 100).trim_suffix(Dil.t(" TL"))', 'Dil.sayi(ciro - ciro % 100)')
yama('arayuz.gd', 'var b := dugme(t, 36, Color("6b4a34")', 'var b := dugme(Dil.kesir_isareti() if t == "," else t, 36, Color("6b4a34")')
yama('arayuz.gd', '\telif t == ",":\n\t\tif not "," in elle_s:\n\t\t\telle_s += "," if elle_s != "" else "0,"', '\telif t == ",":\n\t\tvar ks := Dil.kesir_isareti()\n\t\tif not ks in elle_s and int(Dil.p()["ondalik"]) > 0:\n\t\t\telle_s += ks if elle_s != "" else "0" + ks')
yama('arayuz.gd', 'and not ("," in elle_s and elle_s.get_slice(",", 1).length() >= 2)', 'and not (Dil.kesir_isareti() in elle_s and elle_s.get_slice(Dil.kesir_isareti(), 1).length() >= 2)')
yama('arayuz.gd', r'static func elle_kurus\(t: String\) -> int:\n(\t.*\n)+?\treturn int\(a\) \* 100 \+ int\(b\)\n', 'static func elle_kurus(t: String) -> int:\n\treturn Dil.elle(t)\n', regex=True)
# --- durum.gd: dil en başta
yama('durum.gd', 'func _ready() -> void:\n\tsifirla()', 'func _ready() -> void:\n\tDil.basla()\n\tsifirla()')
print('yama tamam')
# --- dil seçimi: ana menü ve mola menüsü
yama('arayuz.gd', '''		var y := dugme(Dil.t("Yeni oyun"), 32, Color("6b4a34"), func() -> void: _yeni_sor())
		y.custom_minimum_size.y = 84
		v.add_child(y)
''', '''		var y := dugme(Dil.t("Yeni oyun"), 32, Color("6b4a34"), func() -> void: _yeni_sor())
		y.custom_minimum_size.y = 84
		v.add_child(y)
	var dl := dugme(Dil.t("Dil: %s") % Dil.AD[Dil.kod], 30, Color("3c4a5c"), func() -> void: dil_sec_ac())
	dl.name = "dil_dugme"
	dl.custom_minimum_size.y = 76
	v.add_child(dl)


## Dil ve para birimi seçimi; seçince ekran baştan kurulur
func dil_sec_ac() -> void:
	var p := _karart(.5)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.name = "dil_panel"
	var v := _orta(p, 640)
	var b := yazi(Dil.t("Dil ve para birimi"), 40, KIRMIZI, 900)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(b)
	for k: String in Dil.DILLER:
		var d := dugme("%s  ·  %s" % [Dil.AD[k], Dil.ULKE[k]], 32, YESIL if k == Dil.kod else Color("6b4a34"), func() -> void:
			get_tree().paused = false
			Durum.kaydet()
			Dil.degistir(k)
			get_tree().reload_current_scene())
		d.name = "dil_" + k
		d.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		v.add_child(d)
	var vz := dugme(Dil.t("Vazgeç"), 30, Color("3c4a5c"), func() -> void: p.queue_free())
	v.add_child(vz)
''')
yama('arayuz.gd', '''	var am := dugme(Dil.t("Ana menüye dön"), 30,''', '''	var dl := dugme(Dil.t("Dil: %s") % Dil.AD[Dil.kod], 30, Color("3c4a5c"), func() -> void: dil_sec_ac())
	dl.name = "dil_dugme"
	v.add_child(dl)
	var am := dugme(Dil.t("Ana menüye dön"), 30,''')
print('yama 2 tamam')
# --- ondalık ayırıcı dile göre
yama('kasa.gd', 'terazi_l.text = terazi_l.text.replace(".", ",")', 'terazi_l.text = terazi_l.text.replace(".", Dil.kesir_isareti())')
yama('main.gd', 'String.num(2.3 - .36 * s, 1).replace(".", ",")', 'String.num(2.3 - .36 * s, 1).replace(".", Dil.kesir_isareti())')
print('yama 3 tamam')
# --- test.gd: testler her dilde çalışsın (Türkçe metin karşılaştırmaları ve elle fiyat girişi)
yama('test.gd', '''for ch: String in Veri.tl(Durum.satis(e["u"])).trim_suffix(" TL").replace(".", ""):
						await dugme(bul("elle_" + ({",": "virgul"}.get(ch, ch) as String)))''', '''for ch: String in Dil.sayi(Durum.satis(e["u"])).replace(Dil.p()["bin"], ""):
						await dugme(bul("elle_" + ({Dil.kesir_isareti(): "virgul"}.get(ch, ch) as String)))''')
yama('test.gd', '''## Kasadaki müşteriyi baştan sona hallet
func musteriyi_bitir(''', '''## Elle fiyat girişi: tutarı seçili para biriminde tuşlar
func _fiyat_yaz(k: int) -> void:
	for ch: String in Dil.sayi(k).replace(Dil.p()["bin"], ""):
		await dugme(bul("elle_" + ({Dil.kesir_isareti(): "virgul"}.get(ch, ch) as String)))


## Kasadaki müşteriyi baştan sona hallet
func musteriyi_bitir(''')
yama('test.gd', 'ol(Veri.tl(123450) == "1.234,50 TL" and Veri.tl(-5000) == "-50 TL", "para yazımı")', 'ol(Dil.kod != "tr" or (Veri.tl(123450) == "1.234,50 TL" and Veri.tl(-5000) == "-50 TL"), "para yazımı")')
yama('test.gd', 'main.tablet._durum("barkod") == "3. günde açılır"', 'main.tablet._durum("barkod") == Dil.t("%d. günde açılır") % 3')
yama('test.gd', 'main.arayuz.n_l["u"].text == "Sen hesapla"', 'main.arayuz.n_l["u"].text == Dil.t("Sen hesapla")')
yama('test.gd', '''	for c: String in str(fc / 100 + 1):
		await dugme(bul("elle_" + c))
	await dugme(bul("elle_gir"))''', '''	await _fiyat_yaz(fc + 1000)
	await dugme(bul("elle_gir"))''')
yama('test.gd', '''	for c: String in str(fc / 100):
		await dugme(bul("elle_" + c))
	if fc % 100 != 0:
		await dugme(bul("elle_virgul"))
		for c: String in ("%02d" % (fc % 100)):
			await dugme(bul("elle_" + c))
	await dugme(bul("elle_gir"))''', '''	await _fiyat_yaz(fc)
	await dugme(bul("elle_gir"))''')
yama('test.gd', 'ol(main.seviye_acik("tedarikci", 5).contains("%10"),', 'ol(main.seviye_acik("tedarikci", 5).contains("10"),')
if 'DIL EKSIK' not in open(R + 'test.gd', encoding='utf8').read(): yama('test.gd', r'\n(\tprint\("SELFTEST %s: %d adım, %d hata" % \["OK" if hatalar == 0 else "BAŞARISIZ", adim, hatalar\]\)\n)(?![\s\S]*SELFTEST %s)', '\n\tif Dil.kod != "tr":\n\t\tprint("DIL %s eksik çeviri: %d" % [Dil.kod, Dil.eksik.size()])\n\t\tfor e: String in Dil.eksik:\n\t\t\tprint("DIL EKSIK: ", e.c_escape())\n\\1', regex=True)
print('yama test tamam')
# --- unvan Türkçe anahtar olarak saklanır, gösterirken çevrilir (dil değişse de kayıt bozulmaz, kral sahnesi her dilde çalışır)
for a in ['Market Sahibi', 'Zincir Sahibi', 'Bölge Patronu', 'Şehrin Perakende Kralı']:
    yama('holding.gd', f'\t\tu = Dil.t("{a}")', f'\t\tu = "{a}"')
yama('holding.gd', 'var sira := ["", Dil.t("Usta Bakkal"), Dil.t("Market Sahibi"), Dil.t("Zincir Sahibi"), Dil.t("Bölge Patronu"), Dil.t("Şehrin Perakende Kralı")]', 'var sira := ["", "Usta Bakkal", "Market Sahibi", "Zincir Sahibi", "Bölge Patronu", "Şehrin Perakende Kralı"]')
yama('holding.gd', 'olaylar.append(Dil.t("Yeni unvan: %s!") % u)', 'olaylar.append(Dil.t("Yeni unvan: %s!") % Dil.t(u))')
yama('olay.gd', 'Durum.unvan = Dil.t("Usta Bakkal")', 'Durum.unvan = "Usta Bakkal"')
yama('tablet.gd', 'Dil.t("Unvanın: ") + Durum.unvan', 'Dil.t("Unvanın: ") + Dil.t(Durum.unvan)')
print('yama unvan tamam')
yama('test.gd', 'a1.begins_with("Yirmi beş")', 'a1 == Dil.t("Yirmi beş nöbet daha. Hanım şimdiden bahçe planı yapıyor.")')
yama('test.gd', 'return "bakkalı" in x), "eski bakkal gelir getiriyor")', 'return x.begins_with(Dil.t("Dedenin bakkalı (Osman Abi bakıyor): +%s").get_slice("%", 0))), "eski bakkal gelir getiriyor")')
yama('test.gd', 'return "ünü" in x), "kâr edince market ünü yükseldi', 'return x.begins_with(Dil.t("Halil Market\'in ünü yayıldı: %d. seviye! Daha çok müşteri geliyor, sepetler daha dolu.").get_slice("%", 0))), "kâr edince market ünü yükseldi')
yama('test.gd', 'return "Kamyon" in x), "kamyon yetmeyince uyarı")', 'return x.begins_with(Dil.t("Kamyonlar yetmedi: %s yarım mal ile çalıştı. Kamyon al.").get_slice("%", 0))), "kamyon yetmeyince uyarı")')
print('yama test 2 tamam')
# temassız kart testi: parmak, kart tam POS'un üstüne gelecek yere sürüklenir (kart parmağa göre kaymalı tutulur)
yama('test.gd', '''			var q := ekr(Kasa.KP + Vector3(0, .20, -.19))
			bas(p, true)
			await kare(1)''', '''			bas(p, true)
			await kare(1)
			var fk: Vector3 = ks.tut.get("fark", Vector3.ZERO)
			var q := ekr(Vector3(Kasa.KP.x + fk.x, Kasa.Y + .14, Kasa.KP.z - .19 + fk.z))''')
print('yama temas tamam')
# Ucuz Zincir cephesindeki 3D yazılar: çeviri Türkçesinden uzunsa yazı küçülür, tabeladan taşmaz
yama('dukkan.gd', '''	l.font_size = boy
	l.pixel_size = .004
	l.modulate = renk''', '''	l.font_size = boy
	if Dil.kod != "tr":
		var a := Dil.asil(t)
		if a != t:
			var w0 := l.font.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			var w1 := l.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
			if w1 > w0 * 1.1:
				l.font_size = maxi(8, int(boy * w0 * 1.1 / w1))
	l.pixel_size = .004
	l.modulate = renk''')
print('yama zincir yazi tamam')
yama('dukkan.gd', '\tl.outline_size = cz\n', '\tl.outline_size = cz * l.font_size / boy\n')
# kapıdaki AÇIK/KAPALI levhası: uzun çeviri levhaya sığacak kadar küçülür
yama('dukkan.gd', '''			l.text = Dil.t("AÇIK") if kapi_acik else Dil.t("KAPALI")
''', '''			l.text = Dil.t("AÇIK") if kapi_acik else Dil.t("KAPALI")
			var _w := l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
			l.font_size = mini(54, int(54 * l.font.get_string_size("KAPALI", HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x / maxf(1.0, _w)))
''')
print('yama kapi yazi tamam')
yama('test.gd', '(l as Label3D).text == "UCUZ ZİNCİR"', '(l as Label3D).text == Dil.t("UCUZ ZİNCİR")')
print('yama test 3 tamam')
# grafik düğmesi basılınca da çevrili yazsın (iki dalda da)
yama('arayuz.gd', '.text = "Grafik: %s" % gad[Durum.grafik]', '.text = Dil.t("Grafik: %s") % gad[Durum.grafik]')
# --- yalnızca PC dalı: PC testindeki Türkçe yazı karşılaştırmaları
import os
if os.path.exists(R + 'pc.gd'):
    yama('test.gd', 'ol(gr.text.begins_with("Grafik: Yüksek"), "grafik ayarı PC adlarıyla: " + gr.text)', 'ol(gr.text == Dil.t("Grafik: %s") % Dil.t("Yüksek (60 FPS, keskin kenar)"), "grafik ayarı PC adlarıyla: " + gr.text)')
    yama('test.gd', '.text == "Yazı boyu: Büyük", "yazı boyu düğmesi güncellendi")', '.text == Dil.t("Yazı boyu: %s") % Dil.t("Büyük"), "yazı boyu düğmesi güncellendi")')
    yama('test.gd', '.text == ("Ekran: Pencere" if tam else "Ekran: Tam ekran"), "F11', '.text == Dil.t("Ekran: %s") % (Dil.t("Pencere") if tam else Dil.t("Tam ekran")), "F11')
    print('yama pc test tamam')
