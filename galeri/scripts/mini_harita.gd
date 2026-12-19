class_name MiniHarita
extends Control
## Köşedeki yuvarlak mini harita. Kasabanın haritası açılışta bir kez dokuya çizilir;
## sonra her karede yalnızca bu doku döndürülüp kaydırılarak gösterilir (tek çizim çağrısı).
## Önemli yerlerin işaretleri dik durur, oyuncu oku hep yukarı bakar.

const DOKU := 1024
const ALAN := 640.0          # dokunun kapsadığı kenar (m), merkez (0,0)

var kasaba: Kasaba
var arac: AracSurus
var olcek := 0.55            # ekranda piksel / metre
var _yerler: Array = []      # [konum, renk, harf]
var _zaman := 0.0
var _gorsel: ColorRect
var _sm: ShaderMaterial

const SHADER := """
shader_type canvas_item;
uniform sampler2D harita : filter_linear, repeat_disable;
uniform vec2 merkez = vec2(0.5);
uniform float aci = 0.0;
uniform float kapsam = 0.25;
void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p);
	if (d > 0.5) { discard; }
	float c = cos(aci), s = sin(aci);
	vec2 r = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	vec2 uv = merkez + r * kapsam;
	vec4 renk = vec4(0.86, 0.9, 0.8, 1.0);
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		vec4 h = texture(harita, uv);
		renk.rgb = mix(renk.rgb, h.rgb, h.a);
	}
	float kenar = smoothstep(0.47, 0.475, d);
	renk.rgb = mix(renk.rgb, vec3(0.1, 0.13, 0.18), kenar);
	renk.a = 0.94;
	COLOR = renk;
}
"""


func _ready() -> void:
	custom_minimum_size = Vector2(300, 300)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func hazirla(k: Kasaba, a: AracSurus) -> void:
	kasaba = k
	arac = a
	var yr: Dictionary = k.veri["yerler"]
	_yer_ekle(yr, "galeri1", Color("f2b632"), "G", "merkez")
	_yer_ekle(yr, "benzinlik", Color("d6453d"), "B", "merkez")
	_yer_ekle(yr, "yedek_parca", Color("4b7bd1"), "P", "merkez")
	_yer_ekle(yr, "oto_pazari", Color("2f9e5b"), "₺", "merkez")
	if yr.has("ev1"):
		_yerler.append([Vector2(yr["ev1"]["bolge"][0], yr["ev1"]["bolge"][1]), Color("b46bd6"), "E"])
	# haritayı bir kez dokuya çiz
	var vp := SubViewport.new()
	vp.size = Vector2i(DOKU, DOKU)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cizim := _HaritaCizim.new()
	cizim.veri = k.veri
	cizim.size = Vector2(DOKU, DOKU)
	vp.add_child(cizim)
	_sm = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	_sm.shader = sh
	_sm.set_shader_parameter("harita", vp.get_texture())
	_gorsel = ColorRect.new()
	_gorsel.material = _sm
	_gorsel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gorsel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gorsel.show_behind_parent = true
	add_child(_gorsel)


func _yer_ekle(yr: Dictionary, ad: String, renk: Color, harf: String, alan: String) -> void:
	if yr.has(ad):
		var m: Array = yr[ad][alan]
		_yerler.append([Vector2(m[0], m[1]), renk, harf])


func _process(dt: float) -> void:
	if arac == null or _sm == null:
		return
	var p := Vector2(arac.global_position.x, arac.global_position.z)
	_sm.set_shader_parameter("merkez", p / ALAN + Vector2(0.5, 0.5))
	_sm.set_shader_parameter("aci", -arac.yon)
	_sm.set_shader_parameter("kapsam", size.x / olcek / ALAN)
	_zaman += dt
	if _zaman > 0.1:  # işaretler saniyede 10 kez yeterli
		_zaman = 0.0
		queue_redraw()


func _draw() -> void:
	if arac == null:
		return
	var r := size.x / 2
	var c := Vector2(r, r)
	var p := Vector2(arac.global_position.x, arac.global_position.z)
	var tf := Transform2D(arac.yon, Vector2.ZERO)
	var f := Arayuz.font()
	for y in _yerler:
		var q: Vector2 = c + tf * ((y[0] - p) * olcek)
		var d := q - c
		if d.length() > r - 18:
			q = c + d.normalized() * (r - 18)
		draw_circle(q, 16, y[1])
		draw_string(f, q + Vector2(-8, 9), y[2], HORIZONTAL_ALIGNMENT_CENTER, 16, 22, Color.WHITE)
	var ok := PackedVector2Array([c + Vector2(0, -16), c + Vector2(11, 12), c + Vector2(0, 6), c + Vector2(-11, 12)])
	draw_colored_polygon(ok, Color("e5483b"))
	var kuzey: Vector2 = c + tf * Vector2(0, -(r - 22))
	draw_string(f, kuzey + Vector2(-8, 8), "K", HORIZONTAL_ALIGNMENT_CENTER, 16, 20, Color(0.1, 0.13, 0.18))


## Haritanın tamamını (yollar, binalar, meydan) bir kez çizen iç düğüm.
class _HaritaCizim:
	extends Control
	var veri: Dictionary

	func _w(v: Vector2) -> Vector2:
		return (v / ALAN + Vector2(0.5, 0.5)) * size

	func _draw() -> void:
		var o := size.x / ALAN
		for b: Dictionary in veri["binalar"]:
			var bp := Vector2(b["p"][0], b["p"][1])
			var s := Vector2(b["s"][0], b["s"][1]) * 0.5
			var br := Transform2D(-float(b["r"]), bp)
			draw_colored_polygon(PackedVector2Array([_w(br * Vector2(-s.x, -s.y)), _w(br * Vector2(s.x, -s.y)),
				_w(br * Vector2(s.x, s.y)), _w(br * Vector2(-s.x, s.y))]), Color(0.72, 0.66, 0.58))
		for y: Dictionary in veri["yollar"]:
			var pts := PackedVector2Array()
			for n in y["n"]:
				pts.append(_w(Vector2(n[0], n[1])))
			draw_polyline(pts, Color(0.45, 0.47, 0.5), maxf(3.0, float(y["w"]) * o), true)
		draw_circle(_w(Vector2.ZERO), 17.0 * o, Color(0.45, 0.47, 0.5))
		draw_circle(_w(Vector2.ZERO), 9.0 * o, Color(0.6, 0.74, 0.5))
