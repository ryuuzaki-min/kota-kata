shader_type spatial;
render_mode unshaded, shadows_disabled;
// Rumah, pohon, mobil, tugu. CUSTOM.x = tumbuh. Warna putih di mesh diwarnai per benda.
uniform float tegak = 1.0;
uniform float malam = 0.0;
uniform vec3 cahaya = vec3(1.0);
varying flat float sinar;
varying vec3 w;
varying flat float lampu;
void vertex() {
	w = COLOR.rgb;
	lampu = UV.x;
	VERTEX *= vec3(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x * mix(0.22, 1.0, tegak), INSTANCE_CUSTOM.x);
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sinar = 0.80 + 0.20 * n.y + 0.07 * n.z - 0.06 * n.x;
}
void fragment() {
	ALBEDO = mix(w * sinar * cahaya, vec3(1.0, 0.85, 0.5), lampu * malam);
}
