class_name PC
extends RefCounted
## PC (Windows) sürümü: pencere / tam ekran ve arayüz boyutu ayarları.
## Yalnızca Windows dışa aktarımında ("pc_surum" özelliği) ya da PC_DENE ortam değişkeniyle açılır;
## telefon ve tablette hiçbir şeyi değiştirmez.

const DOSYA := "user://pc_ayar.cfg"
const OLCEK := [1.0, 1.15, 0.85]
static var OLCEK_AD := ["Normal", "Büyük", "Küçük"]
const PENCERE := Vector2i(1600, 900)

static var _aktif := -1
static var _yuklendi := false
static var tam_ekran := true
static var olcek := 0


static func aktif() -> bool:
	if _aktif < 0:
		_aktif = 1 if (OS.has_feature("pc_surum") or OS.get_environment("PC_DENE") != "") else 0
	return _aktif == 1


## Otomatik test ve ekran görüntüsü çalışırken pencereye dokunma
static func _test() -> bool:
	var a := OS.get_cmdline_user_args()
	return "selftest" in a or "ekran" in a or "kus" in a or "portre" in a or "pc" in a


static func yukle() -> void:
	if _yuklendi:
		return
	_yuklendi = true
	var c := ConfigFile.new()
	if not _test() and c.load(DOSYA) == OK:
		tam_ekran = bool(c.get_value("ekran", "tam", true))
		olcek = clampi(int(c.get_value("ekran", "olcek", 0)), 0, OLCEK.size() - 1)


static func kaydet() -> void:
	if _test():
		return
	var c := ConfigFile.new()
	c.set_value("ekran", "tam", tam_ekran)
	c.set_value("ekran", "olcek", olcek)
	c.save(DOSYA)


## Oyun açılırken bir kez: kayıtlı ayarları uygular
static func basla(w: Window) -> void:
	if not aktif():
		return
	yukle()
	if not _test():
		DisplayServer.window_set_min_size(Vector2i(1024, 600))
	uygula(w)


static func uygula(w: Window) -> void:
	if not aktif():
		return
	w.content_scale_factor = OLCEK[olcek]
	if _test():
		return
	var m := DisplayServer.window_get_mode()
	var tam := m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if tam_ekran and not tam:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not tam_ekran and tam:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var e := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var b := Vector2i(mini(PENCERE.x, int(e.size.x * .92)), mini(PENCERE.y, int(e.size.y * .92)))
		DisplayServer.window_set_size(b)
		DisplayServer.window_set_position(e.position + (e.size - b) / 2)


static func tam_ekran_degistir(w: Window) -> void:
	tam_ekran = not tam_ekran
	kaydet()
	uygula(w)


static func olcek_degistir(w: Window) -> void:
	olcek = (olcek + 1) % OLCEK.size()
	kaydet()
	uygula(w)
