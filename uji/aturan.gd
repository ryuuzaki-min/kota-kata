extends SceneTree
var gagal := 0
func cek(b: bool, t: String): if not b: gagal += 1; print("GAGAL: ", t)
func _init():
	for n in [50, 100, 150, 200]:
		var g := Permainan.new(); g.mulai(await Penyusun.new().susun(n, 77 + n, {}))
		# Isi seluruh papan asal-asalan: tetap terbuka, semua bisa diganti.
		for c in g.sel: g.tulis(c, "Q")
		cek(g.terisi() == n and g.semua_terisi(), "penuh walau salah"); cek(g.kunci.is_empty(), "tidak ada yang terkunci")
		cek(g.nilai().count(true) == 0, "nilai nol")
		g.hadiah(); cek(g.kopi + g.warung == n / 5 * 2, "hadiah"); cek(g.hadiah() == 0, "hadiah tidak berulang")
		for c in g.sel_kata(0): g.tulis(c, "")
		cek(not g.penuh(0) and g.terisi() < n, "dikosongkan")
		# Kopi membuka kotak yang ditunjuk dan menguncinya.
		var c0: Vector2i = g.sel_kata(1)[1]
		cek(g.minum_kopi(1, c0) == c0 and g.isi[c0] == g.benar[c0], "kopi"); g.tulis(c0, "Z"); cek(g.isi[c0] == g.benar[c0], "huruf kopi tetap")
		var a := Array(g.tanya_warung(2).split("")); var y := Array(g.papan.kata[2].j.split("")); a.sort(); y.sort(); cek(a == y, "warung")
		# Isi benar semua kecuali satu kotak.
		for c in g.sel: g.tulis(c, g.benar[c])
		for k in g.rahasia_isi.size(): g.rahasia_isi[k] = g.papan.rahasia[k].j
		g.simpan("user://uji.dat"); g = Permainan.muat("user://uji.dat")
		cek(g.nilai().count(true) == n, "semua benar"); cek(g.rahasia_benar(0), "rahasia")
		var x: Vector2i = g.sel_kata(3)[0]; if g.kunci.has(x): x = g.sel_kata(3)[-1]
		g.tulis(x, "Q"); cek(g.nilai().count(false) == g.sel[x].size(), "satu huruf keliru"); cek(g.semua_terisi(), "tetap penuh")
		# Nilai huruf: dihitung ulang dengan cara lain, lalu dibandingkan.
		for c in g.sel: g.tulis(c, g.benar[c])
		var harap := 0
		for i in n:
			var t := 0
			var q := g.sel_kata(i)
			for z in q.size(): if not g.kunci.has(q[z]): t += Nilai.huruf(g.papan.kata[i].j[z])
			t *= Bank.semua().filter(func(b): return b[0] == g.papan.kata[i].j)[0][3]
			harap += t / 2 if i == 2 else t
		cek(g.total(g.nilai()) == harap and harap > 0, "nilai total"); print(n, " soal, nilai penuh ", harap)
		var kosong := []; kosong.resize(n); kosong.fill(false); cek(g.total(kosong) == 0, "semua salah nol")
		g.kopi = 0; var s := 0
		while not g.jalan(1.0): s += 1
		cek(s < 121 and g.kopi == 1, "kopi terisi lagi")
	# Simpanan versi 0.1.0 masih terbaca.
	var g2 := Permainan.new(); g2.mulai(await Penyusun.new().susun(50, 5, {}))
	for c in g2.sel_kata(0): g2.isi[c] = g2.benar[c]; g2.kunci[c] = true
	var f := FileAccess.open("user://lama.dat", FileAccess.WRITE)
	f.store_var({"v": 1, "papan": g2.papan, "isi": g2.isi, "kunci": g2.kunci, "jadi": [], "acak": {}, "rahasia": [true, false, false, false], "kopi": 3, "warung": 2, "meleset": 1, "dipakai": 1, "detik": 9.0}); f.close()
	var l := Permainan.muat("user://lama.dat"); cek(l != null and l.terisi() >= 1 and l.rahasia_benar(0) and not l.rahasia_penuh(1), "simpanan lama")
	var abc := ""
	for k in Nilai.KELOMPOK: abc += Nilai.KELOMPOK[k]
	cek(abc.length() == 26 and range(65, 91).all(func(x): return Nilai.huruf(char(x)) > 0), "26 huruf bernilai")
	var r := []
	cek(Nilai.masuk(r, {"nilai": 0, "detik": 1.0}) == 0, "nol tidak dicatat")
	for i in 12: Nilai.masuk(r, {"nilai": 10 + i, "detik": 9.0})
	cek(r.size() == 10 and r[0].nilai == 21 and r[9].nilai == 12, "sepuluh terbaik")
	cek(Nilai.masuk(r, {"nilai": 21, "detik": 5.0}) == 1 and Nilai.masuk(r, {"nilai": 21, "detik": 99.0}) == 3 and Nilai.masuk(r, {"nilai": 1, "detik": 1.0}) == 0, "seri dan tidak masuk")
	cek(Nilai.rapikan("  pak  hâ<b>ji 12345678") == "PAK HBJI 123", "nama: " + Nilai.rapikan("  pak  hâ<b>ji 12345678"))
	print("LULUS" if gagal == 0 else "ADA GAGAL"); quit()
