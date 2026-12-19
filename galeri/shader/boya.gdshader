// Bütün araçların ortak boya shader'ı: renk, parlaklık, kir ve pas tek malzemede.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;

uniform vec3 renk : source_color = vec3(0.75, 0.08, 0.08);
uniform float parlaklik : hint_range(0.0, 1.0) = 0.8;
uniform float metal : hint_range(0.0, 1.0) = 0.35;
uniform float kir : hint_range(0.0, 1.0) = 0.0;
uniform float pas : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 yerel;
varying vec3 yerel_n;

void vertex() {
	yerel = VERTEX;
	yerel_n = NORMAL;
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
	vec3 c = renk;
	c = mix(c, vec3(0.42, 0.35, 0.26), km * 0.85);
	c = mix(c, vec3(0.42, 0.22, 0.12), pm);
	// hafif yüzey dalgası (gerçek boya hissi)
	ALBEDO = c * (0.96 + n2 * 0.06);
	float rg = mix(0.08 + (1.0 - parlaklik) * 0.55, 0.92, max(km, pm));
	ROUGHNESS = rg;
	METALLIC = mix(metal, 0.0, max(km, pm));
	SPECULAR = 0.65;
	// vernik parıltısı: bakış açısına göre kenarlarda biraz daha açık
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.10, 0.12, 0.15) * fr * parlaklik * (1.0 - km);
}
