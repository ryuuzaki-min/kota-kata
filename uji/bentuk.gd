extends SceneTree
## Membuat beberapa kota berturut-turut lewat alur gim dan memotretnya: -- <folder>
func _init():
	var d: String = OS.get_cmdline_user_args()[0]
	var u = load("res://utama.tscn").instantiate(); root.add_child(u); await create_timer(1).timeout
	var i := 0; var lalu := ""
	for n in [50, 50, 100, 100, 150, 150, 200, 200]:
		await u._baru(n)
		if u.g.papan.sidik == lalu: print("GAGAL: bentuk terulang")
		lalu = u.g.papan.sidik
		if i == 7: u.g.papan.erase("peta"); u.g.papan.dx = 4; u.g.papan.dy = 4 # simpanan lama tetap tampil
		for w in n: if i % 2 == 1 or u.g.papan.kata[w].k == 0: for c in u.g.sel_kata(w): u.g.isi[c] = u.g.benar[c]
		if i < 7: u.kota.bangun(u.g)
		u.kota.hari = 0.3; u.kota.hari_ke = 0.3; u.pesan.visible = false
		u.ke_kota(); await create_timer(1.8).timeout; u.kota.hari = 0.3; await process_frame; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%d.png" % [d, i]); i += 1
	quit()
