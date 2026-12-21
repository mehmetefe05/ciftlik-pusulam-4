shader_type canvas_item;
// Harflerin üstünden geçen ışık şeridi. parlama_x: dünya koordinatında şeridin yeri.
uniform float parlama_x = -100000.0;
uniform float genislik = 60.0;
varying vec2 dunya;
void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec4 c = COLOR; // Godot 4: COLOR zaten doku x modulate
	float d = abs((dunya.x + dunya.y * 0.35) - parlama_x);
	float bant = 1.0 - smoothstep(0.0, genislik, d);
	c.rgb = mix(c.rgb, vec3(1.0), bant * 0.75);
	COLOR = c;
}
