shader_type spatial;
// Sabit dükkân: pişmiş ışık haritası + tek gerçek zamanlı ışığın gölgesi. Telefonu yormaz.
render_mode ambient_light_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D isik : filter_linear, repeat_disable;
uniform vec3 renk = vec3(1.0);
uniform float puruz = 0.6;
uniform float metal = 0.0;
global uniform vec3 gun_isik;
void fragment() {
	vec3 a = texture(doku, UV).rgb * renk;
	vec3 l = texture(isik, UV2).rgb;
	ALBEDO = a;
	ROUGHNESS = puruz;
	SPECULAR = 0.35;
	METALLIC = metal;
	EMISSION = a * l * l * 3.0 * gun_isik;
}
