extends SceneTree
## Memainkan gim sungguhan dan memotret layar: -- <folder> <jumlah>
var u; var d := ""
func tunggu(t: float): await create_timer(t).timeout
func foto(n: String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [d, n])
func ketuk(p: Vector2):
	for t in [true, false]:
		var e := InputEventScreenTouch.new(); e.position = root.get_final_transform() * p; e.pressed = t; e.index = 0
		Input.parse_input_event(e); await process_frame; await process_frame
func eja(w: int, j: String):
	u.pilih(w, 0); await process_frame
	for i in j.length(): u.kursor = i; u._ketik(j[i])
func _init():
	var a := OS.get_cmdline_user_args(); d = a[0]; var n := int(a[1])
	u = load("res://utama.tscn").instantiate(); root.add_child(u)
	await tunggu(2.5); u._pilih_baru(n); await tunggu(.4)
	print("nama ditanya: ", u._nama_ketik.is_valid()); u._nama_ketik.call("OK"); print("nama kosong ditolak: ", u._nama_ketik.is_valid())
	for h in "BUDI 7": u._nama_ketik.call(h)
	await foto("0-nama"); u._kosongkan_atas(); u._setel("nama", "BUDI 7"); u._isi_judul(); await tunggu(.4); await foto("0-judul")
	u._cara_nilai(u._menu); await tunggu(.4); await foto("0-cara"); u._kosongkan_atas()
	await u._baru(n); await tunggu(3.5)
	var c: Vector2i = u.g.sel_kata(3)[1]
	await ketuk(u.kam.unproject_position(Vector3(c.x + .5, .14, c.y + .5)))
	await tunggu(1.5)
	var w: int = u.kata
	await eja(w, "QWXZQWXZQWXZ".left(u.g.papan.kata[w].j.length()))
	print("terpilih: ", w, " salah tetap berdiri: ", u.kota.berdiri.has(w), " bantu: '", u.l_bantu.text, "'")
	await tunggu(1.0); await foto("1-salah"); await tunggu(1.5)
	var j: String = u.g.papan.kata[w].j
	await eja(w, j); await tunggu(1.8)
	print("diganti: ", u.g.tulisan(w) == j)
	u._ketik("<"); await tunggu(1); print("dihapus, gedung rata: ", not u.kota.berdiri.has(w))
	await eja(w, j)
	u._buka_rahasia(); for h in u.g.papan.rahasia[0].j: u._ketik(h)
	await tunggu(.4); await foto("2-rahasia"); u._buka_rahasia()
	u._menu(); await tunggu(.3); await foto("3-menu"); u._kosongkan_atas()
	# Isi sisanya, tiap kata ketujuh ngawur; kotak terakhir lewat papan ketik.
	var kotak: Array = u.g.sel.keys()
	for q in kotak: u.g.tulis(q, u.g.benar[q])
	for i in range(0, n, 7): u.g.tulis(u.g.sel_kata(i)[0], "Q")
	var x: Vector2i = u.g.sel_kata(n - 1)[0]; u.g.tulis(x, ""); u.kota.samakan(range(n))
	u.pilih(n - 1, 0); await tunggu(1); u._ketik(u.g.benar[x]); await tunggu(.6); await foto("4-tawar")
	print("menunggu keputusan pemain, layar ", u.layar)
	u._serahkan(); await tunggu(5.0); await foto("5-runtuh"); await tunggu(2.5); await foto("6-hasil")
	print("benar ", u.g.nilai().count(true))
	u._kunci_jawaban(u.g.nilai()); await tunggu(.4); await foto("7-kunci"); print("hitung mundur berhenti: ", u._mundur < 0)
	u._papan_rekor(n); await tunggu(.4); await foto("7-rekor"); print("nilai ", u.g.total(u.g.nilai()), " rekor ", u._atur("rekor%d" % n, []))
	u._hasil(u.g.nilai(), false); u._mundur = .2; await tunggu(3); await foto("8-reset"); print("reset layar ", u.layar, " simpanan ", FileAccess.file_exists("user://kota.dat"))
	quit()
