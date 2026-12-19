extends Node
## Ortak malzemeler. Bütün binalar ve araç parçaları tek palet malzemesini paylaşır
## (az çizim çağrısı). Araç boyası tek shader'dır, renk ve kir araç başına ayarlanır.

var palet: StandardMaterial3D
var gurultu: NoiseTexture2D
var boya_shader: Shader
var asfalt: StandardMaterial3D
var cim: StandardMaterial3D
var toprak: StandardMaterial3D
var kaldirim: StandardMaterial3D
var golge: StandardMaterial3D
var cizgi: StandardMaterial3D
var _boya_onbellek := {}


func _ready() -> void:
	gurultu = NoiseTexture2D.new()
	gurultu.width = 256
	gurultu.height = 256
	gurultu.seamless = true
	gurultu.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	fn.fractal_octaves = 4
	gurultu.noise = fn

	palet = StandardMaterial3D.new()
	palet.albedo_texture = load("res://tex/palet.png")
	palet.orm_texture = load("res://tex/palet_orm.png")
	palet.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	palet.roughness = 1.0
	palet.metallic = 1.0
	palet.metallic_texture = palet.orm_texture
	palet.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	palet.roughness_texture = palet.orm_texture
	palet.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	palet.metallic_specular = 0.5

	boya_shader = load("res://shader/boya.gdshader")

	asfalt = _dokulu("res://tex/asfalt.png", 0.12, Color(0.78, 0.78, 0.8))
	asfalt.roughness = 0.88
	cim = _dokulu("res://tex/cim.png", 0.08, Color(0.8, 0.86, 0.72))
	cim.roughness = 0.95
	toprak = _dokulu("res://tex/toprak.png", 0.16, Color(0.95, 0.93, 0.9))
	toprak.roughness = 0.95
	kaldirim = _dokulu("res://tex/kaldirim.png", 0.4, Color(0.86, 0.84, 0.8))
	kaldirim.roughness = 0.9

	cizgi = StandardMaterial3D.new()
	cizgi.albedo_color = Color(0.93, 0.92, 0.88)
	cizgi.roughness = 0.75

	golge = StandardMaterial3D.new()
	golge.albedo_texture = _golge_dokusu()
	golge.albedo_color = Color(0, 0, 0, 0.55)
	golge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	golge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	golge.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	golge.render_priority = -1


func _dokulu(yol: String, olcek: float, renk: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(yol)
	m.albedo_color = renk
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3(olcek, olcek, olcek)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _golge_dokusu() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.85))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Bir araç için boya malzemesi (aynı renk ve kir için önbellekten paylaşılır).
func boya(renk: Color, kir := 0.0, pas := 0.0, parlaklik := 0.8) -> ShaderMaterial:
	var anahtar := "%s|%.2f|%.2f|%.2f" % [renk.to_html(false), kir, pas, parlaklik]
	if _boya_onbellek.has(anahtar):
		return _boya_onbellek[anahtar]
	var m := ShaderMaterial.new()
	m.shader = boya_shader
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("kir", kir)
	m.set_shader_parameter("pas", pas)
	m.set_shader_parameter("parlaklik", parlaklik)
	m.set_shader_parameter("gurultu", gurultu)
	_boya_onbellek[anahtar] = m
	return m
