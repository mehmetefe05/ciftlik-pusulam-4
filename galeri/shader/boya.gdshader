// Bütün araçların ortak boya shader'ı: renk, metalik pul, vernik yansıması, kir ve pas tek malzemede.
// Köşe rengi (COLOR.r) Blender'da fırınlanmış ortam gölgesidir (tools/arac.py ao_firinla).
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

#include "res://shader/yansima.gdshaderinc"

uniform vec3 renk : source_color = vec3(0.75, 0.08, 0.08);
uniform float parlaklik : hint_range(0.0, 1.0) = 0.8;
uniform float metal : hint_range(0.0, 1.0) = 0.35;
uniform float kir : hint_range(0.0, 1.0) = 0.0;
uniform float pas : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 yerel;
varying vec3 yerel_n;
varying float ao;

void vertex() {
	yerel = VERTEX;
	yerel_n = NORMAL;
	ao = COLOR.r;
}

void fragment() {
	vec3 an = abs(yerel_n);
	an /= (an.x + an.y + an.z);
	float n1 = texture(gurultu, yerel.xz * 0.45).r * an.y + texture(gurultu, yerel.zy * 0.45).r * an.x + texture(gurultu, yerel.xy * 0.45).r * an.z;
	float n2 = texture(gurultu, yerel.xz * 1.7 + 0.3).g * an.y + texture(gurultu, yerel.zy * 1.7 + 0.3).g * an.x + texture(gurultu, yerel.xy * 1.7 + 0.3).g * an.z;
	// kir: alt kısımlarda ve tekerlek çevresinde yoğun
	float alt = clamp(1.0 - (yerel.y - 0.12) / 0.75, 0.0, 1.0);
	float km = clamp(kir * 1.6 * (alt * 0.9 + n1 * 0.55) - (1.0 - kir) * 0.45 + (n2 - 0.5) * 0.35, 0.0, 1.0);
	float pm = clamp(pas * 2.0 * (n2 * 0.8 + alt * 0.5) - 0.7, 0.0, 1.0);
	float mat = max(km, pm);
	float a = clamp(ao, 0.0, 1.0);
	float golge = a * a * (3.0 - 2.0 * a);
	vec3 c = renk;
	c = mix(c, vec3(0.42, 0.35, 0.26), km * 0.85);
	c = mix(c, vec3(0.42, 0.22, 0.12), pm);
	// metalik boyada pigmentin bir kısmı yansımaya gider, gövde biraz koyu görünür
	float m = metal * (1.0 - mat);
	ALBEDO = c * (0.96 + n2 * 0.06) * (1.0 - m * 0.35) * (1.0 - parlaklik * 0.12) * mix(0.25, 1.0, golge);
	ROUGHNESS = mix(0.06 + (1.0 - parlaklik) * 0.5, 0.92, mat);
	METALLIC = 0.0;
	SPECULAR = 0.35 * (1.0 - mat * 0.8);
	// vernik: keskin çevre yansıması, Fresnel ile kenarlarda güçlü (gerçek araba boyasının görüntüsü)
	float parlak = parlaklik * (1.0 - mat);
	float f = fresnel(NORMAL, VIEW, 0.16);
	vec3 keskin = cevre(NORMAL, VIEW, INV_VIEW_MATRIX, 1.0 - parlak);
	// metalik pul: boya renginde geniş, yumuşak yansıma
	vec3 genis = cevre(NORMAL, VIEW, INV_VIEW_MATRIX, 1.0) * c * m * 0.55;
	EMISSION = (keskin * f * mix(0.25, 1.4, parlak) + genis) * golge;
}
