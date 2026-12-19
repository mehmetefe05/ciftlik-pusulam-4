class_name Ortam
extends Node3D
## Gökyüzü, güneş ve sis. Güneşin açısı ve rengi oyun saatine göre değişir
## (sabah parlak, akşam turuncu). Grafik kalitesine göre gölgeler ayarlanır.

var gunes: DirectionalLight3D
var cevre: WorldEnvironment
var gok: ProceduralSkyMaterial
var _saat := -1.0


func _ready() -> void:
	gok = ProceduralSkyMaterial.new()
	gok.sky_top_color = Color(0.33, 0.55, 0.85)
	gok.sky_horizon_color = Color(0.66, 0.78, 0.9)
	gok.ground_horizon_color = Color(0.72, 0.8, 0.86)
	gok.ground_bottom_color = Color(0.35, 0.38, 0.33)
	gok.sun_angle_max = 25.0
	gok.sky_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = gok
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_energy = 0.95
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.76, 0.88)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.45
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	cevre = WorldEnvironment.new()
	cevre.environment = env
	add_child(cevre)

	gunes = DirectionalLight3D.new()
	gunes.light_energy = 1.25
	gunes.shadow_enabled = true
	gunes.shadow_bias = 0.04
	gunes.shadow_normal_bias = 1.2
	gunes.shadow_blur = 1.2
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	gunes.directional_shadow_split_1 = 0.25
	gunes.directional_shadow_fade_start = 0.8
	add_child(gunes)
	kalite_uygula()
	saat_ayarla(9.0)


func kalite_uygula() -> void:
	match Ayar.kalite:
		0:
			gunes.shadow_enabled = false
			gunes.directional_shadow_max_distance = 30.0
			cevre.environment.fog_density = 0.0024
		1:
			gunes.shadow_enabled = true
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			gunes.directional_shadow_max_distance = 28.0
			cevre.environment.fog_density = 0.0019
		_:
			gunes.shadow_enabled = true
			gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			gunes.directional_shadow_max_distance = 80.0
			cevre.environment.fog_density = 0.0016


## saat: 6.0 .. 21.0 arası. Gün içinde birkaç dakikada bir çağrılması yeterli.
func saat_ayarla(saat: float) -> void:
	if absf(saat - _saat) < 0.05:
		return
	_saat = saat
	var t := clampf((saat - 6.0) / 14.0, 0.0, 1.0)  # 0 sabah 6, 1 akşam 20
	var yukseklik := sin(t * PI) * 58.0 + 8.0
	var yon := lerpf(-70.0, 250.0, t) * 0.5 + 40.0
	gunes.rotation_degrees = Vector3(-yukseklik, yon, 0)
	var aksam := clampf((saat - 16.5) / 3.5, 0.0, 1.0)
	var sabah := clampf((8.5 - saat) / 2.5, 0.0, 1.0)
	var sicak := maxf(aksam, sabah * 0.6)
	gunes.light_color = Color(1.0, 0.97, 0.9).lerp(Color(1.0, 0.62, 0.36), sicak)
	gunes.light_energy = lerpf(1.25, 0.95, sicak)
	gok.sky_horizon_color = Color(0.66, 0.78, 0.9).lerp(Color(0.95, 0.68, 0.5), aksam)
	gok.sky_top_color = Color(0.33, 0.55, 0.85).lerp(Color(0.3, 0.38, 0.62), aksam)
	cevre.environment.fog_light_color = Color(0.66, 0.76, 0.88).lerp(Color(0.92, 0.7, 0.55), aksam)
	# araç boyası ve camındaki çevre yansımasının rengi (akşam turuncuya döner, biraz kararır)
	var yr := Color(1, 1, 1).lerp(Color(1.0, 0.72, 0.55), aksam) * lerpf(1.0, 0.8, sicak)
	RenderingServer.global_shader_parameter_set("cevre_renk", yr)
