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
var cam: ShaderMaterial
var arac_parca: ShaderMaterial
var yansima: Texture2D
var yansima_bulanik: Texture2D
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
	yansima = load("res://tex/yansima.png")
	yansima_bulanik = load("res://tex/yansima_bulanik.png")
	# araç parçaları: palet dokusu + çevre yansıması + fırınlanmış gölgelenme
	arac_parca = ShaderMaterial.new()
	arac_parca.shader = load("res://shader/parca.gdshader")
	arac_parca.set_shader_parameter("palet", palet.albedo_texture)
	arac_parca.set_shader_parameter("palet_orm", palet.orm_texture)
	_yansima_ver(arac_parca)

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

	# araç camı: koyu, yarı saydam; yandan bakınca gökyüzünü yansıtır
	cam = ShaderMaterial.new()
	cam.shader = load("res://shader/cam.gdshader")
	_yansima_ver(cam)

	golge = StandardMaterial3D.new()
	golge.albedo_texture = _golge_dokusu()
	golge.albedo_color = Color(0, 0, 0, 0.55)
	golge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	golge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	golge.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	golge.render_priority = -1


func _yansima_ver(m: ShaderMaterial) -> void:
	m.set_shader_parameter("yansima", yansima)
	m.set_shader_parameter("yansima_bulanik", yansima_bulanik)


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
	_yansima_ver(m)
	_boya_onbellek[anahtar] = m
	return m


## Galeri modelinin (tools/galeri.py) dokulu malzemeleri. Ada göre bir kez kurulur.
var _galeri := {}


func galeri_malzeme(ad: String) -> Material:
	if ad.begins_with("Palet"):
		return palet
	for k in _galeri:
		if ad.begins_with(k):
			return _galeri[k]
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var anahtar := ad
	match ad.substr(0, ad.find(".") if ad.find(".") > 0 else ad.length()):
		"G_Cakil":
			_doku(m, "res://tex/g_cakil.jpg", "res://tex/g_cakil_nor.jpg", 0.4, 0.95)
			m.albedo_color = Color(0.92, 0.9, 0.86)
		"G_Beton":
			_doku(m, "res://tex/g_beton.jpg", "res://tex/g_beton_nor.jpg", 1.0, 0.9)
			m.albedo_color = Color(0.82, 0.81, 0.78)
		"G_Oluklu":
			_doku(m, "res://tex/g_oluklu.jpg", "res://tex/g_oluklu_nor.png", 0.0, 0.55)
			m.uv1_scale = Vector3(0.9, -0.36, 1)
			m.albedo_color = Color(0.93, 0.92, 0.89)
			m.metallic = 0.35
		"G_OlukluMavi":
			_doku(m, "res://tex/g_oluklu.jpg", "res://tex/g_oluklu_nor.png", 0.0, 0.5)
			m.uv1_scale = Vector3(1.6, -0.36, 1)
			m.albedo_color = Color(0.2, 0.4, 0.62)
			m.metallic = 0.35
		"G_Siva":
			_doku(m, "res://tex/g_siva.jpg", "res://tex/g_siva_nor.jpg", 1.0, 0.92)
			m.albedo_color = Color(0.96, 0.93, 0.86)
		"G_Karo":
			_doku(m, "res://tex/ph/karo_diff.jpg", "res://tex/ph/karo_nor.jpg", 0.5, 0.55)
		"G_AhsapKoyu":
			_doku(m, "res://tex/ph/ahsap_diff.jpg", "res://tex/ph/ahsap_nor.jpg", 1.0, 0.6)
			m.albedo_color = Color(0.5, 0.38, 0.3)
		"G_Ahsap":
			_doku(m, "res://tex/ph/ahsap_diff.jpg", "res://tex/ph/ahsap_nor.jpg", 1.0, 0.45)
		"G_Mermer":
			_doku(m, "res://tex/ph/mermer_diff.jpg", "", 1.0, 0.25)
		"G_Deri":
			_doku(m, "res://tex/g_deri.jpg", "res://tex/g_deri_nor.jpg", 2.0, 0.42)
			m.albedo_color = Color(0.13, 0.12, 0.12)
		"G_Kumas":
			_doku(m, "", "res://tex/ph/kumas_nor.jpg", 1.0, 0.95)
			m.albedo_color = Color(0.22, 0.32, 0.5)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"G_Tugla":
			_doku(m, "res://tex/g_tugla.jpg", "res://tex/g_tugla_nor.jpg", 1.6, 0.9)
		"G_Tabela":
			_doku(m, "res://tex/g_tabela.png", "", 1.0, 0.4)
			m.emission_enabled = true
			m.emission_texture = m.albedo_texture
			m.emission_energy_multiplier = 0.25
		"G_Atlas":
			_doku(m, "res://tex/g_ofis_atlas.png", "", 1.0, 0.6)
		"G_Cam":
			m.albedo_color = Color(0.55, 0.68, 0.75, 0.28)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
			m.metallic = 0.6
			m.metallic_specular = 0.9
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"G_Isik":
			m.albedo_color = Color(1, 0.97, 0.88)
			m.emission_enabled = true
			m.emission = Color(1, 0.96, 0.86)
			m.emission_energy_multiplier = 1.4
		"G_Tel":
			_doku(m, "res://tex/g_tel.png", "", 1.0, 0.4)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
			m.metallic = 0.7
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			return palet
	anahtar = ad.substr(0, ad.find(".") if ad.find(".") > 0 else ad.length())
	_galeri[anahtar] = m
	return m


func _doku(m: StandardMaterial3D, renk: String, normal: String, olcek: float, puruz: float) -> void:
	if renk != "":
		m.albedo_texture = load(renk)
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = load(normal)
		m.normal_scale = 1.0
	m.roughness = puruz
	m.uv1_scale = Vector3(olcek, olcek, olcek)
