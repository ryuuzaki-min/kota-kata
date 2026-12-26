class_name Kota extends Node3D
## Pemandangan papan: kotak huruf, rumah, pohon, mobil, laut, dan waktu hari.
const S := Penyusun.SISI
const WARNA := [
	["c8643c", "d98b4a", "b5543a", "e0a458"], ["e2574c", "f2b134", "3a9d8f", "5e7ccf"],
	["6d8ea0", "8fa9b5", "4f7488", "a98f6d"], ["35507a", "5a6fb0", "2f3e63", "7d8fd0"]]
const TINGGI := [[0.35, 0.65], [0.5, 1.0], [1.0, 1.9], [1.9, 3.5]]

var g: Permainan
var kotak: MultiMeshInstance3D
var hias := {}  ## jenis -> MultiMeshInstance3D
var nomor_kotak := {} ## Vector2i -> indeks
var tumbuh: PackedFloat32Array
var keadaan: PackedInt32Array
var hias_kata := {} ## indeks kata -> [[jenis, indeks]]
var animasi := []
var berdiri := {}  ## indeks kata yang gedungnya sedang berdiri
var hasil := []    ## diisi saat jawaban diserahkan: benar per kata
var mobil: MultiMeshInstance3D
var tanah_mat: ShaderMaterial
var laut_mat: ShaderMaterial
var kotak_mat: ShaderMaterial
var hias_mat: ShaderMaterial
var lingkungan: Environment
var tegak := 1.0
var tegak_ke := 1.0
var hari := 0.0 ## 0 pagi .. 1 malam
var hari_ke := 0.0
var debu: CPUParticles3D
var kembang := []
var _w := 0.0
var _anak: Node3D

func _init():
	kotak_mat = _mat("kotak"); hias_mat = _mat("hias"); tanah_mat = _mat("tanah"); laut_mat = _mat("laut")
	kotak_mat.set_shader_parameter("atlas", preload("res://aset/atlas.png"))

func _mat(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://skrip/%s.gdshader" % n)
	return m

func _ready():
	var e := WorldEnvironment.new()
	lingkungan = Environment.new()
	lingkungan.background_mode = Environment.BG_COLOR
	e.environment = lingkungan
	add_child(e)
	debu = _partikel(26, 1.1, Color("f6d98a"), 0.16)
	for i in 6:
		kembang.append(_partikel(70, 1.7, Color("ffd36b"), 0.3))

func _partikel(n: int, umur: float, w: Color, u: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false; p.one_shot = true; p.amount = n; p.lifetime = umur; p.explosiveness = 0.95
	var m := QuadMesh.new(); m.size = Vector2(u, u)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.vertex_color_use_as_albedo = true
	m.material = s
	p.mesh = m; p.color = w; p.direction = Vector3.UP; p.spread = 70
	p.initial_velocity_min = 2; p.initial_velocity_max = 5; p.gravity = Vector3(0, -7, 0)
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c
	add_child(p)
	return p

func tingkat(k: int) -> int: return k * 4 / int(g.papan.pusat.size())

func bangun(permainan: Permainan) -> void:
	g = permainan
	if _anak: _anak.queue_free()
	_anak = Node3D.new(); add_child(_anak)
	animasi = []; berdiri = {}; hasil = []; hias = {}; hias_kata = {}; nomor_kotak = {}
	var W: int = g.papan.w
	var H: int = g.papan.h
	var rng := RandomNumberGenerator.new(); rng.seed = W * 100 + g.papan.kata[0].j.hash()
	var pulau := BoxMesh.new(); pulau.size = Vector3(W + 9.2, 1.2, H + 9.2); pulau.material = tanah_mat
	_taruh(pulau, Vector3(W / 2.0, -0.6, H / 2.0))
	tanah_mat.set_shader_parameter("denah", Vector2(g.papan.dx, g.papan.dy))
	tanah_mat.set_shader_parameter("sisi", float(S))
	var pt := PackedFloat32Array(); pt.resize(25); pt.fill(-1.0)
	var peta := _peta()
	for i in peta.size(): pt[i] = float(tingkat(peta[i])) if peta[i] >= 0 else -1.0
	tanah_mat.set_shader_parameter("peta", pt)
	var laut := PlaneMesh.new(); laut.size = Vector2(700, 700); laut.material = laut_mat
	_taruh(laut, Vector3(W / 2.0, -0.7, H / 2.0))
	laut_mat.set_shader_parameter("ukuran", Vector2(W, H))
	# Kotak huruf
	var n := g.sel.size()
	kotak = _multi(_mesh_kotak(), kotak_mat, n)
	tumbuh = PackedFloat32Array(); tumbuh.resize(n)
	keadaan = PackedInt32Array(); keadaan.resize(n)
	var i := 0
	for c: Vector2i in g.sel:
		nomor_kotak[c] = i
		kotak.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(c.x + 0.5, 0, c.y + 0.5)))
		var kata: Dictionary = g.papan.kata[g.sel[c][0]]
		var t := tingkat(kata.k)
		var w := Color(WARNA[t][kata.n % 4])
		w.a = rng.randf_range(TINGGI[t][0], TINGGI[t][1])
		kotak.multimesh.set_instance_color(i, w)
		tumbuh[i] = 1.0 if g.sel[c].any(func(z): return g.penuh(z)) else 0.0
		i += 1
	_sebar(rng, W, H)
	_mobil(rng, W, H)
	for k in g.papan.rahasia.size():
		if g.rahasia_penuh(k): _tumbuhkan("tugu", k, 0, true)
	for w in g.papan.kata.size():
		if g.penuh(w): berdiri[w] = true; _hias_kata(w, true)
	segarkan()
	hari_ke = g.kemajuan(); hari = hari_ke

## Letak distrik per petak. Simpanan lama belum punya peta: selalu jalur ular.
func _peta() -> Array:
	if g.papan.has("peta"): return g.papan.peta
	var a := []
	for y in g.papan.dy: for x in g.papan.dx: a.append(y * g.papan.dx + (x if y % 2 == 0 else g.papan.dx - 1 - x))
	return a

func _di_danau(c: Vector2i) -> bool:
	var i := c.y / S * int(g.papan.dx) + c.x / S
	if c.x < 0 or c.y < 0 or c.x >= g.papan.w or c.y >= g.papan.h or _peta()[i] >= 0: return false
	return (Vector2(c.x % S, c.y % S) + Vector2(0.5, 0.5)).distance_to(Vector2(S, S) / 2.0) < Penyusun.DANAU + 0.8

func _taruh(m: Mesh, p: Vector3) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = m; x.position = p; _anak.add_child(x)
	return x

func _multi(m: Mesh, mat: Material, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = m; mm.instance_count = n
	var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = mat
	x.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(140, 20, 140))
	_anak.add_child(x)
	return x

# --- Mesh kecil dari balok ---
var _v: PackedVector3Array; var _n: PackedVector3Array; var _c: PackedColorArray; var _u: PackedVector2Array
func _mulai(): _v = []; _n = []; _c = []; _u = []
func _segi(a: Vector3, b: Vector3, c: Vector3, d: Vector3, w: Color, lampu := 0.0):
	var nn := (c - a).cross(b - a).normalized()
	for p in [a, b, c, a, c, d]:
		_v.append(p); _n.append(nn); _c.append(w); _u.append(Vector2(lampu, 0))
func _balok(p: Vector3, u: Vector3, w: Color, lampu := 0.0, kerucut := 1.0):
	var x := u.x / 2; var z := u.z / 2; var k := kerucut
	var b := [p + Vector3(-x, 0, -z), p + Vector3(x, 0, -z), p + Vector3(x, 0, z), p + Vector3(-x, 0, z)]
	var t := [p + Vector3(-x * k, u.y, -z * k), p + Vector3(x * k, u.y, -z * k), p + Vector3(x * k, u.y, z * k), p + Vector3(-x * k, u.y, z * k)]
	if k > 0.01: _segi(t[0], t[1], t[2], t[3], w, lampu)
	for i in 4:
		var j := (i + 1) % 4
		_segi(b[j], b[i], t[i], t[j], w, lampu)
func _pelana(p: Vector3, u: Vector3, w: Color):
	var x := u.x / 2; var z := u.z / 2
	var a := p + Vector3(-x, 0, -z); var b := p + Vector3(x, 0, -z); var c := p + Vector3(x, 0, z); var d := p + Vector3(-x, 0, z)
	var e := p + Vector3(-x, u.y, 0); var f := p + Vector3(x, u.y, 0)
	_segi(d, e, f, c, w); _segi(b, f, e, a, w)
	_segi(a, e, d, d, w); _segi(c, f, b, b, w)
func _jadi() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_TEX_UV] = _u
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
func _mesh_kotak() -> ArrayMesh:
	_mulai(); _balok(Vector3.ZERO, Vector3(0.94, 1, 0.94), Color.WHITE); return _jadi()

func _mesh_hias(j: String) -> ArrayMesh:
	_mulai()
	var krem := Color("f3e6c8"); var kayu := Color("7a5638"); var P := Color.WHITE
	match j:
		"pohon":
			_balok(Vector3.ZERO, Vector3(0.12, 0.3, 0.12), kayu)
			_balok(Vector3(0, 0.25, 0), Vector3(0.62, 0.42, 0.62), P, 0, 0.6)
			_balok(Vector3(0, 0.55, 0), Vector3(0.46, 0.42, 0.46), P, 0, 0.1)
		"palem":
			_balok(Vector3.ZERO, Vector3(0.1, 0.7, 0.1), kayu, 0, 0.6)
			for i in 4:
				var a := i * PI / 2 + 0.4
				var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-sin(a), 0, cos(a)) * 0.13
				var o := Vector3(0, 0.7, 0)
				_segi(o - s, o + s, o + d * 0.45 + s + Vector3(0, 0.06, 0), o + d * 0.45 - s + Vector3(0, 0.06, 0), P)
				_segi(o + s, o - s, o + d * 0.45 - s + Vector3(0, 0.06, 0), o + d * 0.45 + s + Vector3(0, 0.06, 0), P)
		"rumah":
			_balok(Vector3.ZERO, Vector3(0.68, 0.32, 0.56), krem)
			_pelana(Vector3(0, 0.32, 0), Vector3(0.82, 0.3, 0.74), P)
			_balok(Vector3(-0.1, 0, 0.275), Vector3(0.14, 0.22, 0.03), kayu)
			_balok(Vector3(0.18, 0.1, 0.275), Vector3(0.14, 0.12, 0.03), Color("7fa6ab"), 1)
		"lapak":
			for x in [-0.3, 0.3]: for z in [-0.22, 0.22]: _balok(Vector3(x, 0, z), Vector3(0.05, 0.42, 0.05), kayu)
			_balok(Vector3(0, 0, 0.05), Vector3(0.62, 0.18, 0.3), Color("b98a55"))
			for i in 5: _balok(Vector3(-0.32 + i * 0.16, 0.42, 0), Vector3(0.16, 0.08, 0.66), P if i % 2 == 0 else krem)
			_balok(Vector3(0, 0.3, 0.2), Vector3(0.08, 0.08, 0.08), Color("fff0c0"), 1)
		"kantor":
			_balok(Vector3.ZERO, Vector3(0.7, 0.8, 0.6), P)
			for i in 3: _balok(Vector3(0, 0.12 + i * 0.22, 0), Vector3(0.72, 0.1, 0.62), Color("4b6470"), 1)
			_balok(Vector3(0.12, 0.8, 0), Vector3(0.22, 0.1, 0.2), Color("8a8f8c"))
		"menara":
			_balok(Vector3.ZERO, Vector3(0.66, 0.5, 0.66), P)
			_balok(Vector3(0, 0.5, 0), Vector3(0.46, 1.0, 0.46), P)
			for i in 5: _balok(Vector3(0, 0.12 + i * 0.27, 0), Vector3(0.68 if i < 1 else 0.48, 0.12, 0.68 if i < 1 else 0.48), Color("8fb6cf"), 1)
			_balok(Vector3(0, 1.5, 0), Vector3(0.05, 0.4, 0.05), Color("d8432b"), 1)
		"tugu":
			_balok(Vector3.ZERO, Vector3(1.5, 0.18, 1.5), krem)
			_balok(Vector3(0, 0.18, 0), Vector3(1.0, 0.18, 1.0), Color("d9c7a0"))
			_balok(Vector3(0, 0.36, 0), Vector3(0.42, 2.6, 0.42), krem, 0, 0.45)
			_balok(Vector3(0, 2.9, 0), Vector3(0.55, 0.12, 0.55), krem)
			_balok(Vector3(0, 3.02, 0), Vector3(0.36, 0.55, 0.36), Color("f0b429"), 1, 0.15)
		"mobil":
			_balok(Vector3(0, 0.08, 0), Vector3(0.95, 0.22, 0.46), P)
			_balok(Vector3(-0.05, 0.3, 0), Vector3(0.52, 0.18, 0.4), Color("36464f"), 0, 0.85)
			_balok(Vector3(0.47, 0.13, 0), Vector3(0.04, 0.09, 0.36), Color("fff2c4"), 1)
	return _jadi()

func _sebar(rng: RandomNumberGenerator, W: int, H: int):
	# Tiap petak kosong diikat ke kata terdekat; muncul saat kata itu terjawab.
	var daftar := {}
	var isi := ["rumah", "lapak", "kantor", "menara"]
	for y in H: for x in W:
		var c := Vector2i(x, y)
		if g.sel.has(c) or rng.randf() > 0.52 or _di_danau(c): continue
		var dekat := -1
		for r in [1, 2, 3]:
			for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r), Vector2i(r, r), Vector2i(-r, -r)]:
				if g.sel.has(c + d): dekat = g.sel[c + d][0]; break
			if dekat >= 0: break
		if dekat < 0:
			# Petak terpencil: ikut kata dari distrik terdekat.
			var jr := 1e9
			for i in g.papan.kata.size():
				var q: Dictionary = g.papan.kata[i]
				var e := Vector2(q.x - x, q.y - y).length_squared()
				if e < jr: jr = e; dekat = i
		var t := tingkat(g.papan.kata[dekat].k)
		var j: String = isi[t] if rng.randf() < 0.42 else ("palem" if rng.randf() < 0.3 else "pohon")
		if not daftar.has(j): daftar[j] = []
		daftar[j].append([c, dekat, t])
	for j in daftar:
		var a: Array = daftar[j]
		var m := _multi(_mesh_hias(j), hias_mat, a.size())
		hias[j] = m
		for i in a.size():
			var b := Basis(Vector3.UP, rng.randi_range(0, 3) * PI / 2 + (rng.randf() if j in ["pohon", "palem"] else 0.0))
			b = b.scaled(Vector3.ONE * rng.randf_range(0.85, 1.12))
			m.multimesh.set_instance_transform(i, Transform3D(b, Vector3(a[i][0].x + 0.5, 0, a[i][0].y + 0.5)))
			var w := Color(WARNA[a[i][2]][rng.randi_range(0, 3)])
			if j in ["pohon", "palem"]: w = Color("4f8f4a").lerp(Color("8bb04a"), rng.randf())
			m.multimesh.set_instance_color(i, w)
			m.multimesh.set_instance_custom_data(i, Color(0, 0, 0, 0))
			if not hias_kata.has(a[i][1]): hias_kata[a[i][1]] = []
			hias_kata[a[i][1]].append([j, i])
	# Tugu rahasia: petak paling lapang di dekat pusat distrik.
	var tg := _multi(_mesh_hias("tugu"), hias_mat, g.papan.pusat.size())
	hias["tugu"] = tg
	for k in g.papan.pusat.size():
		var o := Vector2i(int(g.papan.pusat[k][0]), int(g.papan.pusat[k][1]))
		var baik := -1e9; var pilih := o
		for dy in range(-6, 7): for dx in range(-6, 7):
			var c := o + Vector2i(dx, dy)
			var lapang := 0.0
			for ey in range(-1, 2): for ex in range(-1, 2):
				if g.sel.has(c + Vector2i(ex, ey)): lapang -= 10.0 if ex == 0 and ey == 0 else 2.0
			if _di_danau(c): lapang -= 50.0
			lapang -= Vector2(dx, dy).length() * 0.1
			if lapang > baik: baik = lapang; pilih = c
		tg.multimesh.set_instance_transform(k, Transform3D(Basis(), Vector3(pilih.x + 0.5, 0, pilih.y + 0.5)))
		tg.multimesh.set_instance_color(k, Color.WHITE)
		tg.multimesh.set_instance_custom_data(k, Color(0, 0, 0, 0))

var _rute := []
func _mobil(rng: RandomNumberGenerator, W: int, H: int):
	_rute = []
	var n := 8 + W * H / 200
	mobil = _multi(_mesh_hias("mobil"), hias_mat, n)
	var w := ["d8432b", "f6efdc", "e9b03c", "3a7ca5", "2b7a78", "444b54"]
	for i in n:
		_rute.append([rng.randf() * 2 * (W + H), rng.randf_range(1.6, 3.2), i % 2])
		mobil.multimesh.set_instance_color(i, Color(w[rng.randi_range(0, 5)]))

func _titik_jalan(s: float, luar: float) -> Array:
	var W: float = g.papan.w + luar * 2
	var H: float = g.papan.h + luar * 2
	s = fposmod(s, 2 * (W + H))
	if s < W: return [Vector3(s - luar, 0, -luar), 0.0]
	s -= W
	if s < H: return [Vector3(W - luar, 0, s - luar), -PI / 2]
	s -= H
	if s < W: return [Vector3(W - luar - s, 0, H - luar), PI]
	s -= W
	return [Vector3(-luar, 0, H - luar - s), PI / 2]

# --- Pembaruan ---
func _tulis(c: Vector2i):
	var i: int = nomor_kotak[c]
	var h: String = g.isi.get(c, "")
	kotak.multimesh.set_instance_custom_data(i, Color(
		h.unicode_at(0) - 64 if h != "" else 0, g.nomor.get(c, 0), keadaan[i], tumbuh[i]))

func segarkan(kata := -1, kursor := -1) -> void:
	var sorot := {}
	if kata >= 0:
		var s := g.sel_kata(kata)
		for i in s.size(): sorot[s[i]] = 1 + (2 if i == kursor else 0)
	for c in g.sel:
		var tegap: bool = g.sel[c].any(func(z): return berdiri.has(z))
		var keliru: bool = not hasil.is_empty() and g.isi.get(c, "") != g.benar[c]
		keadaan[nomor_kotak[c]] = sorot.get(c, 0) + (4 if tegap else 0) + (8 if g.lingkar.has(c) else 0) + (16 if keliru else 0)
		_tulis(c)

func _hias_kata(w: int, langsung := false, naik := true):
	for h in hias_kata.get(w, []): _tumbuhkan(h[0], h[1], randf() * 0.7 + (0.3 if naik else 0.0), langsung, naik)

func _tumbuhkan(j: String, i: int, tunda: float, langsung := false, naik := true):
	if langsung: hias[j].multimesh.set_instance_custom_data(i, Color(1 if naik else 0, 0, 0, 0))
	else: animasi.append([j, i, -tunda, naik])

func _gerak_kotak(c: Vector2i, tunda: float, naik: bool):
	animasi = animasi.filter(func(a): return not (a[0] == "" and a[1] == c))
	if (tumbuh[nomor_kotak[c]] > 0.5) != naik: animasi.append(["", c, -tunda, naik])

## Samakan gedung dengan isi papan: kata penuh berdiri, kata yang dikosongkan rata lagi. Mengembalikan kata yang baru berdiri.
func samakan(kata_kata: Array) -> Array:
	var baru := []
	for w in kata_kata:
		if g.penuh(w) == berdiri.has(w): continue
		if berdiri.has(w): berdiri.erase(w)
		else: berdiri[w] = true; baru.append(w)
		_hias_kata(w, false, berdiri.has(w))
		var s := g.sel_kata(w)
		for i in s.size(): _gerak_kotak(s[i], i * 0.09 if berdiri.has(w) else 0.0, g.sel[s[i]].any(func(z): return berdiri.has(z)))
		if berdiri.has(w): _debu(s)
	hari_ke = g.kemajuan()
	return baru

## Jawaban diserahkan: kata yang keliru runtuh, yang benar tetap berdiri.
func nilaikan(h: Array) -> void:
	hasil = h
	for w in h.size():
		if not h[w] and berdiri.has(w):
			berdiri.erase(w); _hias_kata(w, false, false)
	for w in h.size():
		if not h[w]:
			for c in g.sel_kata(w): _gerak_kotak(c, randf() * 1.2, g.sel[c].any(func(z): return berdiri.has(z)))
	for k in g.papan.rahasia.size():
		if g.rahasia_penuh(k) and not g.rahasia_benar(k): _tumbuhkan("tugu", k, 0.5, false, false)
	segarkan()

func _debu(s: Array):
	var p := (Vector2(s[0]) + Vector2(s[-1])) / 2 + Vector2(0.5, 0.5)
	debu.position = Vector3(p.x, 0.3, p.y)
	debu.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	debu.emission_box_extents = Vector3(absf(s[-1].x - s[0].x) / 2.0 + 0.3, 0.05, absf(s[-1].y - s[0].y) / 2.0 + 0.3)
	debu.restart()

func tugu(k: int, naik: bool) -> void: _tumbuhkan("tugu", k, 0.1, false, naik)

func letuskan() -> void:
	var p: CPUParticles3D = kembang[randi() % kembang.size()]
	p.position = Vector3(randf() * g.papan.w, randf_range(7, 13), randf() * g.papan.h)
	p.spread = 180; p.gravity = Vector3(0, -3, 0); p.initial_velocity_min = 4; p.initial_velocity_max = 7
	p.color = [Color("ffd36b"), Color("ff7a5c"), Color("8fe0d0"), Color("b9a7ff"), Color("fff3d6")][randi() % 5]
	p.restart()

func _process(dt: float):
	if g == null: return
	_w += dt
	var sisa := []
	for a in animasi:
		a[2] += dt
		var t := clampf(a[2] / 0.6, 0, 1)
		var u := t - 1
		var e := 0.0 if a[2] < 0 else 1 + 2.4 * u * u * u + 1.4 * u * u
		if not a[3]: e = 1.0 - t * t
		if a[0] == "":
			tumbuh[nomor_kotak[a[1]]] = maxf(e, 0.0)
			_tulis(a[1])
		else: hias[a[0]].multimesh.set_instance_custom_data(a[1], Color(maxf(e, 0), 0, 0, 0))
		if t < 1: sisa.append(a)
	animasi = sisa
	tegak = move_toward(tegak, tegak_ke, dt * 1.6)
	hari = move_toward(hari, hari_ke, dt * 0.06)
	_suasana()
	for i in _rute.size():
		var r: Array = _rute[i]
		r[0] += r[1] * dt * (1 if r[2] == 0 else -1)
		var t := _titik_jalan(r[0], 1.25 if r[2] == 0 else 2.15)
		mobil.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t[1] + (0.0 if r[2] == 0 else PI)), t[0]))
		mobil.multimesh.set_instance_custom_data(i, Color(1, 0, 0, 0))

func _suasana():
	# pagi -> siang -> senja -> malam
	var f := hari * 3.0
	var i := mini(int(f), 2)
	var t := f - i
	var lt := [Color("bfe0dc"), Color("a9dbe6"), Color("f2b38a"), Color("16263f")]
	var ch := [Color(1.0, 0.97, 0.90), Color(1, 1, 1), Color(1.0, 0.84, 0.70), Color(0.46, 0.52, 0.76)]
	var lw := [Color("3f9c9b"), Color("2f8f9c"), Color("4b7d92"), Color("112c47")]
	var c: Color = ch[i].lerp(ch[i + 1], t)
	var langit: Color = lt[i].lerp(lt[i + 1], t)
	var malam := smoothstep(0.6, 0.95, hari)
	lingkungan.background_color = langit
	for m in [kotak_mat, hias_mat, tanah_mat]:
		m.set_shader_parameter("cahaya", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("malam", malam)
	for m in [kotak_mat, hias_mat]: m.set_shader_parameter("tegak", tegak)
	var a: Color = lw[i].lerp(lw[i + 1], t)
	laut_mat.set_shader_parameter("warna", Vector3(a.r, a.g, a.b))
	laut_mat.set_shader_parameter("langit", Vector3(langit.r, langit.g, langit.b))
