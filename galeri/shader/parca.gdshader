// Araç parçaları (palet dokusu): krom, plastik, far, stop, lastik, jant, iç mekân.
// Palet her renk için ayrı bir kare; ORM dokusunda G pürüzlülük, B metaliklik.
// Krom ve parlak parçalar çevre dokusunu yansıtır; köşe rengi fırınlanmış ortam gölgesidir.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#include "res://shader/yansima.gdshaderinc"

uniform sampler2D palet : source_color, filter_nearest;
uniform sampler2D palet_orm : filter_nearest;

varying float ao;

void vertex() {
	ao = COLOR.r;
}

void fragment() {
	vec3 c = texture(palet, UV).rgb;
	vec3 orm = texture(palet_orm, UV).rgb;
	float rg = orm.g;
	float mt = orm.b;
	float a = clamp(ao, 0.0, 1.0);
	float golge = a * a * (3.0 - 2.0 * a);
	ALBEDO = c * (1.0 - mt * 0.85) * mix(0.2, 1.0, golge);
	ROUGHNESS = rg;
	METALLIC = 0.0;
	SPECULAR = 0.4;
	float p = 1.0 - rg;
	vec3 e = cevre(NORMAL, VIEW, INV_VIEW_MATRIX, rg);
	// metal: yansıma kendi renginde; plastik ve cam: Fresnel'li beyaz yansıma
	vec3 metal_y = e * c * mt * (0.35 + 0.65 * p);
	vec3 dielektrik = e * fresnel(NORMAL, VIEW, 0.04) * p * p * (1.0 - mt);
	EMISSION = (metal_y + dielektrik) * golge;
}
