shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 ukuran = vec2(30.0);
uniform vec3 warna = vec3(0.12, 0.44, 0.47);
uniform vec3 langit = vec3(0.6, 0.8, 0.8);
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 k = max(vec2(-4.6) - p.xz, p.xz - ukuran - 4.6);
	float r = length(max(k, 0.0));
	float g = sin(p.x * 0.8 + TIME * 0.7 + sin(p.z * 0.5 + TIME * 0.3)) * sin(p.z * 0.9 - TIME * 0.5);
	vec3 c = warna + 0.025 * step(0.86, g);
	c = mix(c, warna * 1.35 + 0.05, smoothstep(5.0, 0.0, r) * 0.6);
	float buih = r - 0.7 - 0.28 * sin(TIME * 0.8 + p.x * 0.6 + p.z * 0.6);
	c = mix(c, vec3(0.93, 0.96, 0.92), smoothstep(0.16, 0.0, abs(buih)) * 0.55);
	ALBEDO = mix(c, langit, smoothstep(45.0, 170.0, r));
}
