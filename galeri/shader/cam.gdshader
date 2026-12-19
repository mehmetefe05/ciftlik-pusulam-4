// Araç camı: koyu, yarı saydam; dik bakınca içerisi görünür, yandan bakınca gökyüzünü yansıtır.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_opaque;

#include "res://shader/yansima.gdshaderinc"

uniform vec3 renk : source_color = vec3(0.08, 0.1, 0.12);

void fragment() {
	float f = fresnel(NORMAL, VIEW, 0.06);
	ALBEDO = renk;
	ROUGHNESS = 0.05;
	METALLIC = 0.0;
	SPECULAR = 0.5;
	EMISSION = cevre(NORMAL, VIEW, INV_VIEW_MATRIX, 0.0) * mix(0.1, 1.0, f);
	ALPHA = mix(0.55, 0.97, f);
}
