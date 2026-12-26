extends SceneTree
func _init():
	var gagal := 0
	for n in [50, 100, 150, 200]:
		var t0 := Time.get_ticks_msec(); var maks := 0; var isi := 0.0; var kosong := 0; var silang := 0.0
		var riwayat := {}; var lalu := ""; var bentuk := {}
		for s in 25:
			var t1 := Time.get_ticks_msec()
			var h: Dictionary = await Penyusun.new().susun(n, s * 131 + n, riwayat, Callable(), lalu)
			maks = maxi(maks, Time.get_ticks_msec() - t1)
			if h.is_empty(): gagal += 1; print("GAGAL ", n, " ", s); continue
			if h.sidik == lalu: gagal += 1; print("BENTUK TERULANG")
			lalu = h.sidik; bentuk[lalu] = 1
			# Periksa mandiri: susun ulang dari daftar kata.
			var g := {}; var lihat := {}; var huruf := 0
			for w in h.kata:
				riwayat[w.j] = s + 1
				if lihat.has(w.j): gagal += 1; print("GANDA")
				lihat[w.j] = 1
				huruf += w.j.length()
				for i in w.j.length():
					var c := Vector2i(w.x + (i if w.d == 0 else 0), w.y + (i if w.d == 1 else 0))
					if g.has(c) and g[c] != w.j[i]: gagal += 1; print("BENTROK")
					g[c] = w.j[i]
			# Tiap deret bersebelahan harus berupa kata yang terdaftar.
			for c in g:
				for m in [Vector2i(1, 0), Vector2i(0, 1)]:
					if not g.has(c - m) and g.has(c + m):
						var r := ""; var q: Vector2i = c
						while g.has(q): r += g[q]; q += m
						if not lihat.has(r): gagal += 1; print("DERET LIAR ", r)
			# Semua tersambung.
			var antre := [g.keys()[0]]; var sudah := {antre[0]: 1}
			while antre.size():
				var c: Vector2i = antre.pop_back()
				for m in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					if g.has(c + m) and not sudah.has(c + m): sudah[c + m] = 1; antre.append(c + m)
			if sudah.size() != g.size(): gagal += 1; print("PUTUS")
			if h.kata.size() != n: gagal += 1; print("JUMLAH")
			for r in h.rahasia: if r.j == "": kosong += 1
			isi += float(g.size()) / (h.w * h.h); silang += float(huruf - g.size()) / n
		print(n, " rata2 ", (Time.get_ticks_msec() - t0) / 25, "ms maks ", maks, "ms isi ", isi / 25, " silang/kata ", silang / 25, " rahasia kosong ", kosong, " bentuk berbeda ", bentuk.size(), "/25")
	print("LULUS" if gagal == 0 else "GAGAL %d" % gagal)
	quit()
