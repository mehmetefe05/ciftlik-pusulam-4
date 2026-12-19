// Araç malzemelerinin ortak çevre yansıması (eşdikdörtgen doku, tools/yansima.py).
// Godot'nun hazır gökyüzü yansıması düz bir renk geçişi verir; gerçek arabayı gerçek gösteren
// gövdede kayan ufuk çizgisidir (gök, koyu silüet, asfalt). Bu doku onu ucuza verir.
global uniform vec4 cevre_renk;
uniform sampler2D yansima : source_color, filter_linear, repeat_enable;
uniform sampler2D yansima_bulanik : source_color, filter_linear, repeat_enable;

vec2 eslem_uv(vec3 r) {
	return vec2(atan(r.x, -r.z) * 0.15915494 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.31830989);
}

// n, v görüş uzayında. puruz 0 keskin, 1 tamamen bulanık.
vec3 cevre(vec3 n, vec3 v, mat4 inv_view, float puruz) {
	vec3 r = (inv_view * vec4(reflect(-v, n), 0.0)).xyz;
	vec2 uv = eslem_uv(normalize(r));
	vec3 k = textureLod(yansima, uv, 0.0).rgb;
	vec3 b = textureLod(yansima_bulanik, uv, 0.0).rgb;
	return mix(k, b, clamp(puruz * 1.6, 0.0, 1.0)) * cevre_renk.rgb;
}

float fresnel(vec3 n, vec3 v, float f0) {
	float c = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	float c2 = c * c;
	return f0 + (1.0 - f0) * c2 * c2 * c;
}
