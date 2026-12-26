class_name Penyusun extends RefCounted
## Menyusun satu papan silang utuh dari beberapa distrik yang saling menyambung.
const SISI := 15 ## jarak antar pusat distrik, dalam kotak
const DENAH := {50: Vector2i(2, 2), 100: Vector2i(2, 4), 150: Vector2i(3, 4), 200: Vector2i(4, 4)}

var kotak := {}     ## Vector2i -> huruf
var arah := {}      ## Vector2i -> bit arah terpakai (1 mendatar, 2 menurun)
var per_huruf := {} ## huruf -> Array[Vector2i]
var kata := []      ## {b, p, d, k}: indeks bank, posisi, arah, distrik
var pakai := {}     ## indeks bank yang sudah dipakai
var pusat: Array[Vector2] = []
var denah: Vector2i
var rng := RandomNumberGenerator.new()

## Mengembalikan data papan atau {} kalau gagal. `kabar` dipanggil dengan 0..1.
func susun(jumlah: int, benih: int, riwayat: Dictionary, kabar := Callable()) -> Dictionary:
	denah = DENAH[jumlah]
	var n := denah.x * denah.y
	for coba in 12:
		rng.seed = benih + coba * 7919
		kotak = {}; arah = {}; per_huruf = {}; kata = []; pusat = []; pakai = {}
		for k in n:
			# Jalur ular supaya distrik berurutan selalu bertetangga.
			var y := k / denah.x
			var x := k % denah.x
			if y % 2 == 1: x = denah.x - 1 - x
			pusat.append(Vector2(x + 0.5, y + 0.5) * SISI)
		var sisa := {}
		for t in range(1, 5): sisa[t] = Bank.calon(t, riwayat, rng)
		var gagal := false
		var dibuat := 0
		for k in n:
			var target := jumlah * (k + 1) / n - jumlah * k / n
			var t := 1 + k * 4 / n
			for i in target:
				if not _tambah(sisa[t], k, i):
					gagal = true
					break
				dibuat += 1
			if gagal: break
			if kabar.is_valid(): await kabar.call(float(dibuat) / jumlah)
		if not gagal: return _hasil()
	return {}

func _tambah(calon: Array, k: int, ke: int) -> bool:
	if kata.is_empty():
		var b: int = calon.pop_front()
		var j: String = Bank.semua()[b][0]
		_taruh(b, Vector2i(int(pusat[0].x) - j.length() / 2, int(pusat[0].y)), 0, k)
		return true
	var baik := -1e9
	var pilih := []
	var dilihat := 0
	for urut in calon.size():
		var j: String = Bank.semua()[calon[urut]][0]
		# Lewati soal yang menyebut jawaban lain di papan ini, atau sebaliknya.
		if Bank.semua()[calon[urut]][4].any(func(z): return pakai.has(int(z))): continue
		var ada := false
		for i in j.length():
			for c: Vector2i in per_huruf.get(j[i], []):
				var bit: int = arah[c]
				if bit == 3: continue
				var d := 1 if bit == 1 else 0
				var p := c - (Vector2i(i, 0) if d == 0 else Vector2i(0, i))
				var tengah := Vector2(p) + (Vector2(j.length() / 2.0, 0.5) if d == 0 else Vector2(0.5, j.length() / 2.0))
				var jarak := tengah - pusat[k]
				var jauh := maxf(absf(jarak.x), absf(jarak.y))
				if ke > 0 and jauh > SISI * 0.62: continue
				var silang := _cek(j, p, d)
				if silang < 0: continue
				ada = true
				var nilai := silang * 8.0 - jauh * (0.55 if ke > 0 else 6.0) - urut * 0.05 + rng.randf()
				# Seimbangkan mendatar dan menurun.
				if kata[-1].d == d: nilai -= 1.5
				if nilai > baik:
					baik = nilai
					pilih = [urut, p, d]
		if ada: dilihat += 1
		if dilihat >= (40 if ke > 0 else 60): break
	if pilih.is_empty(): return false
	var b: int = calon[pilih[0]]
	calon.remove_at(pilih[0])
	_taruh(b, pilih[1], pilih[2], k)
	return true

## Jumlah persilangan, atau -1 kalau tidak boleh.
func _cek(j: String, p: Vector2i, d: int) -> int:
	var maju := Vector2i(1, 0) if d == 0 else Vector2i(0, 1)
	var samping := Vector2i(maju.y, maju.x)
	var ujung := p + maju * (j.length() - 1)
	if p.x < 0 or p.y < 0 or ujung.x >= denah.x * SISI or ujung.y >= denah.y * SISI: return -1
	if kotak.has(p - maju) or kotak.has(ujung + maju): return -1
	var silang := 0
	for i in j.length():
		var c := p + maju * i
		if kotak.has(c):
			if kotak[c] != j[i] or arah[c] & (1 << d): return -1
			silang += 1
		elif kotak.has(c + samping) or kotak.has(c - samping): return -1
	return silang if silang < j.length() else -1

func _taruh(b: int, p: Vector2i, d: int, k: int) -> void:
	pakai[b] = true
	var j: String = Bank.semua()[b][0]
	var maju := Vector2i(1, 0) if d == 0 else Vector2i(0, 1)
	for i in j.length():
		var c := p + maju * i
		if not kotak.has(c):
			kotak[c] = j[i]
			arah[c] = 0
			if not per_huruf.has(j[i]): per_huruf[j[i]] = []
			per_huruf[j[i]].append(c)
		arah[c] |= 1 << d
	kata.append({"b": b, "p": p, "d": d, "k": k})

func _hasil() -> Dictionary:
	# Nomor mengikuti distrik lalu kiri-atas ke kanan-bawah.
	var urut := kata.duplicate()
	urut.sort_custom(func(a, z):
		if a.k != z.k: return a.k < z.k
		if a.p.y != z.p.y: return a.p.y < z.p.y
		if a.p.x != z.p.x: return a.p.x < z.p.x
		return a.d < z.d)
	var nomor := {}
	var daftar := []
	for w in urut:
		if not nomor.has(w.p): nomor[w.p] = nomor.size() + 1
		var b: Array = Bank.semua()[w.b]
		daftar.append({"j": b[0], "s": b[1], "g": b[2], "x": w.p.x, "y": w.p.y, "d": w.d, "k": w.k, "n": nomor[w.p]})
	# Kata rahasia: tiap huruf menempati satu kotak berbeda di distriknya.
	var rahasia := []
	for k in pusat.size():
		var isi := []
		for w in daftar:
			if w.k == k:
				for i in w.j.length():
					var c := Vector2i(w.x + (i if w.d == 0 else 0), w.y + (i if w.d == 1 else 0))
					if not isi.has(c): isi.append(c)
		for i in range(isi.size() - 1, 0, -1):
			var r := rng.randi_range(0, i)
			var s = isi[i]; isi[i] = isi[r]; isi[r] = s
		var pilihan: Array = Bank.RAHASIA[k * 4 / pusat.size()].duplicate()
		var dapat := {"j": "", "c": []}
		var lewat := rng.randi_range(0, 9)
		for a in pilihan.size():
			var r: String = pilihan[(a + lewat) % pilihan.size()]
			if rahasia.any(func(q): return q.j == r): continue
			var c := []
			for h in r:
				for q: Vector2i in isi:
					var kode := q.y * 1000 + q.x
					if kotak[q] == h and not c.has(kode):
						c.append(kode)
						break
			if c.size() == r.length():
				dapat = {"j": r, "c": c}
				break
		rahasia.append(dapat)
	return {"w": denah.x * SISI, "h": denah.y * SISI, "dx": denah.x, "dy": denah.y,
		"kata": daftar, "rahasia": rahasia, "pusat": pusat.map(func(v): return [v.x, v.y])}
