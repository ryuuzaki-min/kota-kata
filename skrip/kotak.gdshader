shader_type spatial;
render_mode unshaded, shadows_disabled;
// Satu kotak huruf yang bisa tumbuh jadi gedung.
// CUSTOM: huruf (0-26), nomor, keadaan (1 kata, 2 kursor, 4 jadi, 8 lingkar, 16 salah), tumbuh 0-1.
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform float tegak = 1.0;
uniform float malam = 0.0;
uniform vec3 cahaya = vec3(1.0);
varying flat vec4 isi;
varying flat vec3 warna;
varying vec3 lokal;
varying flat float atap;
varying flat float sinar;
varying flat float acak;
varying float tinggi;
void vertex() {
	isi = INSTANCE_CUSTOM;
	warna = COLOR.rgb;
	atap = NORMAL.y;
	tinggi = 0.14 + isi.w * COLOR.a * mix(0.05, 1.0, tegak);
	if (mod(isi.z, 4.0) >= 1.0) tinggi += 0.10;
	VERTEX.y *= tinggi;
	lokal = VERTEX;
	sinar = NORMAL.z > 0.5 ? 0.86 : (NORMAL.x > 0.5 ? 0.70 : 0.78);
	vec3 p = MODEL_MATRIX[3].xyz;
	acak = fract(sin(dot(p.xz, vec2(12.98, 78.23))) * 43758.5);
}
float huruf(float k, vec2 uv) {
	float lod = log2(max(length(fwidth(uv)) * 90.0, 1.0));
	vec2 u = clamp(uv, 0.03, 0.97);
	float a = textureLod(atlas, (vec2(mod(k, 8.0), floor(k / 8.0)) + u) / vec2(8.0, 5.0), min(lod, 3.0)).a;
	return a * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
}
void fragment() {
	float z = floor(isi.z + 0.5);
	bool kursor = mod(floor(z / 2.0), 2.0) > 0.5;
	bool kata = mod(z, 2.0) > 0.5;
	bool jadi = mod(floor(z / 4.0), 2.0) > 0.5;
	bool lingkar = mod(floor(z / 8.0), 2.0) > 0.5;
	bool salah = mod(floor(z / 16.0), 2.0) > 0.5;
	vec3 c;
	if (atap > 0.5) {
		vec2 uv = lokal.xz / 0.94 + 0.5;
		vec3 dasar = vec3(0.965, 0.937, 0.863);
		if (jadi) dasar = mix(warna, vec3(1.0, 0.96, 0.88), 0.62);
		if (kata) dasar = vec3(1.0, 0.86, 0.47);
		if (kursor) dasar = vec3(0.98, 0.66, 0.24);
		if (salah) dasar = vec3(0.96, 0.62, 0.53);
		c = dasar;
		vec2 t = abs(uv - 0.5);
		float tepi = smoothstep(0.44, 0.47, max(t.x, t.y));
		c = mix(c, dasar * 0.84, tepi);
		vec3 tinta = vec3(0.137, 0.125, 0.11);
		if (lingkar) {
			float r = length(uv - 0.5);
			float w = fwidth(r);
			float cincin = smoothstep(0.035 + w, 0.035, abs(r - 0.40));
			c = mix(c, vec3(0.85, 0.26, 0.17), cincin * 0.85);
		}
		float h = floor(isi.x + 0.5);
		if (h > 0.5) c = mix(c, tinta, huruf(h - 1.0, (uv - vec2(0.5, 0.52)) / 0.98 + 0.5));
		float n = floor(isi.y + 0.5);
		if (n > 0.5 && !jadi) {
			float digit = n >= 100.0 ? 3.0 : (n >= 10.0 ? 2.0 : 1.0);
			vec2 q = (uv - vec2(0.05, 0.03)) / vec2(0.19, 0.34);
			if (q.x > 0.0 && q.x < digit && q.y > 0.0 && q.y < 1.0) {
				float ke = floor(q.x);
				float d = mod(floor(n / pow(10.0, digit - 1.0 - ke) + 0.001), 10.0);
				c = mix(c, tinta, huruf(26.0 + d, vec2(0.22 + fract(q.x) * 0.56, q.y)));
			}
		}
		c *= mix(vec3(1.0), cahaya, jadi ? 0.55 : 0.28);
	} else {
		c = mix(vec3(0.80, 0.75, 0.64), warna, step(0.001, isi.w)) * sinar;
		c *= mix(0.72, 1.0, clamp(lokal.y / max(tinggi, 0.01) * 1.6, 0.0, 1.0));
		c *= cahaya;
		if (isi.w > 0.5 && tinggi > 0.3) {
			float u = (abs(lokal.x) > 0.469 ? lokal.z : lokal.x) / 0.94 + 0.5;
			vec2 q = vec2(u * 3.0, (tinggi - lokal.y) * 3.6);
			vec2 f = fract(q);
			float jendela = step(0.24, f.x) * step(f.x, 0.76) * step(0.28, f.y) * step(f.y, 0.80) * step(0.12, lokal.y);
			float nyala = step(0.42, fract(sin(dot(floor(q) + acak * 57.0, vec2(41.3, 17.9))) * 9731.7));
			vec3 siang = warna * sinar * 0.62 * cahaya + vec3(0.05, 0.08, 0.10);
			c = mix(c, mix(siang, vec3(1.0, 0.83, 0.48), nyala * malam), jendela);
		}
	}
	ALBEDO = c;
}
