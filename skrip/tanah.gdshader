shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec2 denah = vec2(2.0);
uniform float sisi = 15.0;
uniform float peta[25];
uniform float malam = 0.0;
uniform vec3 cahaya = vec3(1.0);
varying vec3 p;
varying flat float atas;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; atas = NORMAL.y; }
vec3 rona(vec2 d) {
	d = clamp(d, vec2(0.0), denah - 1.0);
	float t = peta[int(d.y * denah.x + d.x)];
	if (t < -0.5) return vec3(0.60, 0.74, 0.45); // taman di tepi danau
	if (t < 0.5) return vec3(0.56, 0.72, 0.42);
	if (t < 1.5) return vec3(0.80, 0.69, 0.45);
	if (t < 2.5) return vec3(0.55, 0.67, 0.58);
	return vec3(0.50, 0.60, 0.68);
}
void fragment() {
	vec2 q = p.xz / sisi;
	vec3 c = rona(floor(q));
	// Baur lembut di batas distrik.
	vec2 f = fract(q);
	vec2 dekat = min(f, 1.0 - f) * sisi;
	vec2 sel = floor(p.xz);
	c *= mod(sel.x + sel.y, 2.0) > 0.5 ? 1.0 : 0.965;
	bool dalam = q.x > 0.0 && q.y > 0.0 && q.x < denah.x && q.y < denah.y;
	if (dalam && min(dekat.x, dekat.y) < 0.16) c = mix(c, vec3(0.93, 0.89, 0.78), 0.55);
	if (dalam && peta[int(floor(q.y) * denah.x + floor(q.x))] < -0.5) {
		vec2 o = (f - 0.5) * sisi;
		float s = atan(o.y, o.x);
		float tepi = length(o) - 5.2 - 0.35 * sin(s * 3.0 + floor(q.x) * 2.0) - 0.25 * sin(s * 5.0 + floor(q.y));
		if (tepi < 0.45) c = vec3(0.91, 0.82, 0.62);
		if (tepi < 0.0) {
			c = mix(vec3(0.25, 0.62, 0.66), vec3(0.16, 0.48, 0.56), clamp(-tepi * 0.4, 0.0, 1.0));
			c += 0.05 * step(0.88, sin(p.x * 1.6 + TIME * 0.8) * sin(p.z * 2.1 - TIME * 0.6));
			c = mix(c, vec3(0.93, 0.96, 0.92), smoothstep(0.1, 0.0, abs(tepi + 0.25 + 0.1 * sin(TIME + s * 4.0))) * 0.6);
		}
	}
	// Jalan lingkar.
	vec2 L = denah * sisi;
	vec2 keluar = max(-p.xz, p.xz - L);
	float r = max(keluar.x, keluar.y);
	if (r > 0.7 && r < 2.7) {
		c = vec3(0.30, 0.31, 0.34);
		float jalur = keluar.x > keluar.y ? p.z : p.x;
		if (abs(r - 1.7) < 0.05 && fract(jalur * 0.5) < 0.5) c = vec3(0.92, 0.86, 0.66);
	} else if (r > 3.4) c = vec3(0.91, 0.82, 0.62);
	if (atas < 0.5) c = vec3(0.62, 0.50, 0.36);
	// Bayangan awan.
	float a = sin(p.x * 0.13 + TIME * 0.16) + sin(p.z * 0.17 - TIME * 0.11) + sin((p.x + p.z) * 0.09 + TIME * 0.07);
	c *= 1.0 - 0.10 * smoothstep(0.9, 1.7, a) * (1.0 - malam);
	ALBEDO = c * cahaya;
}
