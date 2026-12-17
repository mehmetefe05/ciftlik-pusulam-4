# Döner Ustası 3D - Godot 4 (sürüm 9: ana menü, eğitim, günlük ödül, başarımlar, ayarlar).
# Her gün hazırlıkla başlar: küvetler boştur, döner kesilir, sebze doğranır.
# "Dükkânı Aç" denince müşteriler gelir (aynı anda birkaç kişi).
# Dürüm tahtada yukarı kaydırılarak sarılır, sonra müşteriye sürüklenir.
# Mağazadan geliştirme, dekor, yeni menü (et döner, iskender, patates, içecek)
# ve sos/baharat alınır. Oyun kendini kaydeder.
extends Node3D

const SAVE_PATH := "user://kayit.json"
const DAY_LEN := 120.0
const COUNTER_Y := 1.08
const HOLD_Y := 1.2
const PAN_DEPTH := 0.08
const PORTION := 4
const CUT_COOLDOWN := 0.4
const DONER_S := 0.9
const FRY_TIME := 5.0
const FRY_CAP := 6
const TOPS := ["domates", "sogan", "marul"]
const TOP_NAMES := {"domates": "Domates", "sogan": "Soğan", "marul": "Marul"}
const TOP_TEX := {"domates": "tomato_slice", "sogan": "onion_ring", "marul": "lettuce_leaf"}
const PILE_TEX := {"domates": "tomato_pile", "sogan": "onion_pile", "marul": "lettuce_pile"}
const SKIN_TEX := {"domates": "tomato_skin", "sogan": "onion_skin", "marul": "lettuce_skin"}
const MEATS := ["tavuk", "et"]
const MEAT_NAMES := {"tavuk": "Tavuk", "et": "Et"}
const MEAT_TINT := {"tavuk": Color(1, 1, 1), "et": Color(0.78, 0.55, 0.48)}

# Tezgâh. Kameraya yakın sıra z≈0.45, uzak sıra z≈0.97
const SPIT_POS := {"tavuk": Vector3(-1.8, 0, 0.95), "et": Vector3(-1.22, 0, 0.95)}
const MEAT_TRAY := {"tavuk": Vector3(-1.8, 0, 0.42), "et": Vector3(-1.32, 0, 0.42)}
const P_DONER := Vector3(-1.8, 0, 0.95)
const P_MEAT := Vector3(-1.8, 0, 0.42)
const MEAT_PAN := Vector2(0.4, 0.26)
const P_PLATES := Vector3(-0.75, 0, 0.42)
const P_LAVAS := Vector3(-0.66, 0, 0.95)
const P_EKMEK := Vector3(-0.3, 0, 0.95)
const P_BOARD := Vector3(0.0, 0, 0.45)
const P_TRAY := {"domates": Vector3(0.06, 0, 0.95), "sogan": Vector3(0.36, 0, 0.95), "marul": Vector3(0.66, 0, 0.95)}
const TOP_PAN := Vector2(0.27, 0.26)
const P_FRYER := Vector3(0.55, 0, 0.42)
const P_FRIES := Vector3(0.85, 0, 0.45)
const P_CUT := Vector3(1.38, 0, 0.45)
const P_VEG := {"domates": Vector3(1.22, 0, 0.45), "sogan": Vector3(1.38, 0, 0.45), "marul": Vector3(1.55, 0, 0.45)}
const P_DRINKS := Vector3(1.7, 0, 0.95)
const P_AYRAN := Vector3(1.63, 0, 0.95)
const P_KOLA := Vector3(1.77, 0, 0.95)
const P_CHOPPER := Vector3(1.95, 0, 0.42)
const P_TRASH := Vector3(2.03, 0, 0.95)
const EXTRA_Z := 0.95
const EXTRAS := {
	"aci_sos": {"ad": "acı sos", "x": 0.93, "renk": Color(0.7, 0.08, 0.04), "tip": "sos", "acan": "aci_sos"},
	"mayonez": {"ad": "mayonez", "x": 1.03, "renk": Color(0.97, 0.92, 0.7), "tip": "sos", "acan": "mayonez"},
	"ketcap": {"ad": "ketçap", "x": 1.13, "renk": Color(0.85, 0.1, 0.08), "tip": "sos", "acan": "ketcap"},
	"yogurt": {"ad": "yoğurt", "x": 1.23, "renk": Color(0.97, 0.97, 0.95), "tip": "sos", "acan": "iskender"},
	"pul_biber": {"ad": "pul biber", "x": 1.35, "renk": Color(0.75, 0.15, 0.05), "tip": "baharat", "acan": "pul_biber"},
	"sumak": {"ad": "sumak", "x": 1.45, "renk": Color(0.45, 0.08, 0.18), "tip": "baharat", "acan": "sumak"},
}
const DRINKS := {"ayran": 30, "kola": 35}
const FRIES_PRICE := 45
const CHARS := ["character-male-a", "character-male-b", "character-male-c", "character-male-e", "character-male-f",
	"character-female-a", "character-female-b", "character-female-c", "character-female-d", "character-female-e", "character-female-f"]
const INSPECTOR_CHAR := "character-male-d"
const EVENTS := {
	"mac": {"ad": "Maç günü!", "acik": "Bugün maç var: kalabalık ve aceleci müşteriler, ama bahşişler bol.", "gun": 2},
	"denetim": {"ad": "Belediye denetimi", "acik": "Gün ortasında müfettiş gelecek. Küvetlerin dolu olsun!", "gun": 3},
	"elektrik": {"ad": "Elektrik kesintisi", "acik": "Bugün bir ara elektrik kesilebilir. Küvetleri önceden doldur!", "gun": 3},
	"iftar": {"ad": "İftar vakti", "acik": "Günün son 35 saniyesinde iftar kalabalığı gelir, herkes biraz fazla öder.", "gun": 4},
}
const INSPECTOR := {"ad": "Müfettiş", "sabir": 5.0, "bahsis": 0.0, "w": 0, "soz": ["Belediye denetimi! Küvetlere bakacağım."]}
const HAPPY := ["Mis gibi olmuş!", "Ellerine sağlık usta!", "Bu dükkânın dönerine bayılıyorum!", "Tam istediğim gibi!", "Yine gelirim!"]
const ANGRY := ["Bu ne böyle?!", "Ben bunu istemedim ki...", "Bir daha gelmem!"]
const BORED := ["Çok bekledim, gidiyorum!", "Ooof, bu kadar sürmez ki!"]
const SPOTS := [-0.6, 0.4, 1.4]
const SPOT_Z := 2.0
const DOOR_SPOT := Vector3(2.15, 0, 11.0)
const DOOR_IN := Vector3(2.15, 0, 7.9)

const SHOP := {
	"kuvet": {"ad": "Büyük küvetler", "acik": "Et ve sebze küvetleri daha çok alır.", "fiyat": [600, 1500], "gun": 1, "kat": "gelistirme"},
	"bicak": {"ad": "Keskin bıçak", "acik": "Her kesişte daha çok et düşer.", "fiyat": [500, 1400], "gun": 2, "kat": "gelistirme"},
	"dograyici": {"ad": "Otomatik doğrayıcı", "acik": "Dükkân açıkken sebze küvetlerini yavaş yavaş doldurur.", "fiyat": [2000], "gun": 4, "kat": "gelistirme"},
	"ayran": {"ad": "Ayran", "acik": "Kasadan soğuk ayran: müşteriye sürükle (30 TL).", "fiyat": [400], "gun": 2, "kat": "menu"},
	"kola": {"ad": "Kola", "acik": "Kutu kola: müşteriye sürükle (35 TL).", "fiyat": [500], "gun": 2, "kat": "menu"},
	"patates": {"ad": "Patates kızartması", "acik": "Fritöz: dokun, kızarsın, müşteriye sürükle (45 TL).", "fiyat": [1200], "gun": 3, "kat": "menu"},
	"et_doner": {"ad": "Et döner", "acik": "İkinci ocak ve et döner. Et dürüm 150 TL, et ekmek 130 TL.", "fiyat": [1800], "gun": 3, "kat": "menu"},
	"iskender": {"ad": "İskender", "acik": "Tabakta et döner, domates sosu ve yoğurt (220 TL). Et döner gerekir.", "fiyat": [2500], "gun": 5, "kat": "menu", "gerek": "et_doner"},
	"aci_sos": {"ad": "Acı sos", "acik": "Şişeyi tahtaya sürükle. İsteyene +5 TL.", "fiyat": [300], "gun": 2, "kat": "sos"},
	"mayonez": {"ad": "Mayonez", "acik": "Şişeyi tahtaya sürükle. İsteyene +5 TL.", "fiyat": [300], "gun": 2, "kat": "sos"},
	"ketcap": {"ad": "Ketçap", "acik": "Şişeyi tahtaya sürükle. İsteyene +5 TL.", "fiyat": [300], "gun": 3, "kat": "sos"},
	"pul_biber": {"ad": "Pul biber", "acik": "Baharatlığı tahtaya sürükle. İsteyene +5 TL.", "fiyat": [250], "gun": 3, "kat": "sos"},
	"sumak": {"ad": "Sumak", "acik": "Baharatlığı tahtaya sürükle. İsteyene +5 TL.", "fiyat": [250], "gun": 4, "kat": "sos"},
	"bitki": {"ad": "Saksı bitkileri", "acik": "Dükkân şenlenir, bahşiş +%5.", "fiyat": [400], "gun": 1, "kat": "dekor"},
	"boya": {"ad": "Sıcak duvar boyası", "acik": "Daha sıcak bir dükkân, bahşiş +%5.", "fiyat": [700], "gun": 2, "kat": "dekor"},
	"tabela": {"ad": "Neon tabela", "acik": "Kapı üstünde parlayan neon, bahşiş +%5.", "fiyat": [800], "gun": 2, "kat": "dekor"},
	"masa": {"ad": "Masa ve sandalyeler", "acik": "Oturup yiyen müşteriler, bahşiş +%5.", "fiyat": [1200], "gun": 3, "kat": "dekor"},
	"altin_tezgah": {"ad": "Altın tezgâh", "acik": "Parıl parıl altın tezgâh üstü, bahşiş +%5.", "fiyat": [5000], "gun": 5, "kat": "dekor"},
}
const ACH := {
	"ilk": {"ad": "İlk Lokma", "acik": "İlk siparişini ver.", "odul": 100},
	"yuz": {"ad": "Yüzlük Usta", "acik": "Toplam 100 sipariş ver.", "odul": 1000},
	"kusursuz": {"ad": "Kusursuz Gün", "acik": "Hiç müşteri kaçırmadan en az 5 sipariş verdiğin bir gün geçir.", "odul": 300},
	"sarici": {"ad": "Usta Sarıcı", "acik": "10 dürümü mükemmel sar.", "odul": 300},
	"uc_yildiz": {"ad": "Üç Yıldız", "acik": "Bir günü 3 yıldızla bitir.", "odul": 200},
	"zengin": {"ad": "Zengin Esnaf", "acik": "Kasada 10.000 TL biriktir.", "odul": 500},
	"tam_menu": {"ad": "Tam Menü", "acik": "Menüdeki her şeyi aç.", "odul": 1000},
	"denetim": {"ad": "Temiz Dükkân", "acik": "Belediye denetiminden geç.", "odul": 200},
}
const TABS := [["gelistirme", "Geliştirme"], ["menu", "Menü"], ["sos", "Sos & Baharat"], ["dekor", "Dekor"]]
const CTYPES := [
	{"ad": "Öğrenci", "sabir": 0.75, "bahsis": 0.0, "w": 3, "soz": ["Abi hızlı olsun, derse yetişeceğim!", "Bol olsun abi, çok açım!"]},
	{"ad": "Turist", "sabir": 1.0, "bahsis": 0.3, "w": 2, "soz": ["Hello! Döner please!", "Merhaba! Çok güzel kokuyor!"]},
	{"ad": "Müdavim", "sabir": 1.25, "bahsis": 0.1, "w": 2, "soz": ["Her zamankinden usta!", "Selam usta, bildiğin gibi."]},
	{"ad": "Mızmız", "sabir": 0.9, "bahsis": 0.0, "w": 1, "soz": ["Hmm... bakalım, şöyle olsun:", "Geçen sefer az koymuştun!"]},
]

var day := 1
var cash := 0
var earned := 0
var tips := 0
var served := 0
var lost := 0
var time_left := DAY_LEN
var phase := "hazirlik"   # hazirlik, acik, bitti
var lv := {}
var stars_total := 0
var last_stars := 0
var regular_order := {}
var rng := RandomNumberGenerator.new()
var save_timer := 0.0
var selftest := false

var meat_counts := {"tavuk": 0, "et": 0}
var top_counts := {"domates": 0, "sogan": 0, "marul": 0}
var cut_cd := 0.0
var cut_spit := "tavuk"
var chopping := false
var chopper_t := 0.0
var fries := 0
var frying := false
var fry_t := 0.0

var plate_base := ""
var plate_mtype := ""
var plate_tops: Array[String] = []
var plate_extras: Array[String] = []
var plate_wrapped := false
var wrap_q := 0.0

var dragging := ""
var held: Node3D = null
var cutting := false
var cut_start_y := 0.0
var wrapping := false
var wrap_start := Vector2.ZERO

var customers: Array = []
var spawn_in := 2.0
var cid_next := 0
var event := ""
var event_fired := false
var power_off := 0.0
var lights: Array = []
var glow_mats: Array = []
var env_ref: Environment
var char_cache := {}
var sun_light: DirectionalLight3D
var street_lights: Array = []
var night_mats: Array = []
var passers: Array = []
var cars: Array = []
var music: AudioStreamPlayer
var tod := 8.5
var menu_open := false
var settings := {"muzik": true, "ses": true}
var ach_done := {}
var total_served := 0
var perfect_wraps := 0
var reward_date := ""
var reward_streak := 0
var tut_step := -1
var tut_done := false
var tut_timer := 0.0
var screen_mode := false
var ad_used := false
var sizzle: AudioStreamPlayer3D
var counter_top: MeshInstance3D
var menu_btn: Button
var menu_play: Button
var menu_panel: Control
var info_panel: PanelContainer
var settings_panel: PanelContainer
var ach_panel: PanelContainer
var ach_list: VBoxContainer
var reward_panel: PanelContainer
var reward_label: Label
var ad_panel: PanelContainer
var ad_label: Label
var end_ad_btn: Button
var music_btn: Button
var sfx_btn: Button
var toast_box: VBoxContainer
var tut_banner: PanelContainer
var tut_label: Label
var tut_arrow: Node3D

var cam: Camera3D
var mats := {}
var texs := {}
var models := {}
var fill_cache := {}
var fill_layers := {}
var sfx := {}
var spits := {}
var knife: Node3D
var chop_knife: Node3D
var meat_fills := {}
var top_fill := {}
var board_items: Node3D
var wall_mat: StandardMaterial3D
var decor := {}
var stations := {}
var chopper_light: StandardMaterial3D
var fries_fill: MeshInstance3D
var basket: Node3D
var oil_mat: StandardMaterial3D

var ui_root: Control
var lbl_top: Label
var lbl_msg: Label
var prep_box: HBoxContainer
var end_panel: PanelContainer
var end_label: Label
var end_stars: HBoxContainer
var shop_panel: PanelContainer
var shop_list: VBoxContainer
var shop_cash: Label
var shop_tab := "gelistirme"


func _ready() -> void:
	rng.randomize()
	selftest = "selftest" in OS.get_cmdline_user_args()
	screen_mode = "ekran" in OS.get_cmdline_user_args()
	_build_world()
	_build_ui()
	_build_audio()
	_build_steam()
	_build_menus()
	if not selftest and not screen_mode:
		_load()
	_apply_settings()
	_apply_unlocks()
	_refresh_meat_tray()
	for t in TOPS:
		_refresh_top_tray(t)
	_refresh_fries()
	_rebuild_board()
	_refresh_ui()
	if phase == "bitti":
		_show_end()
	elif phase == "hazirlik":
		if event != "":
			_say("%s %s" % [EVENTS[event]["ad"], EVENTS[event]["acik"]])
		else:
			_say("Hazırlık: döneri kes, sebzeleri doğra. Hazır olunca dükkânı aç!")
	if selftest:
		get_tree().create_timer(110.0).timeout.connect(_selftest_timeout)
		_selftest.call_deferred()
	elif screen_mode:
		_screens.call_deferred()
	else:
		_open_menu()


func lvl(k: String) -> int:
	return int(lv.get(k, 0))


func has(k: String) -> bool:
	return lvl(k) > 0


func meat_cap() -> int:
	return 12 + 6 * lvl("kuvet")


func top_cap() -> int:
	return 10 + 5 * lvl("kuvet")


func decor_bonus() -> float:
	var b := 0.0
	for k in SHOP:
		if SHOP[k]["kat"] == "dekor" and has(k):
			b += 0.05
	return b


# ================= Kayıt =================

func _save() -> void:
	if selftest:
		return
	var d := {
		"day": day, "cash": cash, "time_left": time_left, "earned": earned, "tips": tips, "served": served,
		"lost": lost, "meats": meat_counts, "tops": top_counts, "fries": fries, "base": plate_base,
		"mtype": plate_mtype, "ptops": plate_tops, "pext": plate_extras, "sarili": plate_wrapped, "sq": wrap_q,
		"faz": phase, "ayar": settings, "basarim": ach_done, "toplam": total_served, "sarma": perfect_wraps, "odul_tarih": reward_date, "odul_seri": reward_streak, "egitim": tut_done, "reklam": ad_used, "olay": event, "olay_oldu": event_fired, "lv": lv, "yildiz": stars_total, "son_yildiz": last_stars, "mudavim": regular_order,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	day = int(d.get("day", 1))
	cash = int(d.get("cash", 0))
	time_left = float(d.get("time_left", DAY_LEN))
	earned = int(d.get("earned", 0))
	tips = int(d.get("tips", 0))
	served = int(d.get("served", 0))
	lost = int(d.get("lost", 0))
	var lvd = d.get("lv", {})
	if typeof(lvd) == TYPE_DICTIONARY:
		for k in lvd:
			lv[str(k)] = int(lvd[k])
	stars_total = int(d.get("yildiz", 0))
	last_stars = int(d.get("son_yildiz", 0))
	var ro = d.get("mudavim", {})
	if typeof(ro) == TYPE_DICTIONARY:
		regular_order = ro
	var md = d.get("meats", {})
	if typeof(md) == TYPE_DICTIONARY:
		for m in MEATS:
			meat_counts[m] = clampi(int(md.get(m, 0)), 0, meat_cap())
	else:
		meat_counts["tavuk"] = clampi(int(d.get("meat", 0)), 0, meat_cap())
	var tops_d = d.get("tops", {})
	if typeof(tops_d) == TYPE_DICTIONARY:
		for t in TOPS:
			top_counts[t] = clampi(int(tops_d.get(t, 0)), 0, top_cap())
	fries = clampi(int(d.get("fries", 0)), 0, FRY_CAP)
	plate_base = str(d.get("base", ""))
	plate_mtype = str(d.get("mtype", "tavuk" if int(d.get("pmeat", 0)) > 0 else ""))
	plate_tops.clear()
	for t in d.get("ptops", []):
		plate_tops.append(str(t))
	plate_extras.clear()
	for t in d.get("pext", []):
		plate_extras.append(str(t))
	plate_wrapped = bool(d.get("sarili", false))
	wrap_q = float(d.get("sq", 0.0))
	var st = d.get("ayar", {})
	if typeof(st) == TYPE_DICTIONARY:
		for k in st:
			settings[str(k)] = bool(st[k])
	var ad = d.get("basarim", {})
	if typeof(ad) == TYPE_DICTIONARY:
		ach_done = ad
	total_served = int(d.get("toplam", 0))
	perfect_wraps = int(d.get("sarma", 0))
	reward_date = str(d.get("odul_tarih", ""))
	reward_streak = int(d.get("odul_seri", 0))
	tut_done = bool(d.get("egitim", day > 1))
	ad_used = bool(d.get("reklam", false))
	event = str(d.get("olay", ""))
	event_fired = bool(d.get("olay_oldu", false))
	phase = str(d.get("faz", "hazirlik"))
	if not phase in ["hazirlik", "acik", "bitti"]:
		phase = "hazirlik"
	if d.has("bitti") and bool(d["bitti"]):
		phase = "bitti"
	if phase == "acik" and time_left <= 0.0:
		phase = "bitti"


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()


# ================= Dokular, malzemeler, modeller =================

func _tex(path: String) -> Texture2D:
	if texs.has(path):
		return texs[path]
	var src: Texture2D = load(path)
	var t: Texture2D = src
	if src:
		var img := src.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			t = ImageTexture.create_from_image(img)
	texs[path] = t
	return t


func _mat(tex: String, tint: Color = Color.WHITE, tri: float = 0.0, alpha: bool = false, normal: String = "", rough: float = 0.85) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s|%s" % [tex, tint.to_html(), tri, alpha, normal, rough]
	if mats.has(key):
		return mats[key]
	var m := StandardMaterial3D.new()
	if tex != "":
		m.albedo_texture = _tex(tex if tex.begins_with("res://") else "res://tex/%s.png" % tex)
	m.albedo_color = tint
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = _tex(normal)
	if tri > 0.0:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(tri, tri, tri)
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mats[key] = m
	return m


func _ph(name: String, tint: Color = Color.WHITE, tri: float = 1.0, rough: float = 0.8) -> StandardMaterial3D:
	return _mat("res://tex/ph/%s_diff.jpg" % name, tint, tri, false, "res://tex/ph/%s_nor.jpg" % name, rough)


func _plain(c: Color, rough: float = 0.7) -> StandardMaterial3D:
	return _mat("", c, 0.0, false, "", rough)


func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _model(name: String) -> Node3D:
	if not models.has(name):
		models[name] = load("res://models/%s.glb" % name)
	var ps: PackedScene = models[name]
	return ps.instantiate() as Node3D


func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


func _first_material(n: Node3D) -> StandardMaterial3D:
	for mi in _meshes(n):
		var m := mi.mesh.surface_get_material(0)
		if m is StandardMaterial3D:
			var d: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
			mi.set_surface_override_material(0, d)
			return d
	return StandardMaterial3D.new()


func _replace_material(n: Node3D, mat_name: String, fallback_index: int, m: Material) -> void:
	for mi in _meshes(n):
		var done := false
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm and sm.resource_name.contains(mat_name):
				mi.set_surface_override_material(i, m)
				done = true
		if not done and fallback_index < mi.mesh.get_surface_count():
			mi.set_surface_override_material(fallback_index, m)


func _layer(name: String) -> Image:
	if not fill_layers.has(name):
		var src: Texture2D = load("res://tex/fill_%s.png" % name)
		var li := src.get_image()
		if li.is_compressed():
			li.decompress()
		li.convert(Image.FORMAT_RGBA8)
		fill_layers[name] = li
	return fill_layers[name]


func _fill_tex(mtype: String, tops: Array, extras: Array, iskender: bool) -> Texture2D:
	var key := "%s|%s|%s|%s" % [mtype, ",".join(PackedStringArray(tops)), ",".join(PackedStringArray(extras)), iskender]
	if fill_cache.has(key):
		return fill_cache[key]
	var img := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var order: Array[String] = []
	if mtype == "tavuk":
		order.append("et")
	elif mtype == "et":
		order.append("kirmizi")
	if iskender:
		order.append("sos_domates")
	for t in ["marul", "domates", "sogan"]:
		if tops.has(t):
			order.append(t)
	for e in EXTRAS:
		if extras.has(e):
			order.append(e)
	for t in order:
		img.blend_rect(_layer(t), Rect2i(0, 0, 512, 256), Vector2i.ZERO)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	fill_cache[key] = tex
	return tex


func _plate_tex() -> Texture2D:
	return _fill_tex(plate_mtype, plate_tops, plate_extras, plate_base == "İskender")


func _fill_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.4
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _fill_quad(size: Vector2, tex: Texture2D, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = _fill_mat(tex)
	mi.position = pos
	mi.rotation_degrees = Vector3(-90, 0, 0)
	parent.add_child(mi)
	return mi


func _box(size: Vector3, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _cyl(top: float, bottom: float, h: float, pos: Vector3, m: Material, parent: Node3D = null, seg: int = 24) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _sphere(r: float, pos: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi


func _capsule(r: float, h: float, pos: Vector3, m: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _flat(tex: String, size: float, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	mi.material_override = _mat(tex, Color.WHITE, 0.0, true)
	mi.position = pos
	mi.rotation_degrees = Vector3(-90, rng.randf_range(0, 360), 0)
	parent.add_child(mi)
	return mi


func _pickable(id: String, pos: Vector3, size: Vector3, parent: Node3D = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta("id", id)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	(parent if parent else self).add_child(body)
	return body


func _pan(pos: Vector3, size: Vector2, steel: Material, parent: Node3D = null) -> void:
	var y := COUNTER_Y
	_box(Vector3(size.x, 0.01, size.y), Vector3(pos.x, y + 0.005, pos.z), steel, parent)
	_box(Vector3(size.x, PAN_DEPTH, 0.01), Vector3(pos.x, y + PAN_DEPTH / 2, pos.z - size.y / 2), steel, parent)
	_box(Vector3(size.x, PAN_DEPTH, 0.01), Vector3(pos.x, y + PAN_DEPTH / 2, pos.z + size.y / 2), steel, parent)
	_box(Vector3(0.01, PAN_DEPTH, size.y), Vector3(pos.x - size.x / 2, y + PAN_DEPTH / 2, pos.z), steel, parent)
	_box(Vector3(0.01, PAN_DEPTH, size.y), Vector3(pos.x + size.x / 2, y + PAN_DEPTH / 2, pos.z), steel, parent)


func _fill(pos: Vector3, size: Vector2, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x - 0.02, 1.0, size.y - 0.02)
	mi.mesh = bm
	mi.material_override = m
	mi.position = Vector3(pos.x, COUNTER_Y, pos.z)
	(parent if parent else self).add_child(mi)
	return mi


func _station(key: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	stations[key] = n
	return n


func _set_collisions(n: Node, on: bool) -> void:
	if n is CollisionObject3D:
		(n as CollisionObject3D).collision_layer = 1 if on else 0
	for c in n.get_children():
		_set_collisions(c, on)


# küçük nesne modelleri (ilkel şekillerden)
func _plate(parent: Node3D, pos: Vector3) -> void:
	var white := _plain(Color(0.96, 0.96, 0.94), 0.25)
	_cyl(0.16, 0.12, 0.018, pos + Vector3(0, 0.009, 0), white, parent, 40)
	_cyl(0.162, 0.162, 0.004, pos + Vector3(0, 0.012, 0), _plain(Color(0.2, 0.35, 0.7), 0.3), parent, 40)


func _bottle(parent: Node3D, pos: Vector3, col: Color, shaker: bool) -> void:
	if shaker:
		_cyl(0.026, 0.028, 0.08, pos + Vector3(0, 0.04, 0), _plain(col, 0.5), parent, 16)
		_cyl(0.027, 0.027, 0.025, pos + Vector3(0, 0.092, 0), _mat("steel", Color(1.1, 1.1, 1.1), 0.0, false, "", 0.25), parent, 16)
	else:
		_cyl(0.034, 0.036, 0.15, pos + Vector3(0, 0.075, 0), _plain(col, 0.35), parent, 16)
		_cyl(0.034, 0.034, 0.02, pos + Vector3(0, 0.16, 0), _plain(Color(0.95, 0.95, 0.95), 0.4), parent, 16)
		_cyl(0.004, 0.014, 0.045, pos + Vector3(0, 0.19, 0), _plain(Color(0.95, 0.95, 0.95), 0.4), parent, 12)


func _cup(parent: Node3D, pos: Vector3, kind: String) -> void:
	if kind == "ayran":
		_cyl(0.036, 0.03, 0.09, pos + Vector3(0, 0.045, 0), _plain(Color(0.97, 0.97, 0.97), 0.4), parent, 16)
		_cyl(0.037, 0.037, 0.02, pos + Vector3(0, 0.07, 0), _plain(Color(0.15, 0.4, 0.85), 0.4), parent, 16)
		_cyl(0.037, 0.037, 0.006, pos + Vector3(0, 0.093, 0), _plain(Color(0.85, 0.88, 0.9), 0.3), parent, 16)
	else:
		_cyl(0.03, 0.03, 0.11, pos + Vector3(0, 0.055, 0), _plain(Color(0.8, 0.05, 0.05), 0.3), parent, 16)
		_cyl(0.027, 0.03, 0.01, pos + Vector3(0, 0.115, 0), _mat("steel", Color(1.1, 1.1, 1.1), 0.0, false, "", 0.2), parent, 16)
		_cyl(0.031, 0.031, 0.015, pos + Vector3(0, 0.04, 0), _plain(Color(0.95, 0.95, 0.95), 0.3), parent, 16)


func _fries_cone(parent: Node3D, pos: Vector3) -> void:
	_cyl(0.05, 0.03, 0.09, pos + Vector3(0, 0.045, 0), _plain(Color(0.85, 0.12, 0.1), 0.6), parent, 16)
	var fm := _plain(Color(0.98, 0.78, 0.32), 0.6)
	for k in 9:
		var st := _box(Vector3(0.012, 0.08, 0.012), pos + Vector3(rng.randf_range(-0.025, 0.025), 0.1, rng.randf_range(-0.02, 0.02)), fm, parent)
		st.rotation_degrees = Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12))


# ================= Ses ve buhar =================

func _sfx(name: String) -> void:
	if not sfx.has(name):
		return
	var p: AudioStreamPlayer = sfx[name]
	p.pitch_scale = rng.randf_range(0.93, 1.07)
	p.play()


func _build_audio() -> void:
	for n in ["kes", "dogra", "kasa", "zil", "yanlis", "birak"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://ses/%s.wav" % n)
		p.volume_db = -4.0
		add_child(p)
		sfx[n] = p
	var sz := AudioStreamPlayer3D.new()
	var st0: AudioStreamWAV = load("res://ses/cizirti.wav")
	var st := st0.duplicate() as AudioStreamWAV
	st.loop_mode = AudioStreamWAV.LOOP_FORWARD
	st.loop_begin = 0
	st.loop_end = int(st.get_length() * st.mix_rate)
	sz.stream = st
	sz.volume_db = -14.0
	sz.unit_size = 3.0
	sz.position = Vector3(P_DONER.x, COUNTER_Y + 0.6, P_DONER.z)
	add_child(sz)
	sizzle = sz
	sz.play()
	music = AudioStreamPlayer.new()
	var ms0: AudioStreamWAV = load("res://ses/muzik.wav")
	var ms := ms0.duplicate() as AudioStreamWAV
	ms.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ms.loop_begin = 0
	ms.loop_end = int(ms.get_length() * ms.mix_rate)
	music.stream = ms
	music.volume_db = -13.0
	add_child(music)
	music.play()


func _build_steam() -> void:
	var ps := CPUParticles3D.new()
	ps.amount = 18
	ps.lifetime = 2.6
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ps.emission_box_extents = Vector3(0.22, 0.4, 0.22)
	ps.direction = Vector3(0, 1, 0)
	ps.spread = 15.0
	ps.gravity = Vector3(0, 0.12, 0)
	ps.initial_velocity_min = 0.08
	ps.initial_velocity_max = 0.18
	ps.scale_amount_min = 0.6
	ps.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.4))
	curve.add_point(Vector2(1, 1.6))
	ps.scale_amount_curve = curve
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	grad.add_point(0.25, Color(1, 1, 1, 0.22))
	ps.color_ramp = grad
	var q := QuadMesh.new()
	q.size = Vector2(0.25, 0.25)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 1))
	g2.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g2
	m.albedo_texture = gt
	q.material = m
	ps.mesh = q
	ps.position = Vector3(P_DONER.x, COUNTER_Y + 0.7, P_DONER.z)
	add_child(ps)


# ================= Sahne =================

func _build_spit(kind: String, steel: Material, parent: Node3D) -> void:
	var p: Vector3 = SPIT_POS[kind]
	_box(Vector3(0.56, 1.4, 0.06), Vector3(p.x, COUNTER_Y + 0.8, p.z + 0.3), steel, parent)
	var heat := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(0.44, 1.15)
	heat.mesh = hq
	var hm := _glow(Color(1, 0.35, 0.05), 2.5)
	glow_mats.append(hm)
	heat.material_override = hm
	heat.position = Vector3(p.x, COUNTER_Y + 0.82, p.z + 0.265)
	heat.rotation_degrees = Vector3(0, 180, 0)
	parent.add_child(heat)
	var glow := OmniLight3D.new()
	glow.position = Vector3(p.x, COUNTER_Y + 0.8, p.z + 0.1)
	glow.light_color = Color(1, 0.5, 0.2)
	glow.light_energy = 1.2
	glow.omni_range = 1.0
	lights.append(glow)
	parent.add_child(glow)
	_cyl(0.02, 0.02, 1.75, Vector3(p.x, COUNTER_Y + 0.87, p.z), steel, parent)
	_cyl(0.3, 0.3, 0.03, Vector3(p.x, COUNTER_Y + 0.015, p.z), steel, parent, 40)
	_cyl(0.12, 0.12, 0.015, Vector3(p.x, COUNTER_Y + 1.25, p.z), steel, parent)
	var d := _model("doner")
	d.scale = Vector3.ONE * DONER_S
	d.position = Vector3(p.x, COUNTER_Y + 0.56 * DONER_S + 0.04, p.z)
	parent.add_child(d)
	var m := _first_material(d)
	m.albedo_color = MEAT_TINT[kind]
	spits[kind] = {"node": d, "mat": m}
	_pickable("spit_" + kind, d.position, Vector3(0.52, 1.1, 0.5), parent)
	# et küveti
	var tp: Vector3 = MEAT_TRAY[kind]
	_pan(tp, MEAT_PAN, steel, parent)
	meat_fills[kind] = _fill(tp, MEAT_PAN, _mat("meat_pile", MEAT_TINT[kind], 4.0, false, "", 0.6), parent)
	_pickable("meat_" + kind, Vector3(tp.x, COUNTER_Y + 0.06, tp.z), Vector3(MEAT_PAN.x, 0.16, MEAT_PAN.y), parent)


func _fit_camera() -> void:
	# dar ekranlarda (tablet) yanlar kesilmesin: yatay görüş en az 2:1 ekrandaki kadar olsun
	var sz := get_viewport().get_visible_rect().size
	var aspect := sz.x / maxf(1.0, sz.y)
	var v := tan(deg_to_rad(31.0))
	if aspect < 1.9:
		v = v * 1.9 / maxf(aspect, 0.5)
	cam.fov = rad_to_deg(2.0 * atan(v))


func _build_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 0.96, 0.9)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env_node.environment = env
	add_child(env_node)
	env_ref = env

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 25, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 25.0
	add_child(sun)
	sun_light = sun

	cam = Camera3D.new()
	cam.fov = 66
	add_child(cam)
	cam.position = Vector3(0.0, 2.8, -0.5)
	cam.look_at(Vector3(0.0, 1.0, 1.3))
	get_viewport().size_changed.connect(_fit_camera)
	_fit_camera()

	wall_mat = _ph("wall_tiles", Color(1.08, 1.08, 1.1), 0.7, 0.4).duplicate()
	var plaster := _ph("marble", Color(1.0, 0.98, 0.95), 0.5)
	_box(Vector3(10, 0.1, 12), Vector3(0, -0.05, 3), _ph("floor", Color.WHITE, 0.6, 0.5))
	_box(Vector3(0.2, 3.6, 12), Vector3(-4, 1.8, 3), wall_mat)
	_box(Vector3(0.2, 3.6, 12), Vector3(4, 1.8, 3), wall_mat)
	_box(Vector3(5.5, 0.9, 0.2), Vector3(-1.25, 0.45, 8.5), wall_mat)
	_box(Vector3(5.5, 1.0, 0.2), Vector3(-1.25, 3.1, 8.5), wall_mat)
	var frame := _plain(Color(0.18, 0.18, 0.2), 0.4)
	for fx in [-3.96, -2.1, -0.3, 1.46]:
		_box(Vector3(0.08, 1.7, 0.24), Vector3(fx, 1.75, 8.5), frame)
	_box(Vector3(5.5, 0.06, 0.26), Vector3(-1.25, 0.92, 8.5), frame)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.88, 1.0, 0.12)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.3
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gq := MeshInstance3D.new()
	var gqm := QuadMesh.new()
	gqm.size = Vector2(5.4, 1.7)
	gq.mesh = gqm
	gq.material_override = glass
	gq.position = Vector3(-1.25, 1.75, 8.5)
	add_child(gq)
	_box(Vector3(1.2, 3.6, 0.2), Vector3(3.4, 1.8, 8.5), wall_mat)
	_box(Vector3(1.6, 1.1, 0.2), Vector3(2.0, 3.05, 8.5), wall_mat)
	_box(Vector3(10, 3.6, 0.2), Vector3(0, 1.8, -2.2), wall_mat)
	_box(Vector3(10, 0.1, 12), Vector3(0, 3.6, 3), plaster)

	var sign_node := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 0.75)
	sign_node.mesh = q
	sign_node.material_override = _mat("sign")
	sign_node.position = Vector3(-1.0, 2.95, 8.38)
	sign_node.rotation_degrees = Vector3(0, 180, 0)
	add_child(sign_node)
	var menu := MeshInstance3D.new()
	var mq := QuadMesh.new()
	mq.size = Vector2(1.6, 1.0)
	menu.mesh = mq
	menu.material_override = _mat("menu")
	menu.position = Vector3(-3.88, 1.9, 5.0)
	menu.rotation_degrees = Vector3(0, 90, 0)
	add_child(menu)

	for x in [-1.3, 0.3, 1.6]:
		_cyl(0.06, 0.22, 0.18, Vector3(x, 3.1, 0.8), _plain(Color(0.15, 0.15, 0.15), 0.4))
		_sphere(0.06, Vector3(x, 3.0, 0.8), _glow(Color(1, 0.85, 0.6), 3.0))
		_cyl(0.005, 0.005, 0.5, Vector3(x, 3.35, 0.8), _plain(Color(0.1, 0.1, 0.1)))
		var lamp := OmniLight3D.new()
		lights.append(lamp)
		lamp.position = Vector3(x, 2.9, 0.8)
		lamp.light_color = Color(1, 0.86, 0.65)
		lamp.light_energy = 0.9
		lamp.omni_range = 3.2
		add_child(lamp)

	var wood := _ph("wood", Color.WHITE, 1.2, 0.6)
	var steel := _mat("steel", Color.WHITE, 2.0, false, "", 0.35)
	steel.metallic = 0.6
	for x in [-2.6, 2.8]:
		_cyl(0.5, 0.5, 0.05, Vector3(x, 0.75, 5.0), wood, null, 32)
		_cyl(0.04, 0.04, 0.75, Vector3(x, 0.37, 5.0), steel)
		_cyl(0.25, 0.25, 0.02, Vector3(x, 0.01, 5.0), steel)

	_box(Vector3(4.4, 1.0, 0.95), Vector3(0, 0.5, 0.7), _ph("counter_tiles", Color(1.0, 0.35, 0.3), 1.2, 0.5))
	counter_top = _box(Vector3(4.5, 0.06, 1.05), Vector3(0, COUNTER_Y - 0.03, 0.7), steel)

	# döner ocakları
	_box(Vector3(0.1, 1.6, 1.0), Vector3(-2.2, COUNTER_Y + 0.8, 0.75), steel)
	_build_spit("tavuk", steel, self)
	_build_spit("et", steel, _station("et_doner"))

	var blade := _mat("steel", Color(1.1, 1.1, 1.15), 0.0, false, "", 0.2)
	blade.metallic = 0.9
	knife = Node3D.new()
	_box(Vector3(0.42, 0.06, 0.004), Vector3(0.06, 0, 0), blade, knife)
	_box(Vector3(0.14, 0.035, 0.03), Vector3(-0.21, 0, 0), _plain(Color(0.12, 0.08, 0.05), 0.5), knife)
	knife.visible = false
	add_child(knife)

	# iskender tabakları
	var isk := _station("iskender")
	for i in 4:
		_plate(isk, P_PLATES + Vector3(0, COUNTER_Y + i * 0.02, 0))
	_pickable("tabak", Vector3(P_PLATES.x, COUNTER_Y + 0.05, P_PLATES.z), Vector3(0.32, 0.14, 0.32), isk)

	for i in 8:
		var lvs := _model("lavas")
		lvs.position = Vector3(P_LAVAS.x, COUNTER_Y + 0.006 + i * 0.008, P_LAVAS.z)
		lvs.rotation.y = rng.randf_range(0, TAU)
		lvs.scale = Vector3(0.88, 1, 0.88)
		add_child(lvs)
	_pickable("lavas", Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z), Vector3(0.3, 0.16, 0.3))
	for i in 4:
		var br := _model("ekmek_tam")
		br.position = Vector3(P_EKMEK.x, COUNTER_Y + 0.015 + (i / 2) * 0.07, P_EKMEK.z - 0.055 + (i % 2) * 0.11)
		br.rotation.y = rng.randf_range(-0.12, 0.12)
		add_child(br)
	_pickable("ekmek", Vector3(P_EKMEK.x, COUNTER_Y + 0.07, P_EKMEK.z), Vector3(0.34, 0.2, 0.3))

	for t in TOPS:
		var p: Vector3 = P_TRAY[t]
		_pan(p, TOP_PAN, steel)
		top_fill[t] = _fill(p, TOP_PAN, _mat(PILE_TEX[t], Color.WHITE, 4.0, false, "", 0.6))
		_pickable(t, Vector3(p.x, COUNTER_Y + 0.06, p.z), Vector3(TOP_PAN.x, 0.16, TOP_PAN.y))

	_box(Vector3(0.6, 0.035, 0.38), Vector3(P_BOARD.x, COUNTER_Y + 0.018, P_BOARD.z), wood)
	board_items = Node3D.new()
	board_items.position = Vector3(P_BOARD.x, COUNTER_Y + 0.036, P_BOARD.z)
	add_child(board_items)
	_pickable("board", Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z), Vector3(0.62, 0.16, 0.4))

	# fritöz ve patates küveti
	var fr := _station("patates")
	_box(Vector3(0.28, 0.16, 0.24), Vector3(P_FRYER.x, COUNTER_Y + 0.08, P_FRYER.z), steel, fr)
	oil_mat = _glow(Color(0.85, 0.55, 0.1), 0.4)
	oil_mat.roughness = 0.1
	_box(Vector3(0.24, 0.005, 0.2), Vector3(P_FRYER.x, COUNTER_Y + 0.162, P_FRYER.z), oil_mat, fr)
	basket = Node3D.new()
	basket.position = Vector3(P_FRYER.x, COUNTER_Y + 0.21, P_FRYER.z)
	fr.add_child(basket)
	var wire := _plain(Color(0.75, 0.75, 0.72), 0.3)
	_box(Vector3(0.2, 0.06, 0.16), Vector3(0, 0, 0), _mat("steel", Color(0.9, 0.9, 0.9), 6.0, false, "", 0.3), basket)
	_box(Vector3(0.02, 0.02, 0.18), Vector3(0, 0.03, -0.16), wire, basket)
	_box(Vector3(0.03, 0.03, 0.08), Vector3(0, 0.03, -0.27), _plain(Color(0.1, 0.1, 0.1)), basket)
	_pickable("fritoz", Vector3(P_FRYER.x, COUNTER_Y + 0.12, P_FRYER.z), Vector3(0.3, 0.26, 0.28), fr)
	_pan(P_FRIES, Vector2(0.2, 0.2), steel, fr)
	fries_fill = _fill(P_FRIES, Vector2(0.2, 0.2), _plain(Color(0.98, 0.78, 0.32), 0.6), fr)
	_pickable("patates_al", Vector3(P_FRIES.x, COUNTER_Y + 0.06, P_FRIES.z), Vector3(0.2, 0.16, 0.2), fr)

	# kesme tahtası ve sebzeler
	_box(Vector3(0.58, 0.035, 0.32), Vector3(P_CUT.x, COUNTER_Y + 0.018, P_CUT.z), wood)
	for t in TOPS:
		var p: Vector3 = P_VEG[t]
		var r := 0.065 if t != "marul" else 0.08
		var veg := _sphere(r, Vector3(p.x, COUNTER_Y + 0.035 + r * 0.85, p.z), _mat(SKIN_TEX[t], Color.WHITE, 0.0, false, "", 0.4))
		veg.scale = Vector3(1, 0.85, 1)
		if t == "domates":
			_cyl(0.005, 0.005, 0.03, veg.position + Vector3(0, r * 0.85, 0), _plain(Color(0.2, 0.45, 0.15)))
		_pickable("veg_" + t, veg.position, Vector3(0.16, 0.18, 0.24))
	chop_knife = Node3D.new()
	_box(Vector3(0.03, 0.035, 0.12), Vector3(0, 0, -0.13), _plain(Color(0.12, 0.08, 0.05)), chop_knife)
	_box(Vector3(0.004, 0.07, 0.2), Vector3(0, -0.01, 0.05), blade, chop_knife)
	chop_knife.visible = false
	add_child(chop_knife)

	# soslar ve baharatlar
	for e in EXTRAS:
		var info: Dictionary = EXTRAS[e]
		var key: String = info["acan"]
		var st: Node3D = stations[key] if stations.has(key) else _station(key)
		var bp := Vector3(float(info["x"]), COUNTER_Y, EXTRA_Z)
		_bottle(st, bp, info["renk"], info["tip"] == "baharat")
		_pickable(e, bp + Vector3(0, 0.1, 0), Vector3(0.1, 0.22, 0.12), st)

	# içecek kasası
	var crate_m := _plain(Color(0.15, 0.4, 0.75), 0.6)
	var ay := _station("ayran")
	var ko := _station("kola")
	_box(Vector3(0.28, 0.03, 0.24), Vector3(P_DRINKS.x, COUNTER_Y + 0.015, P_DRINKS.z), crate_m)
	for i in 4:
		_cup(ay, Vector3(P_AYRAN.x - 0.035 + (i % 2) * 0.07, COUNTER_Y + 0.03, P_DRINKS.z - 0.05 + (i / 2) * 0.1), "ayran")
		_cup(ko, Vector3(P_KOLA.x - 0.03 + (i % 2) * 0.065, COUNTER_Y + 0.03, P_DRINKS.z - 0.05 + (i / 2) * 0.1), "kola")
	_pickable("ayran", Vector3(P_AYRAN.x, COUNTER_Y + 0.08, P_DRINKS.z), Vector3(0.14, 0.16, 0.24), ay)
	_pickable("kola", Vector3(P_KOLA.x, COUNTER_Y + 0.08, P_DRINKS.z), Vector3(0.14, 0.16, 0.24), ko)

	# otomatik doğrayıcı
	var ch := _station("dograyici")
	_box(Vector3(0.22, 0.12, 0.14), P_CHOPPER + Vector3(0, COUNTER_Y + 0.06, 0), _plain(Color(0.85, 0.2, 0.15), 0.4), ch)
	_cyl(0.04, 0.05, 0.05, P_CHOPPER + Vector3(0.05, COUNTER_Y + 0.145, 0), steel, ch)
	chopper_light = _glow(Color(0.2, 1, 0.3), 2.0)
	_sphere(0.015, P_CHOPPER + Vector3(-0.07, COUNTER_Y + 0.08, -0.071), chopper_light, ch)

	var bin_m := _mat("steel", Color(0.45, 0.55, 0.5), 2.0, false, "", 0.5)
	_cyl(0.15, 0.12, 0.34, Vector3(P_TRASH.x, COUNTER_Y + 0.17, P_TRASH.z), bin_m, null, 32)
	_cyl(0.155, 0.155, 0.02, Vector3(P_TRASH.x, COUNTER_Y + 0.34, P_TRASH.z), _plain(Color(0.1, 0.1, 0.1)), null, 32)
	_pickable("trash", Vector3(P_TRASH.x, COUNTER_Y + 0.2, P_TRASH.z), Vector3(0.3, 0.45, 0.3))

	_build_decor(wood, steel)
	_build_street()


func _build_street() -> void:
	var walk := _ph("counter_tiles", Color(0.72, 0.72, 0.74), 0.8, 0.7)
	_box(Vector3(44, 0.12, 3.0), Vector3(0, -0.06, 10.1), walk)
	_box(Vector3(44, 0.02, 7.0), Vector3(0, -0.1, 15.1), _mat("asfalt", Color.WHITE, 0.25, false, "", 0.9))
	var stripe := _plain(Color(0.95, 0.95, 0.9), 0.6)
	for x in range(-21, 22, 3):
		_box(Vector3(1.5, 0.01, 0.12), Vector3(x, -0.085, 15.1), stripe)
	_box(Vector3(44, 0.12, 3.0), Vector3(0, -0.06, 20.1), walk)
	# karşı binalar
	var bx := -22.0
	while bx < 22.0:
		var w := rng.randf_range(4.0, 6.5)
		var h := rng.randf_range(7.0, 13.0)
		var v := rng.randi_range(0, 2)
		var m := StandardMaterial3D.new()
		m.albedo_texture = _tex("res://tex/bina%d.png" % v)
		m.uv1_scale = Vector3(w / 6.0, h / 12.0, 1)
		m.emission_enabled = true
		m.emission_texture = _tex("res://tex/bina%d_isik.png" % v)
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = 0.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		night_mats.append(m)
		var f := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(w, h)
		f.mesh = fq
		f.material_override = m
		f.position = Vector3(bx + w / 2.0, h / 2.0, 21.6)
		f.rotation_degrees = Vector3(0, 180, 0)
		add_child(f)
		_box(Vector3(w - 0.02, 0.4, 0.5), Vector3(bx + w / 2.0, h + 0.2, 21.8), _plain(Color(0.35, 0.3, 0.28), 0.8))
		bx += w + rng.randf_range(0.0, 0.4)
	# sokak lambaları ve ağaçlar
	var pole := _plain(Color(0.15, 0.17, 0.2), 0.5)
	for lx in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		_cyl(0.06, 0.08, 4.2, Vector3(lx, 2.1, 11.3), pole)
		_box(Vector3(0.08, 0.08, 0.9), Vector3(lx, 4.15, 11.7), pole)
		var bm := _glow(Color(1, 0.85, 0.55), 0.0)
		night_mats.append(bm)
		_sphere(0.14, Vector3(lx, 4.0, 12.1), bm)
		var sl := OmniLight3D.new()
		sl.position = Vector3(lx, 3.8, 12.0)
		sl.light_color = Color(1, 0.8, 0.5)
		sl.light_energy = 0.0
		sl.omni_range = 7.0
		add_child(sl)
		street_lights.append(sl)
	var trunk := _plain(Color(0.4, 0.27, 0.16), 0.9)
	for tx in [-10.5, -3.5, 3.5, 10.5]:
		_cyl(0.1, 0.14, 2.0, Vector3(tx, 1.0, 11.2), trunk)
		for k in 5:
			_sphere(rng.randf_range(0.6, 0.85), Vector3(tx + rng.randf_range(-0.4, 0.4), 2.4 + rng.randf_range(0, 0.7), 11.2 + rng.randf_range(-0.3, 0.3)),
				_plain(Color.from_hsv(rng.randf_range(0.25, 0.33), 0.6, rng.randf_range(0.3, 0.5)), 0.9))
	# yoldan geçenler ve arabalar
	for i in 3:
		var model := _char_model(CHARS[rng.randi_range(0, CHARS.size() - 1)])
		if model == null:
			continue
		var n := Node3D.new()
		n.add_child(model)
		add_child(n)
		var dir := 1.0 if i % 2 == 0 else -1.0
		n.position = Vector3(rng.randf_range(-15, 15), 0, 9.4 + i * 0.6)
		n.rotation.y = PI / 2 * dir
		var ap := _find_anim(model)
		if ap and ap.has_animation("walk"):
			ap.play("walk")
		passers.append({"node": n, "dir": dir, "speed": rng.randf_range(1.0, 1.5)})
	for i in 3:
		var car := _make_car(Color.from_hsv(rng.randf(), 0.7, rng.randf_range(0.5, 0.9)))
		var lane := 1.0 if i % 2 == 0 else -1.0
		car.position = Vector3(rng.randf_range(-20, 20), -0.09, 13.6 if lane > 0 else 16.6)
		car.rotation.y = 0.0 if lane > 0 else PI
		add_child(car)
		cars.append({"node": car, "dir": lane, "speed": rng.randf_range(5.0, 8.0)})


func _make_car(col: Color) -> Node3D:
	var car := Node3D.new()
	var body := _plain(col, 0.3)
	_box(Vector3(2.0, 0.5, 0.95), Vector3(0, 0.5, 0), body, car)
	_box(Vector3(1.1, 0.42, 0.85), Vector3(-0.1, 0.95, 0), body, car)
	var win := _plain(Color(0.15, 0.2, 0.28), 0.1)
	_box(Vector3(1.12, 0.3, 0.87), Vector3(-0.1, 0.98, 0), win, car)
	var tire := _plain(Color(0.08, 0.08, 0.08), 0.9)
	for wx in [-0.65, 0.65]:
		for wz in [-0.45, 0.45]:
			var w := _cyl(0.2, 0.2, 0.14, Vector3(wx, 0.22, wz), tire, car, 16)
			w.rotation_degrees = Vector3(90, 0, 0)
	var lamp := _glow(Color(1, 0.95, 0.8), 1.5)
	for lz in [-0.3, 0.3]:
		_box(Vector3(0.04, 0.1, 0.18), Vector3(1.0, 0.55, lz), lamp, car)
	return car


func _update_street(delta: float) -> void:
	for p in passers:
		var n: Node3D = p["node"]
		n.position.x += float(p["dir"]) * float(p["speed"]) * delta
		if absf(n.position.x) > 18.0:
			n.position.x = -18.0 * float(p["dir"])
	for c in cars:
		var n2: Node3D = c["node"]
		n2.position.x += float(c["dir"]) * float(c["speed"]) * delta
		if absf(n2.position.x) > 24.0:
			n2.position.x = -24.0 * float(c["dir"])
			c["speed"] = rng.randf_range(5.0, 8.0)


func _apply_tod(h: float) -> void:
	tod = h
	var day_t := clampf((h - 8.0) / 12.0, 0.0, 1.0)
	var elev := sin(day_t * PI)
	sun_light.rotation_degrees = Vector3(-12.0 - 50.0 * elev, 25.0 + 60.0 * day_t, 0)
	var eve := clampf((h - 16.5) / 3.0, 0.0, 1.0)
	var night := clampf((h - 19.0) / 1.5, 0.0, 1.0)
	sun_light.light_color = Color(1, 1, 1).lerp(Color(1, 0.6, 0.35), eve)
	sun_light.light_energy = lerpf(0.9, 0.4, eve) * (1.0 - night * 0.85)
	env_ref.background_color = Color(0.55, 0.75, 0.95).lerp(Color(0.98, 0.62, 0.42), eve).lerp(Color(0.06, 0.08, 0.18), night)
	for l in street_lights:
		(l as OmniLight3D).light_energy = 2.0 * night
	for m in night_mats:
		(m as StandardMaterial3D).emission_energy_multiplier = 1.6 * night


func _clock() -> String:
	var mins := int(tod * 60.0)
	return "%02d:%02d" % [mins / 60, mins % 60]


func _confetti(world: Vector3) -> void:
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.amount = 40
	ps.lifetime = 1.6
	ps.explosiveness = 0.95
	ps.direction = Vector3(0, 1, 0)
	ps.spread = 50.0
	ps.initial_velocity_min = 2.0
	ps.initial_velocity_max = 3.5
	ps.gravity = Vector3(0, -5, 0)
	ps.angular_velocity_min = -300.0
	ps.angular_velocity_max = 300.0
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	ps.mesh = q
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.set_color(0, Color(1, 0.2, 0.3))
	g.set_color(1, Color(0.3, 0.6, 1))
	g.add_point(0.25, Color(1, 0.85, 0.1))
	g.add_point(0.5, Color(0.2, 0.85, 0.35))
	g.add_point(0.75, Color(1, 0.5, 0.1))
	ps.color_initial_ramp = g
	ps.position = world
	add_child(ps)
	ps.emitting = true
	get_tree().create_timer(2.0).timeout.connect(ps.queue_free)


func _drops(world: Vector3) -> void:
	var ps := CPUParticles3D.new()
	ps.one_shot = true
	ps.amount = 8
	ps.lifetime = 0.7
	ps.explosiveness = 0.9
	ps.direction = Vector3(0, 0.3, -1)
	ps.spread = 45.0
	ps.initial_velocity_min = 0.3
	ps.initial_velocity_max = 0.8
	ps.gravity = Vector3(0, -6, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.007
	sm.height = 0.014
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = _plain(Color(0.8, 0.5, 0.12), 0.1)
	ps.mesh = sm
	ps.position = world
	add_child(ps)
	ps.emitting = true
	get_tree().create_timer(1.0).timeout.connect(ps.queue_free)


func _coins(world: Vector3, amount: int) -> void:
	var from := cam.unproject_position(world)
	var n := clampi(amount / 25, 2, 8)
	for i in n:
		var coin := Panel.new()
		var st := _flat_style(Color(1, 0.8, 0.15), 14)
		st.border_color = Color(0.75, 0.5, 0.05)
		st.set_border_width_all(3)
		coin.add_theme_stylebox_override("panel", st)
		coin.size = Vector2(28, 28)
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_root.add_child(coin)
		coin.position = from + Vector2(rng.randf_range(-30, 30), rng.randf_range(-20, 20))
		var tw := create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(coin, "position", Vector2(300, 34), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(coin.queue_free)


func _build_decor(wood: Material, steel: Material) -> void:
	var bitki := Node3D.new()
	add_child(bitki)
	var pot := _plain(Color(0.72, 0.35, 0.2), 0.8)
	for p in [Vector3(-3.55, 0, 8.0), Vector3(3.55, 0, 2.4), Vector3(-3.55, 0, 2.4)]:
		_cyl(0.22, 0.16, 0.4, p + Vector3(0, 0.2, 0), pot, bitki)
		for k in 7:
			var leaf := _sphere(rng.randf_range(0.13, 0.2), p + Vector3(rng.randf_range(-0.15, 0.15), 0.5 + rng.randf_range(0, 0.45), rng.randf_range(-0.15, 0.15)),
				_plain(Color.from_hsv(rng.randf_range(0.27, 0.35), 0.65, rng.randf_range(0.35, 0.6)), 0.8), bitki)
			leaf.scale = Vector3(1, 1.3, 1)
	decor["bitki"] = bitki
	var neon := Node3D.new()
	add_child(neon)
	var pink := _glow(Color(1, 0.2, 0.6), 4.0)
	var cyan := _glow(Color(0.2, 0.9, 1.0), 4.0)
	_box(Vector3(3.1, 0.04, 0.04), Vector3(-1.0, 3.35, 8.36), pink, neon)
	_box(Vector3(3.1, 0.04, 0.04), Vector3(-1.0, 2.55, 8.36), pink, neon)
	_box(Vector3(0.04, 0.84, 0.04), Vector3(0.55, 2.95, 8.36), cyan, neon)
	_box(Vector3(0.04, 0.84, 0.04), Vector3(-2.55, 2.95, 8.36), cyan, neon)
	var nl := OmniLight3D.new()
	nl.position = Vector3(-1.0, 2.95, 7.9)
	nl.light_color = Color(1, 0.4, 0.75)
	nl.light_energy = 1.5
	nl.omni_range = 3.0
	neon.add_child(nl)
	decor["tabela"] = neon
	var masa := Node3D.new()
	add_child(masa)
	var seat := _plain(Color(0.8, 0.15, 0.12), 0.5)
	for c in [Vector3(-2.4, 0, 3.2), Vector3(-0.6, 0, 6.6)]:
		_box(Vector3(1.0, 0.05, 0.7), c + Vector3(0, 0.75, 0), wood, masa)
		for sx in [-0.42, 0.42]:
			for sz in [-0.28, 0.28]:
				_cyl(0.025, 0.025, 0.75, c + Vector3(sx, 0.37, sz), steel, masa)
		for sz2 in [-0.6, 0.6]:
			for sx2 in [-0.25, 0.25]:
				var cp: Vector3 = c + Vector3(sx2, 0, sz2)
				_box(Vector3(0.36, 0.05, 0.36), cp + Vector3(0, 0.45, 0), seat, masa)
				_box(Vector3(0.36, 0.4, 0.04), cp + Vector3(0, 0.67, 0.18 * signf(sz2)), seat, masa)
				for lx in [-0.15, 0.15]:
					for lz in [-0.15, 0.15]:
						_cyl(0.015, 0.015, 0.45, cp + Vector3(lx, 0.22, lz), steel, masa)
	decor["masa"] = masa


func _apply_unlocks() -> void:
	for k in decor:
		(decor[k] as Node3D).visible = has(k)
	wall_mat.albedo_color = Color(1.25, 1.05, 0.85) if has("boya") else Color(1.08, 1.08, 1.1)
	if has("altin_tezgah"):
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(1.0, 0.78, 0.32)
		gold.metallic = 1.0
		gold.roughness = 0.25
		counter_top.material_override = gold
	for k in stations:
		var on := has(k)
		(stations[k] as Node3D).visible = on
		_set_collisions(stations[k], on)


# ================= Görsel yenileme =================

func _meat_piece(parent: Node3D, pos: Vector3, kind: String = "tavuk") -> Node3D:
	var p := _model("kiyma%d" % rng.randi_range(0, 2))
	p.position = pos
	p.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3))
	if kind == "et":
		for mi in _meshes(p):
			var m := mi.mesh.surface_get_material(0)
			if m is StandardMaterial3D:
				var dm: StandardMaterial3D = (m as StandardMaterial3D).duplicate()
				dm.albedo_color = MEAT_TINT["et"]
				mi.set_surface_override_material(0, dm)
	parent.add_child(p)
	return p


func _set_fill(fill: MeshInstance3D, level: float) -> void:
	if level <= 0.0:
		fill.visible = false
		return
	fill.visible = true
	var h := 0.006 + (PAN_DEPTH - 0.012) * minf(level, 1.0)
	fill.scale = Vector3(1, h, 1)
	fill.position.y = COUNTER_Y + 0.01 + h / 2.0


func _refresh_meat_tray() -> void:
	for m in MEATS:
		_set_fill(meat_fills[m], float(meat_counts[m]) / meat_cap())


func _refresh_top_tray(t: String) -> void:
	_set_fill(top_fill[t], float(top_counts[t]) / top_cap())


func _refresh_fries() -> void:
	_set_fill(fries_fill, float(fries) / FRY_CAP)


func _rebuild_board() -> void:
	for c in board_items.get_children():
		c.queue_free()
	if plate_base == "":
		return
	var filled := plate_mtype != "" or not plate_tops.is_empty() or not plate_extras.is_empty()
	var ft := _plate_tex()
	match plate_base:
		"Dürüm":
			if plate_wrapped:
				var d := _model("durum")
				_replace_material(d, "dolgu", 1, _fill_mat(ft))
				d.position = Vector3(0, 0.04, 0)
				d.rotation.y = 0.15
				board_items.add_child(d)
				return
			var lvs := _model("lavas")
			lvs.position = Vector3(0, 0.006, 0)
			board_items.add_child(lvs)
			if filled:
				_fill_quad(Vector2(0.28, 0.14), ft, Vector3(0, 0.016, 0), board_items)
		"Ekmek":
			var alt := _model("ekmek_alt")
			alt.position = Vector3(0, 0.015, 0.06)
			board_items.add_child(alt)
			var ust := _model("ekmek_ust")
			ust.rotation_degrees = Vector3(180, 0, 0)
			ust.position = Vector3(0, 0.073, -0.08)
			board_items.add_child(ust)
			if filled:
				_fill_quad(Vector2(0.23, 0.1), ft, Vector3(0, 0.044, 0.06), board_items)
		"İskender":
			_plate(board_items, Vector3.ZERO)
			if filled:
				_fill_quad(Vector2(0.25, 0.17), ft, Vector3(0, 0.026, 0), board_items)


func _make_sandwich(parent: Node3D) -> void:
	var ft := _plate_tex()
	match plate_base:
		"Dürüm":
			var d := _model("durum")
			_replace_material(d, "dolgu", 1, _fill_mat(ft))
			parent.add_child(d)
		"Ekmek":
			var alt := _model("ekmek_alt")
			var ust := _model("ekmek_ust")
			ust.position.y = 0.014
			parent.add_child(alt)
			parent.add_child(ust)
			_fill_quad(Vector2(0.25, 0.13), ft, Vector3(0, 0.03, 0), parent)
			var top_q := _fill_quad(Vector2(0.25, 0.125), ft, Vector3(0, 0.035, 0), parent)
			top_q.rotation_degrees = Vector3(-90, 180, 0)
		_:
			_plate(parent, Vector3.ZERO)
			_fill_quad(Vector2(0.25, 0.17), ft, Vector3(0, 0.026, 0), parent)


func _make_held(kind: String) -> Node3D:
	var n := Node3D.new()
	if kind.begins_with("meat_"):
		var mt := kind.substr(5)
		for k in 6:
			_meat_piece(n, Vector3(rng.randf_range(-0.04, 0.04), k * 0.008, rng.randf_range(-0.03, 0.03)), mt)
	elif EXTRAS.has(kind):
		var info: Dictionary = EXTRAS[kind]
		_bottle(n, Vector3.ZERO, info["renk"], info["tip"] == "baharat")
	elif DRINKS.has(kind):
		_cup(n, Vector3.ZERO, kind)
	else:
		match kind:
			"lavas":
				var lvs := _model("lavas")
				lvs.scale = Vector3(0.88, 1, 0.88)
				n.add_child(lvs)
			"ekmek":
				n.add_child(_model("ekmek_tam"))
			"tabak":
				_plate(n, Vector3.ZERO)
			"board":
				_make_sandwich(n)
			"patates":
				_fries_cone(n, Vector3.ZERO)
			_:
				for k in 4:
					_flat(TOP_TEX[kind], 0.08, Vector3(rng.randf_range(-0.03, 0.03), k * 0.004, rng.randf_range(-0.03, 0.03)), n)
	add_child(n)
	return n


# ================= Arayüz =================

func _label(size: int, dark: bool = false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	if dark:
		l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.06))
	else:
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color(0.3, 0.05, 0.03))
		l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _flat_style(c: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _button(text: String, size: int, col: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _flat_style(col, 16))
	b.add_theme_stylebox_override("hover", _flat_style(col.lightened(0.1), 16))
	b.add_theme_stylebox_override("pressed", _flat_style(col.darkened(0.15), 16))
	b.add_theme_stylebox_override("disabled", _flat_style(Color(0.6, 0.6, 0.6), 16))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.9, 0.9, 0.9))
	b.pressed.connect(cb)
	return b


func _star_row(n: int, size: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(size * 0.2))
	for i in 3:
		var c := Control.new()
		c.custom_minimum_size = Vector2(size, size)
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 10:
			var r := size * (0.5 if k % 2 == 0 else 0.22)
			var a := -PI / 2 + k * PI / 5
			pts.append(Vector2(size / 2, size / 2) + Vector2(cos(a), sin(a)) * r)
		poly.polygon = pts
		poly.color = Color(1, 0.78, 0.1) if i < n else Color(0.75, 0.75, 0.75)
		c.add_child(poly)
		row.add_child(c)
	return row


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	ui_root = root

	var top := VBoxContainer.new()
	top.position = Vector2(24, 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	lbl_top = _label(38)
	lbl_msg = _label(28)
	top.add_child(lbl_top)
	top.add_child(lbl_msg)

	prep_box = HBoxContainer.new()
	prep_box.anchor_left = 1.0
	prep_box.anchor_right = 1.0
	prep_box.anchor_top = 1.0
	prep_box.anchor_bottom = 1.0
	prep_box.offset_left = -620
	prep_box.offset_right = -24
	prep_box.offset_top = -130
	prep_box.offset_bottom = -24
	prep_box.alignment = BoxContainer.ALIGNMENT_END
	prep_box.add_theme_constant_override("separation", 16)
	root.add_child(prep_box)
	var shop_b := _button("Mağaza", 34, Color(0.25, 0.45, 0.8), _open_shop)
	shop_b.custom_minimum_size = Vector2(220, 100)
	prep_box.add_child(shop_b)
	var open_b := _button("Dükkânı Aç", 40, Color(0.15, 0.65, 0.3), _open_day)
	open_b.custom_minimum_size = Vector2(320, 100)
	prep_box.add_child(open_b)

	end_panel = PanelContainer.new()
	end_panel.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1, 0.97), 24))
	_center(end_panel, Vector2(760, 700))
	end_panel.visible = false
	root.add_child(end_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	end_panel.add_child(box)
	end_stars = HBoxContainer.new()
	end_stars.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(end_stars)
	end_label = _label(30, true)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var b1 := _button("Mağaza", 34, Color(0.25, 0.45, 0.8), _open_shop)
	b1.custom_minimum_size = Vector2(240, 96)
	row.add_child(b1)
	var b2 := _button("Yeni gün", 36, Color(0.15, 0.65, 0.3), _next_day)
	b2.custom_minimum_size = Vector2(280, 96)
	row.add_child(b2)
	end_ad_btn = _button("Kazancı 2 katına çıkar (reklam izle)", 26, Color(0.85, 0.45, 0.1), _watch_ad)
	end_ad_btn.custom_minimum_size = Vector2(0, 80)
	box.add_child(end_ad_btn)
	var r := Button.new()
	r.text = "Baştan başla"
	r.flat = true
	r.add_theme_font_size_override("font_size", 24)
	r.add_theme_color_override("font_color", Color(0.5, 0.3, 0.3))
	r.pressed.connect(_reset_game)
	box.add_child(r)

	shop_panel = PanelContainer.new()
	shop_panel.add_theme_stylebox_override("panel", _flat_style(Color(0.98, 0.96, 0.92, 0.99), 24))
	_center(shop_panel, Vector2(1200, 880))
	shop_panel.visible = false
	root.add_child(shop_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 12)
	shop_panel.add_child(sv)
	var head := HBoxContainer.new()
	sv.add_child(head)
	var title := _label(40, true)
	title.text = "Mağaza"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	shop_cash = _label(32, true)
	head.add_child(shop_cash)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	sv.add_child(tabs)
	for tab in TABS:
		var tb := _button(tab[1], 26, Color(0.55, 0.35, 0.2), _set_tab.bind(tab[0]))
		tb.custom_minimum_size = Vector2(250, 68)
		tabs.add_child(tb)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(scroll)
	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 10)
	scroll.add_child(shop_list)
	var close := _button("Kapat", 32, Color(0.6, 0.25, 0.2), _close_shop)
	close.custom_minimum_size = Vector2(0, 84)
	sv.add_child(close)


func _center(c: Control, size: Vector2) -> void:
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.anchor_top = 0.5
	c.anchor_bottom = 0.5
	c.offset_left = -size.x / 2
	c.offset_right = size.x / 2
	c.offset_top = -size.y / 2
	c.offset_bottom = size.y / 2


func _refresh_ui() -> void:
	match phase:
		"hazirlik":
			lbl_top.text = "Gün %d   ·   HAZIRLIK   ·   Kasa: %d TL" % [day, cash]
		"acik":
			lbl_top.text = "Gün %d   ·   Saat %s   ·   Kasa: %d TL" % [day, _clock(), cash]
		_:
			lbl_top.text = "Gün %d   ·   Kasa: %d TL" % [day, cash]
	if event != "" and phase != "bitti":
		lbl_top.text += "   ·   " + str(EVENTS[event]["ad"])
	prep_box.visible = phase == "hazirlik" and not shop_panel.visible and not menu_open
	if menu_btn:
		menu_btn.visible = not menu_open and not shop_panel.visible


func _say(t: String) -> void:
	lbl_msg.text = t


func _float_text(text: String, col: Color, world: Vector3) -> void:
	var l := _label(44)
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	ui_root.add_child(l)
	l.position = cam.unproject_position(world) - Vector2(80, 40)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 120.0, 1.3)
	tw.tween_property(l, "modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


# ================= Mağaza =================

func _open_shop() -> void:
	shop_panel.visible = true
	end_panel.visible = false
	_fill_shop()
	_refresh_ui()


func _close_shop() -> void:
	shop_panel.visible = false
	if phase == "bitti":
		end_panel.visible = true
	_refresh_ui()


func _set_tab(t: String) -> void:
	shop_tab = t
	_fill_shop()


func _price(k: String) -> int:
	var prices: Array = SHOP[k]["fiyat"]
	var l := lvl(k)
	return int(prices[l]) if l < prices.size() else -1


func _noop() -> void:
	pass


func _fill_shop() -> void:
	shop_cash.text = "Kasa: %d TL   ·   %d yıldız" % [cash, stars_total]
	for c in shop_list.get_children():
		c.queue_free()
	for k in SHOP:
		var it: Dictionary = SHOP[k]
		if it["kat"] != shop_tab:
			continue
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1), 14))
		shop_list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		row.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var n := _label(30, true)
		var maxl: int = (it["fiyat"] as Array).size()
		n.text = str(it["ad"]) + (("   (seviye %d/%d)" % [lvl(k), maxl]) if maxl > 1 else "")
		v.add_child(n)
		var d := _label(22, true)
		d.text = str(it["acik"])
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.add_theme_color_override("font_color", Color(0.4, 0.35, 0.3))
		v.add_child(d)
		var p := _price(k)
		var b: Button
		if p < 0:
			b = _button("Alındı", 28, Color(0.4, 0.6, 0.4), _noop)
			b.disabled = true
		elif day < int(it["gun"]):
			b = _button("Gün %d" % int(it["gun"]), 28, Color(0.5, 0.5, 0.5), _noop)
			b.disabled = true
		elif it.has("gerek") and not has(str(it["gerek"])):
			b = _button("Önce %s" % str(SHOP[str(it["gerek"])]["ad"]), 22, Color(0.5, 0.5, 0.5), _noop)
			b.disabled = true
		else:
			b = _button("%d TL" % p, 30, Color(0.9, 0.55, 0.1), _buy_click.bind(k))
			b.disabled = cash < p
		b.custom_minimum_size = Vector2(230, 80)
		h.add_child(b)


func _buy_click(k: String) -> void:
	_buy(k)


func _buy(k: String) -> bool:
	var p := _price(k)
	if p < 0 or cash < p or day < int(SHOP[k]["gun"]):
		return false
	if SHOP[k].has("gerek") and not has(str(SHOP[k]["gerek"])):
		return false
	cash -= p
	lv[k] = lvl(k) + 1
	var all_menu := true
	for mk in SHOP:
		if SHOP[mk]["kat"] == "menu" and not has(mk):
			all_menu = false
	if all_menu:
		_ach("tam_menu")
	_apply_unlocks()
	_refresh_meat_tray()
	for t in TOPS:
		_refresh_top_tray(t)
	_sfx("kasa")
	if shop_panel.visible:
		_fill_shop()
	_refresh_ui()
	_save()
	return true


# ================= Giriş =================

func _hit(screen: Vector2) -> Object:
	var from := cam.project_ray_origin(screen)
	var to := from + cam.project_ray_normal(screen) * 50.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return null
	return r["collider"]


func _hit_id(screen: Vector2) -> String:
	var c := _hit(screen)
	if c == null:
		return ""
	return str(c.get_meta("id", ""))


func _plane_point(screen: Vector2, y: float) -> Vector3:
	var o := cam.project_ray_origin(screen)
	var n := cam.project_ray_normal(screen)
	if absf(n.y) < 0.0001:
		return o
	return o + n * ((y - o.y) / n.y)


func _unhandled_input(event: InputEvent) -> void:
	if phase == "bitti" or shop_panel.visible or menu_open or ad_panel.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion:
		_move(event.position)


func _press(pos: Vector2) -> void:
	var id := _hit_id(pos)
	if id.begins_with("spit_"):
		cut_spit = id.substr(5)
		cutting = true
		cut_start_y = pos.y
		_place_knife(pos)
		knife.visible = true
		return
	if id.begins_with("veg_"):
		_chop(id.substr(4))
		return
	if id.begins_with("meat_"):
		var mt := id.substr(5)
		if meat_counts[mt] < PORTION:
			_say("%s küvetinde yeterli et yok, dönerden kes!" % MEAT_NAMES[mt])
			return
		meat_counts[mt] -= PORTION
		_refresh_meat_tray()
		_start_drag(id, pos)
		return
	if EXTRAS.has(id) or DRINKS.has(id):
		_start_drag(id, pos)
		return
	match id:
		"lavas", "ekmek", "tabak":
			_start_drag(id, pos)
		"fritoz":
			_fry()
		"patates_al":
			if fries <= 0:
				_say("Patates yok. Fritöze dokun, kızarsın.")
				return
			fries -= 1
			_refresh_fries()
			_start_drag("patates", pos)
		"board":
			if plate_base == "":
				return
			if plate_mtype == "":
				_say("Önce et koy.")
				return
			if plate_base == "Dürüm" and not plate_wrapped:
				wrapping = true
				wrap_start = pos
				_say("Dürümü sarmak için parmağını düz bir şekilde yukarı kaydır!")
				return
			board_items.visible = false
			_start_drag(id, pos)
		"domates", "sogan", "marul":
			if top_counts[id] <= 0:
				_say("%s bitti! Kesme tahtasındakine dokun." % TOP_NAMES[id])
				return
			top_counts[id] -= 1
			_refresh_top_tray(id)
			_start_drag(id, pos)


func _start_drag(kind: String, pos: Vector2) -> void:
	dragging = kind
	held = _make_held(kind)
	held.position = _plane_point(pos, HOLD_Y)


func _move(pos: Vector2) -> void:
	if held:
		held.position = _plane_point(pos, HOLD_Y)
	elif wrapping:
		var p := clampf((wrap_start.y - pos.y) / 150.0, 0.0, 1.0)
		board_items.scale = Vector3(1, 1 + p * 2.0, 1 - 0.65 * p)
	elif cutting:
		_place_knife(pos)
		if pos.y - cut_start_y > 45.0:
			cut_start_y = pos.y
			_cut()


func _place_knife(pos: Vector2) -> void:
	var dn: Node3D = spits[cut_spit]["node"]
	var hh := 0.56 * DONER_S
	var top_p := dn.global_position + Vector3(0, hh, 0)
	var bot_p := dn.global_position - Vector3(0, hh, 0)
	var top_s := cam.unproject_position(top_p)
	var bot_s := cam.unproject_position(bot_p)
	var t := clampf(inverse_lerp(top_s.y, bot_s.y, pos.y), 0.0, 1.0)
	var to_cam := cam.global_position - dn.global_position
	to_cam.y = 0.0
	to_cam = to_cam.normalized()
	var center := top_p.lerp(bot_p, t)
	var radius := lerpf(0.32, 0.19, t) * DONER_S
	var side := to_cam.cross(Vector3.UP).normalized()
	var kb := Basis(side, Vector3.UP, to_cam).rotated(to_cam, -0.3)
	knife.global_transform = Transform3D(kb, center + to_cam * (radius + 0.015))


func _find_customer(pos: Vector2, hit: Object) -> Dictionary:
	if hit and hit.has_meta("cid"):
		var cid := int(hit.get_meta("cid"))
		for c in customers:
			if c["id"] == cid and c["state"] == "bekleyen":
				return c
	var best: Dictionary = {}
	var bd := 260.0
	for c in customers:
		if c["state"] != "bekleyen":
			continue
		var s := cam.unproject_position((c["node"] as Node3D).global_position + Vector3(0, 1.1, 0))
		var dd := s.distance_to(pos)
		if dd < bd:
			bd = dd
			best = c
	return best


func _fly_to(kind: String, from: Vector2, c: Dictionary) -> void:
	var fly := _make_held(kind)
	fly.position = _plane_point(from, HOLD_Y)
	var tw := create_tween()
	tw.tween_property(fly, "position", (c["node"] as Node3D).position + Vector3(0.25, 1.0, -0.15), 0.25)
	tw.tween_callback(fly.queue_free)


func _release(pos: Vector2) -> void:
	if cutting:
		cutting = false
		knife.visible = false
	if wrapping:
		wrapping = false
		board_items.scale = Vector3.ONE
		var dy := wrap_start.y - pos.y
		if dy >= 110.0:
			wrap_q = clampf(1.0 - absf(pos.x - wrap_start.x) / dy * 1.6, 0.0, 1.0)
			plate_wrapped = true
			if wrap_q > 0.8:
				perfect_wraps += 1
				if perfect_wraps >= 10:
					_ach("sarici")
			_rebuild_board()
			_sfx("birak")
			var msg := "Mükemmel sarma!" if wrap_q > 0.8 else ("Güzel sarma" if wrap_q > 0.5 else "Biraz dağınık oldu")
			_float_text(msg, Color(1, 0.95, 0.5), P_BOARD + Vector3(0, COUNTER_Y + 0.25, 0))
			_say("Dürüm hazır! Müşteriye sürükle.")
		else:
			_say("Biraz daha yukarı kaydır.")
		return
	if not held:
		return
	var kind := dragging
	held.queue_free()
	held = null
	dragging = ""
	var hit := _hit(pos)
	var target := "" if hit == null else str(hit.get_meta("id", ""))
	var ground := _plane_point(pos, COUNTER_Y)
	var on_board := target == "board" or (absf(ground.x - P_BOARD.x) < 0.38 and absf(ground.z - P_BOARD.z) < 0.28)
	var on_trash := target == "trash"
	if kind == "board":
		board_items.visible = true
		if on_trash:
			_say("Çöpe atıldı.")
			_clear_plate()
			return
		var c := _find_customer(pos, hit)
		if c.is_empty():
			if target == "customer" or ground.z > 1.2:
				_say("Bekleyen müşteri yok.")
			return
		if c["main_done"]:
			_say("Bu müşteri yemeğini aldı.")
			return
		_fly_to("board", pos, c)
		_serve(c)
		return
	if DRINKS.has(kind) or kind == "patates":
		var c2 := _find_customer(pos, hit)
		if not c2.is_empty():
			_give_side(c2, kind, pos)
		elif on_trash:
			_say("Çöpe atıldı.")
		elif kind == "patates":
			fries = mini(FRY_CAP, fries + 1)
			_refresh_fries()
		return
	if EXTRAS.has(kind):
		if on_board:
			_apply_extra(kind)
		return
	if on_board and _add_to_board(kind):
		return
	if on_trash:
		_say("Çöpe atıldı.")
		return
	_put_back(kind)


func _put_back(kind: String) -> void:
	if kind.begins_with("meat_"):
		var mt := kind.substr(5)
		meat_counts[mt] = mini(meat_cap(), meat_counts[mt] + PORTION)
		_refresh_meat_tray()
	elif TOPS.has(kind):
		top_counts[kind] = mini(top_cap(), top_counts[kind] + 1)
		_refresh_top_tray(kind)


func _add_to_board(kind: String) -> bool:
	if plate_wrapped:
		_say("Dürüm sarıldı, artık bir şey eklenemez.")
		_put_back(kind)
		return true
	if kind == "lavas" or kind == "ekmek" or kind == "tabak":
		if plate_base != "":
			_say("Tahtada zaten bir şey var.")
			return false
		if kind == "lavas":
			plate_base = "Dürüm"
		elif kind == "ekmek":
			plate_base = "Ekmek"
		else:
			plate_base = "İskender"
		cash -= 5
	elif kind.begins_with("meat_"):
		if plate_base == "":
			_say("Önce lavaş, ekmek ya da tabak koy.")
			_put_back(kind)
			return true
		if plate_mtype != "":
			_say("Et zaten konuldu.")
			_put_back(kind)
			return true
		plate_mtype = kind.substr(5)
	else:
		if plate_base == "":
			_say("Önce lavaş, ekmek ya da tabak koy.")
			_put_back(kind)
			return true
		if plate_tops.has(kind):
			_say("Bundan zaten var.")
			_put_back(kind)
			return true
		plate_tops.append(kind)
	_rebuild_board()
	_refresh_ui()
	_sfx("birak")
	return true


func _apply_extra(e: String) -> void:
	if plate_base == "" or plate_mtype == "":
		_say("Sos ve baharat için önce ekmek ve et koy.")
		return
	if plate_wrapped:
		_say("Dürüm sarıldı, sosu sarmadan önce ekle.")
		return
	if plate_extras.has(e):
		_say("Bundan zaten var.")
		return
	plate_extras.append(e)
	cash -= 2
	_rebuild_board()
	_sfx("birak")
	_float_text(str(EXTRAS[e]["ad"]).capitalize(), Color(1, 0.9, 0.6), P_BOARD + Vector3(0, COUNTER_Y + 0.2, 0))


func _clear_plate() -> void:
	plate_base = ""
	plate_mtype = ""
	plate_tops.clear()
	plate_extras.clear()
	plate_wrapped = false
	wrap_q = 0.0
	_rebuild_board()


# ================= Kesme, doğrama, kızartma =================

func _cut() -> void:
	if cut_cd > 0.0:
		return
	if power_off > 0.0:
		_say("Elektrik yok, ocak soğudu! Döner kesilemiyor.")
		return
	if meat_counts[cut_spit] >= meat_cap():
		_say("%s küveti dolu." % MEAT_NAMES[cut_spit])
		return
	cut_cd = CUT_COOLDOWN
	var gain := 1 + lvl("bicak")
	meat_counts[cut_spit] = mini(meat_cap(), meat_counts[cut_spit] + gain)
	cash -= 3
	_sfx("kes")
	_drops(knife.global_position)
	var piece := Node3D.new()
	for k in 2 + gain:
		_meat_piece(piece, Vector3(rng.randf_range(-0.03, 0.03), k * 0.008, 0), cut_spit)
	add_child(piece)
	piece.global_position = knife.global_position
	var tp: Vector3 = MEAT_TRAY[cut_spit]
	var tw := create_tween()
	tw.tween_property(piece, "global_position", Vector3(tp.x + rng.randf_range(-0.08, 0.08), COUNTER_Y + 0.08, tp.z), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(piece.queue_free)
	tw.tween_callback(_refresh_meat_tray)
	_say("%s: %d / %d  (bir porsiyon %d parça)" % [MEAT_NAMES[cut_spit], meat_counts[cut_spit], meat_cap(), PORTION])
	_refresh_ui()


func _chop(t: String) -> void:
	if chopping:
		return
	if top_counts[t] >= top_cap():
		_say("%s küveti zaten dolu." % TOP_NAMES[t])
		return
	chopping = true
	cash -= 10
	_say("%s doğranıyor..." % TOP_NAMES[t])
	var p: Vector3 = P_VEG[t]
	chop_knife.visible = true
	chop_knife.position = Vector3(p.x, COUNTER_Y + 0.25, p.z)
	var tw := create_tween()
	for i in 6:
		tw.tween_property(chop_knife, "position:y", COUNTER_Y + 0.1, 0.08)
		tw.tween_callback(_sfx.bind("dogra"))
		tw.tween_property(chop_knife, "position:y", COUNTER_Y + 0.25, 0.08)
		tw.tween_property(chop_knife, "position:z", p.z - 0.04 + i * 0.015, 0.02)
	tw.tween_callback(_chop_done.bind(t))
	_refresh_ui()


func _chop_done(t: String) -> void:
	chop_knife.visible = false
	top_counts[t] = mini(top_cap(), top_counts[t] + 5)
	_refresh_top_tray(t)
	chopping = false
	_say("%s küvetine eklendi (%d / %d)." % [TOP_NAMES[t], top_counts[t], top_cap()])


func _fry() -> void:
	if power_off > 0.0:
		_say("Elektrik yok, fritöz çalışmıyor!")
		return
	if frying:
		_say("Patatesler kızarıyor...")
		return
	if fries >= FRY_CAP:
		_say("Patates küveti dolu.")
		return
	frying = true
	fry_t = 0.0
	cash -= 8
	basket.position.y = COUNTER_Y + 0.15
	_sfx("kes")
	_say("Patates kızarıyor...")


func _update_fryer(delta: float) -> void:
	if not frying:
		oil_mat.emission_energy_multiplier = 0.4
		return
	fry_t += delta
	oil_mat.emission_energy_multiplier = 0.6 + 0.5 * absf(sin(fry_t * 9.0))
	if fry_t >= FRY_TIME:
		frying = false
		basket.position.y = COUNTER_Y + 0.21
		fries = mini(FRY_CAP, fries + 3)
		_refresh_fries()
		_sfx("birak")
		_say("Patates hazır! (%d porsiyon)" % fries)


# ================= Oyun döngüsü =================

func _open_day() -> void:
	if phase != "hazirlik":
		return
	phase = "acik"
	time_left = DAY_LEN
	spawn_in = 1.5
	_sfx("zil")
	_say("Dükkân açıldı! Müşteriler geliyor.")
	_refresh_ui()
	_save()


func _process(delta: float) -> void:
	for m in spits:
		var dn: Node3D = spits[m]["node"]
		dn.rotate_y(delta * 0.6)
	_update_street(delta)
	if menu_open:
		return
	_update_bubbles()
	_update_tutorial(delta)
	var h := 8.5
	if phase == "acik":
		h = 9.0 + 11.0 * (1.0 - time_left / DAY_LEN)
	elif phase == "bitti":
		h = 20.5
	if absf(h - tod) > 0.01:
		_apply_tod(h)
	if phase == "bitti":
		return
	cut_cd = maxf(0.0, cut_cd - delta)
	var pale := cut_cd / CUT_COOLDOWN
	var sm: StandardMaterial3D = spits[cut_spit]["mat"]
	var base: Color = MEAT_TINT[cut_spit]
	sm.albedo_color = Color(base.r * (1.0 + 0.25 * pale), base.g * (1.0 + 0.22 * pale), base.b * (1.0 + 0.15 * pale))
	_update_fryer(delta)
	if phase == "acik":
		if not screen_mode:
			time_left -= delta
		_update_event(delta)
		_update_customers(delta)
		_update_chopper(delta)
		if time_left <= 0.0:
			_end_day()
			return
	save_timer += delta
	if save_timer > 5.0:
		save_timer = 0.0
		_save()
	_refresh_ui()


func _update_chopper(delta: float) -> void:
	if not has("dograyici"):
		return
	chopper_t += delta
	chopper_light.emission_energy_multiplier = 1.0 + 2.0 * absf(sin(chopper_t * 4.0))
	if chopper_t < 4.0:
		return
	chopper_t = 0.0
	var best := ""
	for t in TOPS:
		if top_counts[t] < top_cap() and (best == "" or top_counts[t] < top_counts[best]):
			best = t
	if best != "":
		top_counts[best] += 1
		_refresh_top_tray(best)


# ================= Müşteriler =================

func _max_customers() -> int:
	return mini(3, 1 + (day + 1) / 2)


func _unlocked_extras() -> Array:
	var out: Array = []
	for e in EXTRAS:
		if e != "yogurt" and has(str(EXTRAS[e]["acan"])):
			out.append(e)
	return out


func _random_order() -> Dictionary:
	var o := {"base": "Dürüm", "meat": "tavuk", "tops": [], "extras": [], "drink": "", "fries": false}
	if has("iskender") and rng.randf() < 0.2:
		o["base"] = "İskender"
		o["meat"] = "et"
		o["extras"] = ["yogurt"]
	else:
		o["base"] = "Dürüm" if rng.randf() < 0.55 else "Ekmek"
		if has("et_doner") and rng.randf() < 0.5:
			o["meat"] = "et"
		var tops: Array = []
		for t in TOPS:
			if rng.randf() < 0.55:
				tops.append(t)
		o["tops"] = tops
		var ex: Array = []
		for e in _unlocked_extras():
			if rng.randf() < 0.3:
				ex.append(e)
		o["extras"] = ex
	var drinks: Array = []
	for dname in DRINKS:
		if has(dname):
			drinks.append(dname)
	if not drinks.is_empty() and rng.randf() < 0.4:
		o["drink"] = drinks[rng.randi_range(0, drinks.size() - 1)]
	if has("patates") and rng.randf() < 0.35:
		o["fries"] = true
	return o


func _pick_type() -> Dictionary:
	var total := 0
	for t in CTYPES:
		total += int(t["w"])
	var r := rng.randi_range(1, total)
	for t in CTYPES:
		r -= int(t["w"])
		if r <= 0:
			return t
	return CTYPES[0]


func _free_spot() -> int:
	var used: Array = []
	for c in customers:
		if c["state"] != "giden":
			used.append(c["spot"])
	var free: Array = []
	for i in SPOTS.size():
		if not used.has(i):
			free.append(i)
	if free.is_empty():
		return -1
	return free[rng.randi_range(0, free.size() - 1)]


func _make_bubble() -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _flat_style(Color(1, 1, 1, 0.95), 18))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	ui_root.add_child(panel)
	ui_root.move_child(panel, 0)
	var bv := VBoxContainer.new()
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bv)
	var soz := _label(20, true)
	soz.add_theme_color_override("font_color", Color(0.45, 0.4, 0.38))
	soz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(soz)
	var text := _label(26, true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(text)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(200, 14)
	bar.max_value = 1.0
	bar.step = 0.001
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := _flat_style(Color(0.85, 0.85, 0.85), 7)
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	var fill := _flat_style(Color(0.2, 0.75, 0.3), 7)
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bv.add_child(bar)
	return {"panel": panel, "soz": soz, "text": text, "bar": bar, "fill": fill}


func _order_text(c: Dictionary) -> String:
	var lines: Array[String] = []
	if not c["main_done"]:
		if c["base"] == "İskender":
			lines.append("İskender")
		else:
			var title := "%s %s" % [MEAT_NAMES[c["meat"]] if has("et_doner") else "", str(c["base"]).to_lower()]
			lines.append(title.strip_edges().capitalize() if not has("et_doner") else title)
			var names: Array[String] = []
			for t in c["tops"]:
				names.append(str(TOP_NAMES[t]).to_lower())
			lines.append("sade" if names.is_empty() else ", ".join(PackedStringArray(names)))
			var ex: Array[String] = []
			for e in c["extras"]:
				ex.append(str(EXTRAS[e]["ad"]))
			if not ex.is_empty():
				lines.append(", ".join(PackedStringArray(ex)))
	var side: Array[String] = []
	if c["drink"] != "" and not c["drink_done"]:
		side.append(str(c["drink"]))
	if c["fries"] and not c["fries_done"]:
		side.append("patates")
	if not side.is_empty():
		lines.append("+ " + ", ".join(PackedStringArray(side)))
	return "\n".join(PackedStringArray(lines))


func _build_person(n: Node3D) -> void:
	var shirt := _mat("fabric", Color.from_hsv(rng.randf(), 0.55, 0.8), 0.0, false, "", 0.9)
	var pants := _mat("fabric", Color.from_hsv(0.6, rng.randf_range(0.2, 0.5), rng.randf_range(0.2, 0.45)), 0.0, false, "", 0.9)
	var skin_tones := [Color(0.95, 0.78, 0.62), Color(0.86, 0.65, 0.48), Color(0.72, 0.52, 0.36), Color(0.55, 0.38, 0.26)]
	var skin := _plain(skin_tones[rng.randi() % skin_tones.size()])
	var hair := _plain(Color(0.12, 0.08, 0.05) if rng.randf() < 0.7 else Color(0.6, 0.6, 0.6), 0.9)
	_capsule(0.09, 0.85, Vector3(-0.11, 0.43, 0), pants, n)
	_capsule(0.09, 0.85, Vector3(0.11, 0.43, 0), pants, n)
	_box(Vector3(0.14, 0.07, 0.24), Vector3(-0.11, 0.035, -0.04), _plain(Color(0.1, 0.1, 0.1)), n)
	_box(Vector3(0.14, 0.07, 0.24), Vector3(0.11, 0.035, -0.04), _plain(Color(0.1, 0.1, 0.1)), n)
	var torso := _capsule(0.22, 0.75, Vector3(0, 1.1, 0), shirt, n)
	torso.scale = Vector3(1, 1, 0.75)
	_capsule(0.065, 0.62, Vector3(-0.29, 1.07, 0), shirt, n)
	_capsule(0.065, 0.62, Vector3(0.29, 1.07, 0), shirt, n)
	_sphere(0.06, Vector3(-0.29, 0.74, 0), skin, n)
	_sphere(0.06, Vector3(0.29, 0.74, 0), skin, n)
	_cyl(0.06, 0.07, 0.08, Vector3(0, 1.5, 0), skin, n)
	_sphere(0.15, Vector3(0, 1.64, 0), skin, n)
	_sphere(0.03, Vector3(0, 1.63, -0.15), skin, n)
	var white := _plain(Color(0.98, 0.98, 0.98))
	var black := _plain(Color(0.05, 0.05, 0.05))
	for sx in [-0.055, 0.055]:
		_sphere(0.022, Vector3(sx, 1.68, -0.13), white, n)
		_sphere(0.012, Vector3(sx, 1.68, -0.148), black, n)
	var h := _sphere(0.158, Vector3(0, 1.7, 0.02), hair, n)
	h.scale = Vector3(1, 0.75, 1)
	if rng.randf() < 0.4:
		_box(Vector3(0.1, 0.018, 0.02), Vector3(0, 1.58, -0.145), hair, n)
	if rng.randf() < 0.3:
		var capm := _plain(Color.from_hsv(rng.randf(), 0.7, 0.7))
		_cyl(0.165, 0.165, 0.08, Vector3(0, 1.77, 0), capm, n)
		_box(Vector3(0.2, 0.015, 0.12), Vector3(0, 1.74, -0.2), capm, n)


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


func _rel_xform(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _model_height(root: Node3D) -> float:
	var lo := INF
	var hi := -INF
	for mi in _meshes(root):
		var box: AABB = _rel_xform(mi, root) * mi.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	return hi - lo if hi > lo else 0.0


func _char_model(name: String) -> Node3D:
	if not char_cache.has(name):
		char_cache[name] = load("res://models/karakter/%s.glb" % name)
	var ps = char_cache[name]
	if ps == null:
		return null
	var m := (ps as PackedScene).instantiate() as Node3D
	var h := _model_height(m)
	m.scale = Vector3.ONE * (1.5 / h if h > 0.05 else 1.8)
	var ap := _find_anim(m)
	if ap:
		for a in ["idle", "walk", "sprint"]:
			if ap.has_animation(a):
				ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return m


func _play(c: Dictionary, anim: String) -> void:
	var ap = c.get("anim")
	if ap == null:
		return
	var player := ap as AnimationPlayer
	if player.has_animation(anim) and player.current_animation != anim:
		player.play(anim, 0.2)


func _face(n: Node3D, dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.001:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), 0.25)


func _quote(c: Dictionary, lines: Array, col: Color) -> void:
	var l := _label(24)
	l.text = "\"%s\"" % str(lines[rng.randi_range(0, lines.size() - 1)])
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	ui_root.add_child(l)
	l.position = cam.unproject_position((c["node"] as Node3D).position + Vector3(0, 1.2, 0)) - Vector2(120, 0)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func _spawn_customer(force_type: Dictionary = {}) -> Dictionary:
	var spot := _free_spot()
	if spot < 0:
		return {}
	var ty: Dictionary = force_type if not force_type.is_empty() else _pick_type()
	var inspector: bool = ty["ad"] == "Müfettiş"
	var order := _random_order()
	if tut_step >= 0 and not inspector and plate_base != "":
		ty = CTYPES[1]
		order = {"base": plate_base, "meat": plate_mtype if plate_mtype != "" else "tavuk", "tops": Array(plate_tops), "extras": Array(plate_extras), "drink": "", "fries": false}
	elif ty["ad"] == "Müdavim":
		if regular_order.is_empty() or not regular_order.has("meat"):
			regular_order = order.duplicate(true)
		order = regular_order.duplicate(true)
	var n := Node3D.new()
	var model := _char_model(INSPECTOR_CHAR if inspector else CHARS[rng.randi_range(0, CHARS.size() - 1)])
	var ap: AnimationPlayer = null
	if model:
		n.add_child(model)
		ap = _find_anim(model)
	else:
		_build_person(n)
	cid_next += 1
	var body := _pickable("customer", Vector3(0, 0.95, 0), Vector3(0.7, 1.9, 0.5), n)
	body.set_meta("cid", cid_next)
	n.position = DOOR_SPOT
	add_child(n)
	_sfx("zil")
	var sz: Array = ty["soz"]
	var items := 1 + (1 if order["drink"] != "" else 0) + (1 if order["fries"] else 0)
	var p := maxf(30.0, 55.0 - day * 1.5) * float(ty["sabir"]) * (1.0 + 0.25 * (items - 1))
	if event == "mac":
		p *= 0.85
	var c := {
		"id": cid_next, "node": n, "spot": spot, "target": Vector3(SPOTS[spot], 0, SPOT_Z), "type": ty,
		"base": order["base"], "meat": order.get("meat", "tavuk"), "tops": (order["tops"] as Array).duplicate(),
		"extras": (order.get("extras", []) as Array).duplicate(), "drink": str(order.get("drink", "")),
		"fries": bool(order.get("fries", false)), "main_done": false,
		"drink_done": str(order.get("drink", "")) == "", "fries_done": not bool(order.get("fries", false)),
		"patience": p, "max": p, "state": "gelen",
		"line": sz[rng.randi_range(0, sz.size() - 1)], "degis": ty["ad"] == "Mızmız" and order["base"] != "İskender",
		"ui": _make_bubble(), "anim": ap, "react": 0.0, "inspector": inspector, "inspect_t": 0.0,
	}
	if inspector:
		c["main_done"] = true
		c["drink_done"] = true
		c["fries_done"] = true
		c["degis"] = false
	_play(c, "walk")
	customers.append(c)
	return c


func _spawn_wait() -> float:
	var w := rng.randf_range(5.0, 10.0) * maxf(0.5, 1.0 - day * 0.04)
	if event == "mac":
		w *= 0.6
	if event == "iftar" and time_left < 35.0:
		w *= 0.4
	return w


func _update_customers(delta: float) -> void:
	var active := 0
	for c in customers:
		if c["state"] != "giden":
			active += 1
	spawn_in -= delta
	var cap := 3 if event == "mac" or (event == "iftar" and time_left < 35.0) else _max_customers()
	if tut_step >= 0:
		cap = 1
	if spawn_in <= 0.0 and active < cap:
		_spawn_customer()
		spawn_in = _spawn_wait()
	var gone: Array = []
	for c in customers:
		var n: Node3D = c["node"]
		var tgt: Vector3 = c["target"]
		var bob: bool = c["anim"] == null
		match c["state"]:
			"gelen":
				var goal: Vector3 = DOOR_IN if n.position.z > DOOR_IN.z + 0.05 else tgt
				_face(n, goal - n.position)
				n.position = n.position.move_toward(goal, delta * 2.0)
				if bob:
					n.position.y = absf(sin(n.position.z * 6.0)) * 0.03
				if Vector2(n.position.x - tgt.x, n.position.z - tgt.z).length() < 0.05:
					n.position = tgt
					n.rotation.y = PI
					c["state"] = "bekleyen"
					_play(c, "idle")
					(c["ui"]["soz"] as Label).text = c["line"]
					if c["inspector"]:
						c["inspect_t"] = 2.5
						(c["ui"]["text"] as Label).text = "Denetim yapılıyor..."
					else:
						(c["ui"]["text"] as Label).text = _order_text(c)
			"bekleyen":
				n.rotation.y = lerp_angle(n.rotation.y, PI, 0.2)
				if c["inspector"]:
					c["inspect_t"] -= delta
					if c["inspect_t"] <= 0.0:
						_inspect(c)
					continue
				c["patience"] -= delta
				if c["degis"] and not c["main_done"] and c["patience"] < c["max"] * 0.6:
					c["degis"] = false
					var t: String = TOPS[rng.randi_range(0, 2)]
					var tops: Array = c["tops"]
					if tops.has(t):
						tops.erase(t)
					else:
						tops.append(t)
					(c["ui"]["soz"] as Label).text = "Aa, fikrimi değiştirdim!"
					(c["ui"]["text"] as Label).text = _order_text(c)
					_play(c, "emote-no")
					_sfx("yanlis")
				if c["patience"] <= 0.0:
					lost += 1
					_say("Bir müşteri beklemekten sıkılıp gitti!")
					_quote(c, BORED, Color(1, 0.6, 0.5))
					_play(c, "emote-no")
					c["react"] = 1.2
					c["state"] = "giden"
			"giden":
				if c["react"] > 0.0:
					c["react"] -= delta
					continue
				_play(c, "walk")
				var out_goal: Vector3 = DOOR_IN if n.position.z < DOOR_IN.z - 0.05 else DOOR_SPOT
				_face(n, out_goal - n.position)
				n.position = n.position.move_toward(out_goal, delta * 2.4)
				if bob:
					n.position.y = absf(sin(n.position.z * 6.0)) * 0.03
				if n.position.distance_to(DOOR_SPOT) < 0.1:
					gone.append(c)
	for c in gone:
		(c["node"] as Node3D).queue_free()
		(c["ui"]["panel"] as Control).queue_free()
		customers.erase(c)


func _inspect(c: Dictionary) -> void:
	var ok: bool = meat_counts["tavuk"] >= PORTION
	for t in TOPS:
		if top_counts[t] < 1:
			ok = false
	var world := (c["node"] as Node3D).position + Vector3(0, 1.85, 0)
	if ok:
		cash += 200
		tips += 200
		_sfx("kasa")
		_play(c, "emote-yes")
		_float_text("Denetim başarılı! +200 TL", Color(0.4, 1, 0.4), world)
		_ach("denetim")
		_say("Müfettiş memnun kaldı: küvetler dolu, dükkân hazır!")
	else:
		cash -= 150
		_sfx("yanlis")
		_play(c, "emote-no")
		_float_text("Ceza! -150 TL", Color(1, 0.35, 0.3), world)
		_say("Müfettiş boş küvet buldu, ceza yazdı! Küvetleri dolu tut.")
	c["state"] = "giden"
	c["react"] = 1.5
	_refresh_ui()


func _set_power(on: bool) -> void:
	for l in lights:
		var light := l as Light3D
		if not light.has_meta("e"):
			light.set_meta("e", light.light_energy)
		light.light_energy = float(light.get_meta("e")) if on else 0.0
	for m in glow_mats:
		(m as StandardMaterial3D).emission_energy_multiplier = 2.5 if on else 0.0
	env_ref.ambient_light_energy = 0.45 if on else 0.18


func _update_event(delta: float) -> void:
	if power_off > 0.0:
		power_off -= delta
		if power_off <= 0.0:
			_set_power(true)
			_sfx("zil")
			_say("Elektrik geldi! Ocaklar yeniden ısınıyor.")
	if event == "" or event_fired:
		return
	match event:
		"elektrik":
			if time_left < DAY_LEN * 0.6:
				event_fired = true
				power_off = 15.0
				_set_power(false)
				_sfx("yanlis")
				_float_text("Elektrik kesildi!", Color(1, 0.8, 0.3), Vector3(0.2, 2.2, 1.5))
				_say("Elektrik kesildi! 15 saniye döner kesilemez, fritöz çalışmaz.")
		"denetim":
			if time_left < DAY_LEN * 0.55 and _free_spot() >= 0:
				event_fired = true
				_spawn_customer(INSPECTOR)
		"iftar":
			if time_left < 35.0:
				event_fired = true
				spawn_in = 0.5
				_float_text("İftar vakti! Kalabalık geliyor!", Color(1, 0.85, 0.4), Vector3(0.2, 2.2, 1.5))
				_say("İftar kalabalığı! Şimdi herkes biraz fazla ödüyor.")


func _update_bubbles() -> void:
	for c in customers:
		var panel: PanelContainer = c["ui"]["panel"]
		if c["state"] != "bekleyen" or phase != "acik":
			panel.visible = false
			continue
		var head := (c["node"] as Node3D).global_position + Vector3(0, 1.75, 0)
		if cam.is_position_behind(head):
			panel.visible = false
			continue
		panel.visible = true
		var r: float = clampf(c["patience"] / c["max"], 0.0, 1.0)
		(c["ui"]["bar"] as ProgressBar).value = r
		(c["ui"]["fill"] as StyleBoxFlat).bg_color = Color(0.2, 0.75, 0.3) if r > 0.5 else (Color(1, 0.7, 0.1) if r > 0.25 else Color(0.9, 0.2, 0.15))
		var s := cam.unproject_position(head)
		var vp := get_viewport().get_visible_rect().size
		var pos := s - Vector2(panel.size.x / 2.0, panel.size.y)
		pos.x = clampf(pos.x, 8.0, vp.x - panel.size.x - 8.0)
		pos.y = clampf(pos.y, 100.0, vp.y - panel.size.y - 8.0)
		panel.position = pos


func _main_price(c: Dictionary) -> int:
	if c["base"] == "İskender":
		return 220
	var p := 120 if c["base"] == "Dürüm" else 100
	if c["meat"] == "et":
		p += 30
	return p


func _check_done(c: Dictionary) -> void:
	if c["main_done"] and c["drink_done"] and c["fries_done"]:
		c["state"] = "giden"
		c["react"] = 1.2
	else:
		(c["ui"]["text"] as Label).text = _order_text(c)


func _serve(c: Dictionary) -> void:
	var err := 0
	if plate_base != c["base"]:
		err += 1
	if plate_mtype != c["meat"]:
		err += 1
	var want: Array = c["tops"]
	for t in TOPS:
		if plate_tops.has(t) != want.has(t):
			err += 1
	var want_ex: Array = c["extras"]
	var ex_ok := 0
	for e in EXTRAS:
		if plate_extras.has(e) != want_ex.has(e):
			err += 1
		elif plate_extras.has(e):
			ex_ok += 1
	var price := _main_price(c)
	var pay := 0
	var tip := 0
	var world := (c["node"] as Node3D).position + Vector3(0, 1.85, 0)
	if err == 0:
		pay = price + ex_ok * 5
		var ratio: float = c["patience"] / c["max"]
		var tip_rate: float = 0.1 * ratio + float(c["type"]["bahsis"]) + decor_bonus() + (0.2 if event == "mac" else 0.0)
		tip = int(price * tip_rate)
		if plate_base == "Dürüm":
			tip += int(20.0 * wrap_q)
		_sfx("kasa")
		_float_text("+%d TL" % (pay + tip), Color(0.4, 1, 0.4), world)
		_say("Eline sağlık! %d TL + %d TL bahşiş" % [pay, tip])
		_play(c, "emote-yes")
		_quote(c, HAPPY, Color(1, 1, 1))
		_confetti((c["node"] as Node3D).position + Vector3(0, 1.9, 0))
	elif err == 1:
		pay = int(price * 0.6)
		_sfx("yanlis")
		_float_text("Yanlış! +%d TL" % pay, Color(1, 0.8, 0.3), world)
		_play(c, "emote-no")
		_say("Sipariş biraz yanlış... +%d TL" % pay)
	else:
		pay = int(price * 0.3)
		_sfx("yanlis")
		_float_text("Çok yanlış! +%d TL" % pay, Color(1, 0.4, 0.3), world)
		_play(c, "emote-no")
		_quote(c, ANGRY, Color(1, 0.7, 0.6))
		_say("Sipariş yanlış! +%d TL" % pay)
	if event == "iftar" and time_left < 35.0:
		pay = int(pay * 1.15)
	cash += pay + tip
	earned += pay
	tips += tip
	served += 1
	total_served += 1
	_coins(world, pay + tip)
	_ach("ilk")
	if total_served >= 100:
		_ach("yuz")
	_check_rich()
	c["main_done"] = true
	_clear_plate()
	_check_done(c)
	_refresh_ui()
	_save()


func _give_side(c: Dictionary, kind: String, from: Vector2) -> void:
	var world := (c["node"] as Node3D).position + Vector3(0, 1.85, 0)
	var ok := false
	var price := 0
	if DRINKS.has(kind) and c["drink"] == kind and not c["drink_done"]:
		c["drink_done"] = true
		price = int(DRINKS[kind])
		ok = true
	elif kind == "patates" and c["fries"] and not c["fries_done"]:
		c["fries_done"] = true
		price = FRIES_PRICE
		ok = true
	if not ok:
		_sfx("yanlis")
		_float_text("Bunu istemedim!", Color(1, 0.5, 0.3), world)
		return
	_fly_to(kind, from, c)
	cash += price
	earned += price
	_coins(world, price)
	_sfx("kasa")
	_float_text("+%d TL" % price, Color(0.4, 1, 0.4), world)
	_check_done(c)
	_refresh_ui()


# ================= Gün sonu =================

func _rent() -> int:
	return 150 + day * 25


func _target() -> int:
	return 300 + day * 60


func _end_day() -> void:
	phase = "bitti"
	time_left = 0.0
	if held:
		held.queue_free()
		held = null
		dragging = ""
	wrapping = false
	cutting = false
	frying = false
	if power_off > 0.0:
		power_off = 0.0
		_set_power(true)
	basket.position.y = COUNTER_Y + 0.21
	board_items.visible = true
	board_items.scale = Vector3.ONE
	knife.visible = false
	for c in customers:
		(c["node"] as Node3D).queue_free()
		(c["ui"]["panel"] as Control).queue_free()
	customers.clear()
	var s := 0
	if served >= 2:
		s += 1
	if earned + tips >= _target():
		s += 1
	if lost == 0 and served >= 3:
		s += 1
	last_stars = s
	stars_total += s
	if s == 3:
		_ach("uc_yildiz")
	if lost == 0 and served >= 5:
		_ach("kusursuz")
	ad_used = false
	cash -= _rent()
	_show_end()
	_save()


func _show_end() -> void:
	for ch in end_stars.get_children():
		ch.queue_free()
	end_stars.add_child(_star_row(last_stars, 90))
	end_label.text = "Gün %d bitti\n\nServis: %d   ·   Kaçan: %d\nSatış: %d TL   ·   Bahşiş: %d TL\nHedef: %d TL\nKira: -%d TL\nKasa: %d TL   ·   Toplam yıldız: %d" % [
		day, served, lost, earned, tips, _target(), _rent(), cash, stars_total]
	end_panel.visible = true
	end_ad_btn.visible = _ads_supported() and (earned + tips) > 0
	end_ad_btn.disabled = ad_used
	_refresh_ui()


func _next_day() -> void:
	day += 1
	earned = 0
	tips = 0
	served = 0
	lost = 0
	time_left = DAY_LEN
	phase = "hazirlik"
	for m in MEATS:
		meat_counts[m] = 0
	for t in TOPS:
		top_counts[t] = 0
		_refresh_top_tray(t)
	fries = 0
	_refresh_fries()
	_refresh_meat_tray()
	_clear_plate()
	end_panel.visible = false
	shop_panel.visible = false
	_refresh_ui()
	event = ""
	event_fired = false
	if day >= 2 and rng.randf() < 0.4:
		var opts: Array = []
		for k in EVENTS:
			if day >= int(EVENTS[k]["gun"]):
				opts.append(k)
		event = opts[rng.randi_range(0, opts.size() - 1)]
	if event != "":
		_say("Gün %d: %s %s" % [day, EVENTS[event]["ad"], EVENTS[event]["acik"]])
	else:
		_say("Gün %d: hazırlık zamanı! Küvetleri doldur, sonra dükkânı aç." % day)
	_refresh_ui()
	_save()


func _reset_game() -> void:
	ad_used = false
	day = 0
	cash = 0
	lv.clear()
	stars_total = 0
	last_stars = 0
	regular_order = {}
	_apply_unlocks()
	_next_day()
	_say("Yeni dükkân açıldı! Önce hazırlık yap.")


# ================= Otomatik test (sadece derlemede çalışır) =================

func _scr(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func _cut_n(kind: String, n: int) -> void:
	var d := _scr((spits[kind]["node"] as Node3D).global_position + Vector3(0.12, 0.2, 0))
	for i in n:
		cut_cd = 0.0
		_press(d)
		_move(d + Vector2(0, 60))
		_release(d + Vector2(0, 60))


func _ready_customer(base: String, meat: String, tops: Array, extras: Array, drink: String) -> Dictionary:
	var c := _spawn_customer()
	assert(not c.is_empty(), "müşteri gelmedi")
	(c["node"] as Node3D).position = c["target"]
	c["state"] = "bekleyen"
	c["base"] = base
	c["meat"] = meat
	c["tops"] = tops
	c["extras"] = extras
	c["drink"] = drink
	c["drink_done"] = drink == ""
	c["fries"] = false
	c["fries_done"] = true
	c["degis"] = false
	return c


func _selftest_timeout() -> void:
	print("SELFTEST ZAMAN ASIMI")
	get_tree().quit(1)


func _selftest() -> void:
	for i in 5:
		await get_tree().physics_frame
	assert(phase == "hazirlik", "hazırlık ile başlamadı")
	print("adim 1")
	assert(meat_counts["tavuk"] == 0 and top_counts["domates"] == 0, "küvetler boş değil")
	print("adim 2")
	assert(not (stations["et_doner"] as Node3D).visible, "et döner baştan açık")
	print("adim 3")
	var board_s := _scr(Vector3(P_BOARD.x, COUNTER_Y + 0.05, P_BOARD.z))
	_cut_n("tavuk", PORTION)
	assert(meat_counts["tavuk"] == PORTION, "kesme çalışmadı: %d" % meat_counts["tavuk"])
	print("adim 4")
	var vp: Vector3 = P_VEG["domates"]
	_press(_scr(Vector3(vp.x, COUNTER_Y + 0.1, vp.z)))
	await get_tree().create_timer(1.9).timeout
	assert(top_counts["domates"] == 5, "doğrama çalışmadı")
	print("adim 5")
	_press(_scr(Vector3(P_LAVAS.x, COUNTER_Y + 0.05, P_LAVAS.z)))
	assert(dragging == "lavas", "lavaş tutulamadı: '%s'" % dragging)
	print("adim 6")
	_move(board_s)
	_release(board_s)
	assert(plate_base == "Dürüm", "lavaş tahtaya konmadı")
	print("adim 7")
	_press(_scr(Vector3(P_MEAT.x, COUNTER_Y + 0.05, P_MEAT.z)))
	assert(dragging == "meat_tavuk", "et tutulamadı: '%s'" % dragging)
	print("adim 8")
	_release(board_s)
	assert(plate_mtype == "tavuk" and meat_counts["tavuk"] == 0, "et konmadı")
	print("adim 9")
	var tp: Vector3 = P_TRAY["domates"]
	_press(_scr(Vector3(tp.x, COUNTER_Y + 0.05, tp.z)))
	_release(board_s)
	assert(plate_tops.has("domates"), "domates konmadı")
	print("adim 10")
	_press(board_s)
	assert(wrapping, "sarma başlamadı")
	print("adim 11")
	_move(board_s - Vector2(0, 200))
	_release(board_s - Vector2(0, 200))
	assert(plate_wrapped and wrap_q > 0.9, "sarma çalışmadı")
	print("adim 12")
	_open_day()
	assert(phase == "acik", "dükkân açılmadı")
	print("adim 13")
	var c := _ready_customer("Dürüm", "tavuk", ["domates"], [], "")
	for i in 3:
		await get_tree().physics_frame
	var before := cash
	_press(board_s)
	assert(dragging == "board", "dürüm tutulamadı")
	print("adim 14")
	var cs := _scr((c["target"] as Vector3) + Vector3(0, 1.0, 0))
	_move(cs)
	_release(cs)
	assert(cash > before, "servis çalışmadı")
	print("adim 15")
	assert(c["state"] == "giden", "müşteri gitmedi")
	print("adim 16")

	# aşama 2: menü ve soslar
	day = 6
	cash = 20000
	for k in ["et_doner", "iskender", "patates", "ayran", "aci_sos"]:
		assert(_buy(k), "satın alınamadı: " + k)
		print("adim 17")
	assert((stations["et_doner"] as Node3D).visible and (stations["yogurt" if stations.has("yogurt") else "iskender"] as Node3D).visible, "istasyonlar açılmadı")
	print("adim 18")
	for i in 3:
		await get_tree().physics_frame
	_cut_n("et", PORTION)
	assert(meat_counts["et"] == PORTION, "et döner kesilmedi: %d" % meat_counts["et"])
	print("adim 19")
	_press(_scr(Vector3(P_PLATES.x, COUNTER_Y + 0.05, P_PLATES.z)))
	assert(dragging == "tabak", "tabak tutulamadı: '%s'" % dragging)
	print("adim 20")
	_release(board_s)
	assert(plate_base == "İskender", "tabak konmadı")
	print("adim 21")
	var et_tray: Vector3 = MEAT_TRAY["et"]
	_press(_scr(Vector3(et_tray.x, COUNTER_Y + 0.05, et_tray.z)))
	assert(dragging == "meat_et", "et küveti tutulamadı: '%s'" % dragging)
	print("adim 22")
	_release(board_s)
	assert(plate_mtype == "et", "et konmadı")
	print("adim 23")
	_press(_scr(Vector3(float(EXTRAS["yogurt"]["x"]), COUNTER_Y + 0.1, EXTRA_Z)))
	assert(dragging == "yogurt", "yoğurt tutulamadı: '%s'" % dragging)
	print("adim 24")
	_release(board_s)
	assert(plate_extras.has("yogurt"), "yoğurt eklenmedi")
	print("adim 25")
	var c2 := _ready_customer("İskender", "et", [], ["yogurt"], "ayran")
	for i in 3:
		await get_tree().physics_frame
	var cs2 := _scr((c2["target"] as Vector3) + Vector3(0, 1.0, 0))
	_press(board_s)
	_release(cs2)
	assert(c2["main_done"] and c2["state"] == "bekleyen", "iskender servis edilemedi")
	print("adim 26")
	_press(_scr(Vector3(P_AYRAN.x, COUNTER_Y + 0.08, P_DRINKS.z)))
	assert(dragging == "ayran", "ayran tutulamadı: '%s'" % dragging)
	print("adim 27")
	_release(cs2)
	assert(c2["drink_done"] and c2["state"] == "giden", "ayran verilemedi")
	print("adim 28")
	_press(_scr(Vector3(P_FRYER.x, COUNTER_Y + 0.12, P_FRYER.z)))
	assert(frying, "fritöz çalışmadı")
	print("adim 29")
	await get_tree().create_timer(FRY_TIME + 0.4).timeout
	assert(fries == 3, "patates kızarmadı: %d" % fries)
	print("adim 30")
	var o := _random_order()
	assert(o.has("drink") and o.has("extras"), "sipariş eksik")
	print("adim karakter")
	var cm := _char_model("character-female-b")
	assert(cm != null, "karakter yüklenmedi")
	var cap := _find_anim(cm)
	assert(cap != null and cap.has_animation("walk") and cap.has_animation("idle"), "karakter animasyonu yok")
	assert(_model_height(cm) * cm.scale.y > 1.3, "karakter boyu yanlış: %f" % (_model_height(cm) * cm.scale.y))
	cm.free()
	print("adim olaylar")
	event = "elektrik"
	event_fired = false
	time_left = DAY_LEN * 0.5
	_update_event(0.01)
	assert(power_off > 0.0 and (lights[0] as Light3D).light_energy == 0.0, "elektrik kesilmedi")
	var before_cut: int = meat_counts["tavuk"]
	_cut_n("tavuk", 2)
	assert(meat_counts["tavuk"] == before_cut, "elektriksiz kesim oldu")
	_update_event(20.0)
	assert(power_off <= 0.0 and (lights[0] as Light3D).light_energy > 0.0, "elektrik gelmedi")
	for cc in customers:
		(cc["node"] as Node3D).queue_free()
		(cc["ui"]["panel"] as Control).queue_free()
	customers.clear()
	event = "denetim"
	event_fired = false
	_update_event(0.01)
	assert(event_fired and customers.size() == 1 and customers[0]["inspector"], "müfettiş gelmedi")
	var cash0 := cash
	_inspect(customers[0])
	assert(cash != cash0, "denetim sonuç vermedi")
	event = ""
	print("adim sokak")
	_apply_tod(21.0)
	assert(sun_light.light_energy < 0.3 and (street_lights[0] as OmniLight3D).light_energy > 1.0, "gece olmadı")
	_apply_tod(12.0)
	assert(sun_light.light_energy > 0.7 and (street_lights[0] as OmniLight3D).light_energy == 0.0, "gündüz olmadı")
	assert(passers.size() == 3 and cars.size() == 3, "sokak boş")
	_update_street(0.5)
	_confetti(Vector3(0, 2, 2))
	_coins(Vector3(0, 1.5, 1.7), 120)
	_drops(Vector3(-1.4, 1.5, 0.5))
	assert(music != null and music.stream != null, "müzik yok")
	print("adim menu")
	_open_menu()
	assert(menu_open and menu_panel.visible, "menü açılmadı")
	_show_info()
	_show_ach()
	_show_settings()
	_toggle_music()
	assert(not bool(settings["muzik"]) and music.volume_db < -60.0, "müzik kapanmadı")
	_toggle_music()
	reward_date = ""
	_check_reward()
	assert(reward_panel.visible, "günlük ödül çıkmadı")
	var c_r := cash
	_claim_reward()
	assert(cash > c_r and reward_date == _today(), "ödül alınamadı")
	_close_menu()
	assert(not menu_open, "menü kapanmadı")
	assert(bool(ach_done.get("ilk", false)), "ilk başarım verilmedi")
	meat_counts["tavuk"] = PORTION
	tut_step = 0
	_tut_show()
	_update_tutorial(0.1)
	assert(tut_step >= 1 and tut_banner.visible, "eğitim ilerlemedi")
	tut_step = -1
	tut_banner.visible = false
	print("adim 31")

	selftest = false
	_save()
	var saved_day := day
	day = 99
	lv.clear()
	_load()
	assert(day == saved_day and has("iskender"), "kayıt yüklenmedi")
	print("adim 32")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	selftest = true
	_end_day()
	assert(phase == "bitti" and customers.is_empty(), "gün bitmedi")
	print("adim 33")
	for t in TABS:
		_open_shop()
		_set_tab(t[0])
		_close_shop()
	_next_day()
	assert(phase == "hazirlik" and meat_counts["et"] == 0 and fries == 0, "yeni gün hazırlıkla başlamadı")
	print("adim 34")
	print("SELFTEST OK")
	get_tree().quit()


# ================= Ana menü, ayarlar, başarımlar, günlük ödül =================

func _overlay_panel(size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat_style(Color(0.99, 0.97, 0.93, 0.99), 26))
	_center(p, size)
	p.visible = false
	ui_root.add_child(p)
	return p


func _build_menus() -> void:
	# sağ üstte menü düğmesi
	menu_btn = _button("Menü", 28, Color(0.35, 0.3, 0.3, 0.85), _open_menu)
	menu_btn.anchor_left = 1.0
	menu_btn.anchor_right = 1.0
	menu_btn.offset_left = -170
	menu_btn.offset_right = -20
	menu_btn.offset_top = 16
	menu_btn.offset_bottom = 86
	ui_root.add_child(menu_btn)

	# başarım bildirimi kutusu
	toast_box = VBoxContainer.new()
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -320
	toast_box.offset_right = 320
	toast_box.offset_top = 110
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(toast_box)

	# eğitim şeridi ve oku
	tut_banner = PanelContainer.new()
	tut_banner.add_theme_stylebox_override("panel", _flat_style(Color(0.1, 0.1, 0.12, 0.85), 18))
	tut_banner.anchor_left = 0.5
	tut_banner.anchor_right = 0.5
	tut_banner.anchor_top = 1.0
	tut_banner.anchor_bottom = 1.0
	tut_banner.offset_left = -560
	tut_banner.offset_right = 360
	tut_banner.offset_top = -150
	tut_banner.offset_bottom = -30
	tut_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_banner.visible = false
	ui_root.add_child(tut_banner)
	tut_label = _label(30)
	tut_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	tut_banner.add_child(tut_label)
	tut_arrow = Node3D.new()
	var cone := _cyl(0.06, 0.0, 0.14, Vector3(0, 0.07, 0), _glow(Color(1, 0.85, 0.1), 2.5), tut_arrow, 16)
	cone.rotation_degrees = Vector3(0, 0, 0)
	_cyl(0.022, 0.022, 0.12, Vector3(0, 0.2, 0), _glow(Color(1, 0.85, 0.1), 2.5), tut_arrow, 12)
	tut_arrow.visible = false
	add_child(tut_arrow)

	# ana menü
	menu_panel = Control.new()
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.visible = false
	ui_root.add_child(menu_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.02, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu_panel.add_child(dim)
	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 18)
	_center(mv, Vector2(640, 860))
	menu_panel.add_child(mv)
	var title := _label(96)
	title.text = "DÖNER USTASI"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1, 0.86, 0.35))
	title.add_theme_color_override("font_outline_color", Color(0.55, 0.12, 0.05))
	title.add_theme_constant_override("outline_size", 22)
	mv.add_child(title)
	var sub := _label(34)
	sub.text = "Kendi döner dükkânını büyüt!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(sub)
	menu_play = _button("Oyna", 48, Color(0.15, 0.65, 0.3), _close_menu)
	menu_play.custom_minimum_size = Vector2(0, 120)
	mv.add_child(menu_play)
	for it in [["Nasıl Oynanır", _show_info], ["Başarımlar", _show_ach], ["Ayarlar", _show_settings]]:
		var b := _button(it[0], 34, Color(0.55, 0.35, 0.2), it[1])
		b.custom_minimum_size = Vector2(0, 90)
		mv.add_child(b)
	var ver := _label(20)
	ver.text = "Sürüm 9   ·   Modeller: Kenney (CC0), Poly Haven (CC0)"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mv.add_child(ver)

	# nasıl oynanır
	info_panel = _overlay_panel(Vector2(1300, 900))
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 12)
	info_panel.add_child(iv)
	var it_title := _label(44, true)
	it_title.text = "Nasıl Oynanır"
	iv.add_child(it_title)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	iv.add_child(sc)
	var body := _label(28, true)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.text = """1. Hazırlık: Her gün küvetler boş başlar. Dönere dokunup parmağını aşağı kaydır, et küvete düşer. Bir porsiyon 4 parça ettir.
2. Sebzeler: Kesme tahtasındaki domates, soğan ya da marula dokun, doğranıp küvete dolar.
3. Dükkânı Aç: Hazır olunca sağ alttaki düğmeye bas. Saat 09:00'da açılır, 20:00'de kapanır.
4. Sipariş: Müşterinin balonunu oku. Lavaş, ekmek ya da tabağı tahtaya sürükle; sonra eti, sebzeleri, sosları ekle.
5. Dürüm sarma: Tahtada parmağını düz bir çizgide yukarı kaydır. Ne kadar düz, o kadar bahşiş.
6. Servis: Hazırladığını müşteriye sürükle. İçecek ve patatesi de ayrıca sürükle.
7. Yanlış hazırlanan dürümü çöpe at.
8. Gün sonunda yıldız kazanır, kira ödersin. Mağazadan geliştirme, yeni menü, sos ve dekor al.
9. Özel günler: maç, belediye denetimi, elektrik kesintisi, iftar. Sabahtan duyurulur, hazırlığını ona göre yap!"""
	sc.add_child(body)
	var ic := _button("Kapat", 32, Color(0.6, 0.25, 0.2), _close_sub)
	ic.custom_minimum_size = Vector2(0, 84)
	iv.add_child(ic)

	# ayarlar
	settings_panel = _overlay_panel(Vector2(760, 620))
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 18)
	settings_panel.add_child(sv)
	var st := _label(44, true)
	st.text = "Ayarlar"
	sv.add_child(st)
	music_btn = _button("", 32, Color(0.25, 0.45, 0.8), _toggle_music)
	music_btn.custom_minimum_size = Vector2(0, 90)
	sv.add_child(music_btn)
	sfx_btn = _button("", 32, Color(0.25, 0.45, 0.8), _toggle_sfx)
	sfx_btn.custom_minimum_size = Vector2(0, 90)
	sv.add_child(sfx_btn)
	var tb := _button("Eğitimi yeniden göster", 28, Color(0.55, 0.35, 0.2), _replay_tutorial)
	tb.custom_minimum_size = Vector2(0, 80)
	sv.add_child(tb)
	var sc2 := _button("Kapat", 32, Color(0.6, 0.25, 0.2), _close_sub)
	sc2.custom_minimum_size = Vector2(0, 84)
	sv.add_child(sc2)

	# başarımlar
	ach_panel = _overlay_panel(Vector2(1200, 900))
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 12)
	ach_panel.add_child(av)
	var at := _label(44, true)
	at.text = "Başarımlar"
	av.add_child(at)
	var asc := ScrollContainer.new()
	asc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	asc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	av.add_child(asc)
	ach_list = VBoxContainer.new()
	ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list.add_theme_constant_override("separation", 10)
	asc.add_child(ach_list)
	var ac := _button("Kapat", 32, Color(0.6, 0.25, 0.2), _close_sub)
	ac.custom_minimum_size = Vector2(0, 84)
	av.add_child(ac)

	# günlük ödül
	reward_panel = _overlay_panel(Vector2(700, 560))
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 16)
	reward_panel.add_child(rv)
	var rt := _label(46, true)
	rt.text = "Günlük Ödül"
	rt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(rt)
	reward_label = _label(32, true)
	reward_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(reward_label)
	var rb := _button("Al", 40, Color(0.9, 0.55, 0.1), _claim_reward)
	rb.custom_minimum_size = Vector2(0, 110)
	rv.add_child(rb)

	# reklam (test) ekranı
	ad_panel = _overlay_panel(Vector2(900, 520))
	var adv := VBoxContainer.new()
	adv.alignment = BoxContainer.ALIGNMENT_CENTER
	ad_panel.add_child(adv)
	ad_label = _label(34, true)
	ad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	adv.add_child(ad_label)
	_apply_settings()


func _open_menu() -> void:
	if held or wrapping or cutting:
		return
	menu_open = true
	menu_panel.visible = true
	menu_play.text = "Oyna" if total_served == 0 and day == 1 else "Devam Et"
	_refresh_ui()
	_check_reward()


func _close_menu() -> void:
	menu_open = false
	menu_panel.visible = false
	_close_sub()
	_refresh_ui()
	if not tut_done and day == 1 and phase == "hazirlik" and tut_step < 0:
		_start_tutorial()


func _close_sub() -> void:
	info_panel.visible = false
	settings_panel.visible = false
	ach_panel.visible = false


func _show_info() -> void:
	_close_sub()
	info_panel.visible = true


func _show_settings() -> void:
	_close_sub()
	settings_panel.visible = true


func _show_ach() -> void:
	_close_sub()
	for c in ach_list.get_children():
		c.queue_free()
	for k in ACH:
		var a: Dictionary = ACH[k]
		var done := bool(ach_done.get(k, false))
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _flat_style(Color(1, 0.95, 0.75) if done else Color(1, 1, 1), 14))
		ach_list.add_child(row)
		var h := HBoxContainer.new()
		row.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var n := _label(30, true)
		n.text = str(a["ad"])
		v.add_child(n)
		var d := _label(22, true)
		d.text = str(a["acik"])
		d.add_theme_color_override("font_color", Color(0.4, 0.35, 0.3))
		v.add_child(d)
		var r := _label(26, true)
		r.text = ("Tamamlandı" if done else "+%d TL" % int(a["odul"]))
		r.add_theme_color_override("font_color", Color(0.2, 0.55, 0.2) if done else Color(0.75, 0.45, 0.05))
		h.add_child(r)
	ach_panel.visible = true


func _apply_settings() -> void:
	var m_on := bool(settings.get("muzik", true))
	var s_on := bool(settings.get("ses", true))
	if music:
		music.volume_db = -13.0 if m_on else -80.0
	for k in sfx:
		(sfx[k] as AudioStreamPlayer).volume_db = -4.0 if s_on else -80.0
	if sizzle:
		sizzle.volume_db = -14.0 if s_on else -80.0
	if music_btn:
		music_btn.text = "Müzik: " + ("Açık" if m_on else "Kapalı")
		sfx_btn.text = "Ses efektleri: " + ("Açık" if s_on else "Kapalı")


func _toggle_music() -> void:
	settings["muzik"] = not bool(settings.get("muzik", true))
	_apply_settings()
	_save()


func _toggle_sfx() -> void:
	settings["ses"] = not bool(settings.get("ses", true))
	_apply_settings()
	_save()


func _today() -> String:
	return Time.get_date_string_from_system()


func _check_reward() -> void:
	var today := _today()
	if reward_date == today:
		reward_panel.visible = false
		return
	var yesterday := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) - 86400)
	var streak := reward_streak + 1 if reward_date == yesterday else 1
	var amount := 100 + 50 * mini(streak - 1, 6)
	reward_label.text = "%d. gün üst üste geldin!\n+%d TL" % [streak, amount]
	reward_panel.set_meta("streak", streak)
	reward_panel.set_meta("amount", amount)
	reward_panel.visible = true


func _claim_reward() -> void:
	reward_date = _today()
	reward_streak = int(reward_panel.get_meta("streak", 1))
	var amount := int(reward_panel.get_meta("amount", 100))
	cash += amount
	reward_panel.visible = false
	_sfx("kasa")
	_toast("Günlük ödül: +%d TL" % amount)
	_check_rich()
	_refresh_ui()
	_save()


func _toast(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat_style(Color(0.15, 0.12, 0.1, 0.92), 16))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(30)
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color(1, 0.88, 0.4))
	p.add_child(l)
	toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _ach(k: String) -> void:
	if bool(ach_done.get(k, false)):
		return
	ach_done[k] = true
	var a: Dictionary = ACH[k]
	cash += int(a["odul"])
	_sfx("zil")
	_toast("Başarım: %s!  +%d TL" % [a["ad"], int(a["odul"])])
	_refresh_ui()


func _check_rich() -> void:
	if cash >= 10000:
		_ach("zengin")


# ================= Eğitim =================

func _start_tutorial() -> void:
	tut_step = 0
	tut_timer = 0.0
	_tut_show()


func _replay_tutorial() -> void:
	tut_done = false
	_close_sub()
	_toast("Eğitim, 1. gün hazırlığında ya da şimdi başlar.")
	if phase == "hazirlik":
		_start_tutorial()


func _tut_target() -> Vector3:
	match tut_step:
		0:
			return (spits["tavuk"]["node"] as Node3D).global_position + Vector3(0, 0.6, 0)
		1:
			var v: Vector3 = P_VEG["domates"]
			return Vector3(v.x, COUNTER_Y + 0.18, v.z)
		2:
			return Vector3(P_LAVAS.x, COUNTER_Y + 0.12, P_LAVAS.z)
		3:
			var m: Vector3 = MEAT_TRAY["tavuk"]
			return Vector3(m.x, COUNTER_Y + 0.12, m.z)
		4:
			var t: Vector3 = P_TRAY["domates"]
			return Vector3(t.x, COUNTER_Y + 0.12, t.z)
		5:
			return Vector3(P_BOARD.x, COUNTER_Y + 0.15, P_BOARD.z)
		7:
			for c in customers:
				if c["state"] == "bekleyen":
					return (c["node"] as Node3D).position + Vector3(0, 1.9, 0)
	return Vector3.INF


func _tut_text() -> String:
	match tut_step:
		0:
			return "Döner kes: dönere dokun ve parmağını aşağı kaydır. Bir porsiyon için 4 parça kes."
		1:
			return "Sebze doğra: kesme tahtasındaki domatese dokun."
		2:
			return "Lavaşı sürükleyip ortadaki tahtaya bırak."
		3:
			return "Et küvetinden tahtaya et sürükle."
		4:
			return "Domates küvetinden tahtaya domates sürükle."
		5:
			return "Dürümü sar: tahtada parmağını düz bir çizgide yukarı kaydır."
		6:
			return "Hazırsın! Sağ alttaki Dükkânı Aç düğmesine bas."
		7:
			return "Müşterinin balonuna bak ve hazır dürümü müşteriye sürükle."
		_:
			return "Harika! Artık kendi başınasın. Gün sonunda mağazadan dükkânını büyütmeyi unutma."


func _tut_done_check() -> bool:
	match tut_step:
		0:
			return meat_counts["tavuk"] >= PORTION or plate_mtype != ""
		1:
			return top_counts["domates"] > 0 or plate_tops.has("domates")
		2:
			return plate_base != ""
		3:
			return plate_mtype != ""
		4:
			return not plate_tops.is_empty()
		5:
			return plate_wrapped or (plate_base != "Dürüm" and plate_base != "")
		6:
			return phase == "acik"
		7:
			return served > 0
	return tut_timer > 5.0


func _tut_show() -> void:
	tut_banner.visible = true
	tut_label.text = _tut_text()


func _update_tutorial(delta: float) -> void:
	if tut_step < 0:
		tut_arrow.visible = false
		return
	tut_timer += delta
	if _tut_done_check():
		tut_step += 1
		tut_timer = 0.0
		_sfx("birak")
		if tut_step > 8:
			tut_step = -1
			tut_done = true
			tut_banner.visible = false
			tut_arrow.visible = false
			_save()
			return
		_tut_show()
	var tgt := _tut_target()
	tut_arrow.visible = tgt != Vector3.INF
	if tut_arrow.visible:
		tut_arrow.position = tgt + Vector3(0, 0.05 + 0.05 * absf(sin(tut_timer * 5.0)), 0)


# ================= Reklam (şimdilik test) =================

func _ads_supported() -> bool:
	# Gerçek AdMob eklentisi bağlanınca burası onu kullanacak. Şimdilik sadece test sürümünde deneme ekranı var.
	return Engine.has_singleton("PoingGodotAdMob") or OS.is_debug_build()


func _watch_ad() -> void:
	if ad_used or not _ads_supported():
		return
	ad_used = true
	end_ad_btn.disabled = true
	ad_panel.visible = true
	for i in range(5, 0, -1):
		ad_label.text = "TEST REKLAMI\n\nGerçek reklam, AdMob hesabı bağlanınca burada gösterilecek.\n\n%d" % i
		await get_tree().create_timer(1.0).timeout
	ad_panel.visible = false
	var bonus := earned + tips
	cash += bonus
	_sfx("kasa")
	_toast("Günün kazancı ikiye katlandı: +%d TL" % bonus)
	_check_rich()
	_show_end()
	_save()


# ================= Mağaza görselleri için ekran görüntüsü =================

func _shot(path: String) -> void:
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("ekran: ", path)


func _stage_customers(orders: Array) -> void:
	for c in customers:
		(c["node"] as Node3D).queue_free()
		(c["ui"]["panel"] as Control).queue_free()
	customers.clear()
	for i in orders.size():
		var o: Array = orders[i]
		var c := _spawn_customer()
		if c.is_empty():
			continue
		(c["node"] as Node3D).position = c["target"]
		(c["node"] as Node3D).rotation.y = PI
		c["state"] = "bekleyen"
		c["base"] = o[0]
		c["meat"] = o[1]
		c["tops"] = o[2]
		c["extras"] = o[3]
		c["drink"] = o[4]
		c["drink_done"] = o[4] == ""
		c["fries"] = false
		c["fries_done"] = true
		c["degis"] = false
		c["patience"] = c["max"] * (0.95 - i * 0.3)
		(c["ui"]["soz"] as Label).text = c["line"]
		(c["ui"]["text"] as Label).text = _order_text(c)
		_play(c, "idle")


func _set_plate(base: String, mt: String, tops: Array, ex: Array, wrapped: bool) -> void:
	plate_base = base
	plate_mtype = mt
	plate_tops.clear()
	for t in tops:
		plate_tops.append(str(t))
	plate_extras.clear()
	for e in ex:
		plate_extras.append(str(e))
	plate_wrapped = wrapped
	_rebuild_board()


func _screens() -> void:
	var dir := ProjectSettings.globalize_path("res://").path_join("../ekranlar")
	DirAccess.make_dir_recursive_absolute(dir)
	music.stop()
	tut_done = true
	day = 7
	cash = 4820
	stars_total = 16
	for k in SHOP:
		lv[k] = (SHOP[k]["fiyat"] as Array).size()
	lv["altin_tezgah"] = 0
	_apply_unlocks()
	for m in MEATS:
		meat_counts[m] = 14
	for t in TOPS:
		top_counts[t] = 12
		_refresh_top_tray(t)
	fries = 4
	_refresh_meat_tray()
	_refresh_fries()
	phase = "acik"
	time_left = DAY_LEN * 0.6
	spawn_in = 999.0
	_set_plate("Dürüm", "et", ["domates", "sogan", "marul"], ["aci_sos", "pul_biber"], false)
	_stage_customers([["Dürüm", "et", ["domates", "sogan", "marul"], ["aci_sos", "pul_biber"], "ayran"],
		["Ekmek", "tavuk", ["marul", "domates"], ["mayonez"], ""], ["İskender", "et", [], ["yogurt"], "kola"]])
	_say("Et dürüm hazırlanıyor... Sarmak için yukarı kaydır!")
	await _shot(dir.path_join("1_oyun.png"))
	time_left = DAY_LEN * 0.04
	_set_plate("Dürüm", "tavuk", ["domates", "marul"], ["ketcap"], true)
	_stage_customers([["Ekmek", "et", ["sogan"], ["sumak"], "kola"], ["Dürüm", "tavuk", ["domates", "marul"], ["ketcap"], ""]])
	_say("İftar kalabalığı! Şimdi herkes biraz fazla ödüyor.")
	await _shot(dir.path_join("2_aksam.png"))
	time_left = DAY_LEN * 0.6
	_open_shop()
	_set_tab("menu")
	await _shot(dir.path_join("3_magaza.png"))
	_close_shop()
	_set_plate("İskender", "et", [], ["yogurt"], false)
	_stage_customers([["İskender", "et", [], ["yogurt"], "ayran"]])
	_say("İskender: tabak, et döner ve yoğurt!")
	await _shot(dir.path_join("4_iskender.png"))
	for c in customers:
		(c["ui"]["panel"] as Control).visible = false
	_open_menu()
	reward_panel.visible = false
	await _shot(dir.path_join("5_menu.png"))
	get_tree().quit()
