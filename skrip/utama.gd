extends Node
## Penghubung: papan 3D, panel soal, menu, dan penyimpanan.
enum {JUDUL, KOTA, SOAL, TAMAT}
const SETELAN := "user://setelan.cfg"
const UKURAN := [[50, "Kota kecil"], [100, "Kota sedang"], [150, "Kota besar"], [200, "Metropolitan"]]
var g: Permainan
var kota := Kota.new()
var kam := Kamera.new()
var suara := Suara.new()
var cfg := ConfigFile.new()
var layar := JUDUL
var kata := -1
var kursor := 0
var rahasia := -1   ## distrik yang kata rahasianya sedang ditebak
var sibuk := false
var _baca_kunci := false
# Tampilan
var akar := Control.new()
var judul: Control
var hud: Control
var panel: PanelContainer
var atas: Control      ## lapisan menu, daftar, tamat
var pesan: Label
var l_maju: Label
var bar: ProgressBar
var l_kepala: Label
var l_kat: Label
var l_soal: Label
var l_bantu: Label
var petak := Petak.new()
var b_kopi: Button
var b_warung: Button
var b_rahasia: Button
var b_lihat: Button
var _sentuh := {}
var _awal := Vector2.ZERO
var _geser := false
var _simpan := -1.0
var _tahan := -1.0
var _b_tahan: Button
var _mundur := -1.0
var _l_mundur: Label
var _letus := 0.0
var _diam := 0.0
var _lambat := 0.0
var _tw_pesan: Tween
var _nama_ketik: Callable  ## sah selama kotak nama terbuka
var _urutan := 0

func _ready():
	get_tree().auto_accept_quit = true
	cfg.load(SETELAN)
	add_child(suara); add_child(kota); add_child(kam)
	kam.tenang = _atur("tenang", false)
	suara.hidup = _atur("suara", true)
	var cl := CanvasLayer.new(); add_child(cl)
	akar.set_anchors_preset(Control.PRESET_FULL_RECT); akar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(akar)
	_buat_hud(); _buat_panel(); _buat_judul()
	atas = Control.new(); atas.mouse_filter = Control.MOUSE_FILTER_IGNORE; atas.set_anchors_preset(Control.PRESET_FULL_RECT); akar.add_child(atas)
	pesan = Gaya.label("", 42, 700, Gaya.KERTAS, true)
	pesan.add_theme_stylebox_override("normal", Gaya.kotak(Color(Gaya.TINTA, 0.92), 30, 0, Color.BLACK, 36))
	pesan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pesan.modulate.a = 0
	akar.add_child(pesan)
	get_viewport().size_changed.connect(_tata)
	_tata()
	await ke_judul()

func _atur(k: String, baku: Variant) -> Variant: return cfg.get_value("s", k, baku)
func _setel(k: String, v: Variant): cfg.set_value("s", k, v); cfg.save(SETELAN)

# --- Tata letak ---
func _lebar_layar() -> bool:
	var u := get_viewport().get_visible_rect().size
	return u.x > u.y
func _aman() -> float:
	if OS.get_name() != "Android": return 24
	var s := DisplayServer.get_display_safe_area().position.y
	return 24 + s * get_viewport().get_visible_rect().size.y / maxf(1, DisplayServer.window_get_size().y)

func _tata():
	var u := get_viewport().get_visible_rect().size
	var am := _aman()
	if _lebar_layar():
		hud.position = Vector2(24, am); hud.size = Vector2(minf(u.x - 1128, 1400), 110)
		panel.size = Vector2(1080, 0); panel.position = Vector2(u.x - 1104, u.y - panel.get_combined_minimum_size().y - 24)
		judul.position = Vector2(u.x - 1104, maxf(24, (u.y - 1750) / 2)); judul.size = Vector2(1080, minf(u.y - 48, 1750))
	else:
		hud.position = Vector2(24, am); hud.size = Vector2(u.x - 48, 110)
		panel.size = Vector2(minf(u.x, 1300), 0)
		panel.position = Vector2((u.x - panel.size.x) / 2, u.y - panel.get_combined_minimum_size().y)
		judul.size = Vector2(minf(u.x, 1200), u.y - am); judul.position = Vector2((u.x - judul.size.x) / 2, am)
	pesan.size = Vector2(minf(u.x - 160, 920), 0)
	pesan.position = Vector2(((u.x - 1128 if _lebar_layar() else u.x) - pesan.size.x) / 2, am + 140)
	if layar == SOAL and kata >= 0: _bidik(0.4)
	elif g: _pandang_kota(0.4)

func _isi(k: Container, jarak := 16) -> void: k.add_theme_constant_override("separation", jarak)

func _buat_hud():
	hud = HBoxContainer.new(); _isi(hud, 14); hud.visible = false; akar.add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(Gaya.tombol("Menu", Gaya.KERTAS, _menu, 36, 100))
	var k := PanelContainer.new(); k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k.add_theme_stylebox_override("panel", Gaya.kotak(Gaya.KERTAS, 22, 8, Gaya.GARIS, 24)); hud.add_child(k)
	var v := VBoxContainer.new(); _isi(v, 6); v.alignment = BoxContainer.ALIGNMENT_CENTER; k.add_child(v)
	l_maju = Gaya.label("", 32, 700); v.add_child(l_maju)
	l_maju.clip_text = true
	bar = ProgressBar.new(); bar.show_percentage = false; bar.custom_minimum_size.y = 14; bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Gaya.kotak(Gaya.GARIS, 7, 0, Color.BLACK, 0))
	bar.add_theme_stylebox_override("fill", Gaya.kotak(Gaya.HIJAU, 7, 0, Color.BLACK, 0)); v.add_child(bar)
	b_lihat = Gaya.tombol("Lihat kota", Gaya.KUNING, func(): suara.putar("pilih"); ke_kota(), 36, 100); hud.add_child(b_lihat)

func _buat_panel():
	panel = PanelContainer.new(); panel.visible = false; akar.add_child(panel)
	var s := Gaya.kotak(Gaya.KERTAS, 36, 0, Color.BLACK, 24); s.content_margin_top = 22; s.content_margin_bottom = 30
	panel.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new(); _isi(v, 14); panel.add_child(v)
	var kep := HBoxContainer.new(); _isi(kep, 12); v.add_child(kep)
	kep.add_child(Gaya.tombol("Sebelum", Gaya.GARIS, func(): _loncat(-1), 30, 84))
	var t := VBoxContainer.new(); _isi(t, -4); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kep.add_child(t)
	l_kepala = Gaya.label("", 40, 800, Gaya.MERAH, true); t.add_child(l_kepala)
	l_kat = Gaya.label("", 28, 500, Gaya.PUDAR, true); t.add_child(l_kat)
	kep.add_child(Gaya.tombol("Berikut", Gaya.GARIS, func(): _loncat(1), 30, 84))
	l_soal = Gaya.label("", 46, 600, Gaya.TINTA, true)
	l_soal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l_soal.custom_minimum_size = Vector2(0, 176)
	l_soal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; v.add_child(l_soal)
	petak.custom_minimum_size = Vector2(0, 104); v.add_child(petak)
	petak.dipilih.connect(func(i): if rahasia < 0: kursor = i; _segar())
	l_bantu = Gaya.label("", 32, 600, Gaya.HIJAU, true); l_bantu.custom_minimum_size.y = 42; v.add_child(l_bantu)
	var b := HBoxContainer.new(); _isi(b, 12); v.add_child(b)
	b_kopi = Gaya.tombol("", Color("c99a6b"), _kopi, 32, 92); b_warung = Gaya.tombol("", Color("9cc5b4"), _warung, 32, 92)
	b_rahasia = Gaya.tombol("Kata rahasia", Color("f0a899"), _buka_rahasia, 32, 92)
	for x in [b_kopi, b_warung, b_rahasia]: x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_child(x)
	var kb := VBoxContainer.new(); _isi(kb, 10); v.add_child(kb)
	for brs in ["QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM<"]:
		var h := HBoxContainer.new(); _isi(h, 8); h.alignment = BoxContainer.ALIGNMENT_CENTER; kb.add_child(h)
		for c in brs:
			var k := Gaya.tombol("Hapus" if c == "<" else c, Color.WHITE if c != "<" else Gaya.GARIS, func(): _ketik(c), 34 if c == "<" else 50, 122)
			k.button_down.connect(func(): suara.putar("ketik"))
			for sb in ["normal", "hover", "pressed"]:
				var q: StyleBoxFlat = k.get_theme_stylebox(sb); q.content_margin_left = 0; q.content_margin_right = 0
			k.custom_minimum_size.x = 95 if c != "<" else 200
			h.add_child(k)
	panel.minimum_size_changed.connect(func(): if panel.visible: _tata_panel.call_deferred())

func _tata_panel():
	var u := get_viewport().get_visible_rect().size
	panel.size.y = 0
	panel.position.y = u.y - panel.get_combined_minimum_size().y - (24.0 if _lebar_layar() else 0.0)

func _buat_judul():
	judul = Control.new(); judul.mouse_filter = Control.MOUSE_FILTER_IGNORE; akar.add_child(judul)

func _isi_judul():
	for c in judul.get_children(): c.queue_free()
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; _isi(v, 0); judul.add_child(v)
	var jd := HBoxContainer.new(); jd.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(jd); _isi(jd, 8)
	jd.custom_minimum_size.y = 330; jd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := [Gaya.MERAH, Gaya.HIJAU, Gaya.KUNING, Color("5a6fb0")]
	var kolom := VBoxContainer.new(); _isi(kolom, 10); kolom.alignment = BoxContainer.ALIGNMENT_CENTER; jd.add_child(kolom)
	for t in ["KOTA", "KATA"]:
		var h := HBoxContainer.new(); _isi(h, 10); kolom.add_child(h)
		for i in 4:
			var p := PanelContainer.new(); p.custom_minimum_size = Vector2(134, 142)
			p.add_theme_stylebox_override("panel", Gaya.kotak(Gaya.KERTAS, 16, 16, w[(i + (1 if t == "KATA" else 0)) % 4], 0)); h.add_child(p)
			var l := Gaya.label(t[i], 104, 800, Gaya.TINTA, true); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; p.add_child(l)
	var sela := Control.new(); sela.size_flags_vertical = Control.SIZE_EXPAND_FILL; sela.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(sela)
	var k := PanelContainer.new(); var s := Gaya.kotak(Gaya.KERTAS, 36, 0, Color.BLACK, 32); s.content_margin_top = 30; s.content_margin_bottom = 40
	k.add_theme_stylebox_override("panel", s); v.add_child(k)
	var d := VBoxContainer.new(); _isi(d, 18); k.add_child(d)
	if g and g.isi.size() > 0 and not _contoh:
		d.add_child(Gaya.tombol("Lanjutkan kotamu: %d dari %d kata" % [g.terisi(), g.jumlah], Gaya.HIJAU, _lanjut, 42, 130, Gaya.KERTAS))
		d.add_child(Gaya.label("atau bangun kota baru", 34, 600, Gaya.PUDAR, true))
	else:
		d.add_child(Gaya.label("Mau membangun kota sebesar apa?", 46, 800, Gaya.TINTA, true))
	var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 16); gr.add_theme_constant_override("v_separation", 16); d.add_child(gr)
	for i in 4:
		var n: int = UKURAN[i][0]
		var b := Gaya.tombol("", w[i].lightened(0.35), func(): _pilih_baru(n), 40, 210)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gr.add_child(b)
		var q := VBoxContainer.new(); q.set_anchors_preset(Control.PRESET_FULL_RECT); q.alignment = BoxContainer.ALIGNMENT_CENTER; q.mouse_filter = Control.MOUSE_FILTER_IGNORE; _isi(q, -14); b.add_child(q)
		q.add_child(Gaya.label(str(n), 92, 800, Gaya.TINTA, true))
		q.add_child(Gaya.label("pertanyaan", 32, 600, Gaya.TINTA, true))
		var rk: Array = _atur("rekor%d" % n, [])
		var ket := Gaya.label(UKURAN[i][1] if rk.is_empty() else "%s, rekor %s" % [UKURAN[i][1], ribu(rk[0].nilai)], 28, 500, Gaya.TINTA, true)
		q.add_theme_constant_override("separation", -8); q.add_child(ket)
	var pm := HBoxContainer.new(); _isi(pm, 12); d.add_child(pm)
	var nm: String = _atur("nama", "")
	for x in [Gaya.tombol("Isi nama pemain" if nm == "" else "Pemain: " + nm, Gaya.KUNING, func(): suara.putar("pilih"); _tanya_nama(_isi_judul), 32, 92),
			Gaya.tombol("Papan rekor", Gaya.KUNING, func(): suara.putar("pilih"); _papan_rekor(50), 32, 92)]:
		x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; pm.add_child(x)
	var o := HBoxContainer.new(); _isi(o, 12); d.add_child(o)
	for x in _tombol_setelan(): o.add_child(x)

func _tombol_setelan() -> Array:
	var a := []
	for x in [["musik", "Musik", true], ["suara", "Suara", true], ["tenang", "Mode tenang", false]]:
		var b: Button
		var teks := func(): return "%s: %s" % [x[1], "ya" if _atur(x[0], x[2]) else "tidak"]
		b = Gaya.tombol(teks.call(), Gaya.GARIS, func():
			_setel(x[0], not _atur(x[0], x[2]))
			b.text = teks.call()
			_terapkan(), 30, 88)
		b.pressed.connect(func(): b.text = teks.call())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.append(b)
	return a

func _terapkan():
	suara.hidup = _atur("suara", true); suara.musik(_atur("musik", true)); kam.tenang = _atur("tenang", false)
	if layar == SOAL and kata >= 0: _bidik(0.5)
	else: _pandang_kota(0.5)

func _waktu(d: float) -> String:
	var m := int(d) / 60
	return "%d jam %d mnt" % [m / 60, m % 60] if m >= 60 else "%d mnt %d dtk" % [m, int(d) % 60]

# --- Alur ---
var _contoh := false
func ke_judul():
	layar = JUDUL
	kata = -1; rahasia = -1
	hud.visible = false; panel.visible = false; judul.visible = true
	_kosongkan_atas()
	if g == null or _contoh:
		g = Permainan.muat()
		_contoh = g == null
		if _contoh:
			# Belum ada kota: tampilkan kota contoh yang sudah jadi di belakang judul.
			var p: Dictionary = await Penyusun.new().susun(50, randi() % 100000, {})
			g = Permainan.new(); g.mulai(p)
			for i in g.jumlah: if i % 5 != 4: for c in g.sel_kata(i): g.isi[c] = g.benar[c]
			for i in g.rahasia_isi.size(): g.rahasia_isi[i] = g.papan.rahasia[i].j if i != 2 else ""
		kota.bangun(g)
		if _contoh: kota.hari = 0.32; kota.hari_ke = 0.32
	else: kota.segarkan()
	kota.tegak_ke = 1
	_isi_judul()
	_pandang_kota(1.4)

func _lanjut():
	suara.putar("pilih"); suara.musik(_atur("musik", true))
	judul.visible = false
	ke_kota()

## Ribuan dipisah titik: 1234 menjadi 1.234.
static func ribu(n: int) -> String:
	var t := str(n)
	for i in range(t.length() - 3, 0, -3): t = t.insert(i, ".")
	return t

## Kotak nama dengan papan ketik sendiri, karena papan ketik bawaan HP tidak selalu muncul di web.
func _tanya_nama(lalu: Callable):
	var v := _kotak_atas("Siapa nama pemainnya?")
	var isi := [_atur("nama", "")]
	var l := Gaya.label("", 72, 800, Gaya.MERAH, true); l.custom_minimum_size.y = 110; v.add_child(l)
	v.add_child(Gaya.label("Nama panggilan saja, 2 sampai 12 huruf atau angka", 30, 500, Gaya.PUDAR, true))
	var simpan := Gaya.tombol("Simpan", Gaya.HIJAU, func():
		_setel("nama", isi[0].strip_edges()); suara.putar("bangun"); _kosongkan_atas(); lalu.call(), 42, 120, Gaya.KERTAS)
	var segar := func():
		l.text = isi[0] + "_" if isi[0].length() < 12 else isi[0]
		simpan.disabled = isi[0].strip_edges().length() < 2
	_nama_ketik = func(h: String):
		if h == "OK":
			if not simpan.disabled: simpan.pressed.emit()
			return
		isi[0] = isi[0].left(-1) if h == "<" else Nilai.rapikan(isi[0] + h)
		segar.call()
	for brs in ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM<"]:
		var h := HBoxContainer.new(); _isi(h, 7); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
		for c in brs:
			var k := Gaya.tombol("Hapus" if c == "<" else c, Color.WHITE if c != "<" else Gaya.GARIS, func(): suara.putar("ketik"); _nama_ketik.call(c), 30 if c == "<" else 44, 104)
			for sb in ["normal", "hover", "pressed"]:
				var q: StyleBoxFlat = k.get_theme_stylebox(sb); q.content_margin_left = 0; q.content_margin_right = 0
			k.custom_minimum_size.x = 76 if c != "<" else 160
			h.add_child(k)
	v.add_child(Gaya.tombol("Spasi", Color.WHITE, func(): suara.putar("ketik"); _nama_ketik.call(" "), 34, 90))
	v.add_child(simpan)
	v.add_child(Gaya.tombol("Batal", Gaya.GARIS, _kosongkan_atas, 36, 100))
	segar.call()

func _papan_rekor(n: int):
	var v := _kotak_atas("Papan rekor")
	var tb := HBoxContainer.new(); _isi(tb, 12); v.add_child(tb)
	for u in UKURAN:
		var m: int = u[0]
		var b := Gaya.tombol(str(m), Gaya.KUNING if m == n else Gaya.GARIS, func(): suara.putar("pilih"); _papan_rekor(m), 40, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tb.add_child(b)
	var rk: Array = _atur("rekor%d" % n, [])
	if rk.is_empty():
		var lama: int = _atur("skor%d" % n, -1)
		var k := Gaya.label("Belum ada rekor untuk kota %d pertanyaan." % n + ("" if lama < 0 else " Sebelum ada nilai huruf, terbaikmu %d kata benar." % lama), 36, 500, Gaya.PUDAR, true)
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; k.custom_minimum_size.y = 160; k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; v.add_child(k)
	else:
		var gr := GridContainer.new(); gr.columns = 4; gr.add_theme_constant_override("h_separation", 22); gr.add_theme_constant_override("v_separation", 6); v.add_child(gr)
		for i in rk.size():
			var r: Dictionary = rk[i]
			var w := Gaya.MERAH if i == 0 else Gaya.TINTA
			var a := Gaya.label("%d. %s" % [i + 1, r.nama], 36, 700, w); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gr.add_child(a)
			gr.add_child(Gaya.label(ribu(r.nilai), 36, 800, w))
			gr.add_child(Gaya.label("%d benar" % r.benar, 30, 500, Gaya.PUDAR))
			gr.add_child(Gaya.label("%d mnt" % ceili(r.detik / 60.0), 30, 500, Gaya.PUDAR))
	v.add_child(Gaya.tombol("Cara penilaian", Gaya.KUNING, func(): suara.putar("pilih"); _cara_nilai(func(): _papan_rekor(n)), 38, 105))
	v.add_child(Gaya.tombol("Tutup", Gaya.GARIS, _kosongkan_atas, 40, 110))

func _cara_nilai(kembali: Callable):
	var v := _kotak_atas("Cara penilaian")
	var al := HFlowContainer.new(); al.alignment = FlowContainer.ALIGNMENT_CENTER; al.add_theme_constant_override("h_separation", 8); al.add_theme_constant_override("v_separation", 8); v.add_child(al)
	for n in Nilai.KELOMPOK:
		for h in Nilai.KELOMPOK[n]:
			var p := PanelContainer.new(); p.custom_minimum_size = Vector2(84, 92)
			p.add_theme_stylebox_override("panel", Gaya.kotak(Color.WHITE, 12, 6, Gaya.GARIS, 8)); al.add_child(p)
			var a := Gaya.label(h, 46, 800); p.add_child(a)
			var b := Gaya.label(str(n), 26, 700, Gaya.MERAH); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; b.size_flags_vertical = Control.SIZE_FILL; p.add_child(b)
	for t in ["Nilai kata adalah jumlah nilai hurufnya, dikali tingkat: Kampung 1, Pasar 2, Kantor 3, Menara 4.",
			"Huruf di persilangan dihitung untuk kedua kata. Kata yang salah bernilai 0, tanpa pengurangan.",
			"Huruf yang dibuka dengan kopi bernilai 0. Kata yang ditanyakan ke warung bernilai setengah.",
			"Nilai baru dihitung setelah jawaban diserahkan. Kalau nilainya sama, yang lebih cepat di atas."]:
		var l := Gaya.label(t, 34, 500); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	v.add_child(Gaya.tombol("Kembali", Gaya.GARIS, kembali, 40, 110))

func _pilih_baru(n: int):
	if _atur("nama", "") == "": suara.putar("pilih"); _tanya_nama(func(): _pilih_baru(n)); return
	suara.putar("pilih"); suara.musik(_atur("musik", true))
	if not _contoh and g and g.isi.size() > 0:
		var v := _kotak_atas("Bongkar kota lama?")
		var l := Gaya.label("Kota yang sekarang (%d dari %d kata) akan hilang dan diganti kota baru." % [g.terisi(), g.jumlah], 38, 500, Gaya.TINTA, true)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
		v.add_child(Gaya.tombol("Ya, bangun %d kata baru" % n, Gaya.MERAH, func(): _baru(n), 40, 120, Gaya.KERTAS))
		v.add_child(Gaya.tombol("Batal", Gaya.GARIS, _kosongkan_atas, 40, 110))
	else: _baru(n)

func _baru(n: int):
	if sibuk: return
	sibuk = true
	_kosongkan_atas()
	var v := _kotak_atas("Menyusun kota")
	var p := ProgressBar.new(); p.custom_minimum_size.y = 28; p.show_percentage = false; p.max_value = 1; v.add_child(p)
	p.add_theme_stylebox_override("background", Gaya.kotak(Gaya.GARIS, 14, 0, Color.BLACK, 0)); p.add_theme_stylebox_override("fill", Gaya.kotak(Gaya.MERAH, 14, 0, Color.BLACK, 0))
	await get_tree().process_frame
	await get_tree().process_frame
	var r: Dictionary = _atur("riwayat", {})
	var d := {}
	while d.is_empty():
		d = await Penyusun.new().susun(n, randi() % 1000000, r, func(x):
			p.value = x
			await get_tree().process_frame, _atur("sidik", ""))
	var ke: int = int(_atur("main", 0)) + 1
	for w in d.kata: r[w.j] = ke
	cfg.set_value("s", "main", ke); cfg.set_value("s", "sidik", d.sidik); _setel("riwayat", r)
	g = Permainan.new(); g.mulai(d); _contoh = false
	kota.bangun(g)
	g.simpan()
	_kosongkan_atas()
	judul.visible = false
	sibuk = false
	ke_kota()
	kabari("Ketuk kotak mana saja untuk membuka pertanyaannya", 4)

func ke_kota():
	layar = KOTA; kata = -1; rahasia = -1
	panel.visible = false; hud.visible = true; b_lihat.visible = false
	kota.tegak_ke = 1; kota.segarkan()
	_hud(); _pandang_kota(1.2)

func _pandang_kota(lama: float):
	if g == null: return
	var W: float = g.papan.w; var H: float = g.papan.h
	var lb := _lebar_layar()
	var gs := Vector2.ZERO
	var bebas := Vector2(0.96, 0.86)
	var u := get_viewport().get_visible_rect().size
	if layar == JUDUL:
		if lb: gs.x = -1104 / u.x; bebas.x = 1 - 1104 / u.x
		else: gs.y = 0.1; bebas = Vector2(1.0, 0.42)
	elif layar == TAMAT:
		if lb: gs.x = -0.4; bebas.x = 0.6
		else: gs.y = 0.42; bebas.y = 0.45
	kam.terbang({"s": Vector3(W / 2, 0, H / 2), "j": kam.jarak_muat(Vector2(W + 12, H + 10), 55, bebas), "a": 80.0 if kam.tenang else 55.0,
		"t": 0.0 if kam.tenang else (-24.0 if layar == JUDUL else -12.0), "g": gs}, lama)

## Kamera ke kata terpilih. Papan miring mengikuti letak kata: dari kiri, kanan, jauh, atau dekat.
func _bidik(lama := 0.9):
	var s := g.sel_kata(kata)
	var a := Vector2(s[0]); var z := Vector2(s[-1]) + Vector2.ONE
	var t := (a + z) / 2
	var n := Vector2(t.x / g.papan.w, t.y / g.papan.h) * 2 - Vector2.ONE
	var u := get_viewport().get_visible_rect().size
	var sudut := 88.0 if kam.tenang else 65.0 + n.y * 8
	var gs: Vector2; var bebas: Vector2
	if _lebar_layar():
		gs = Vector2(-1104 / u.x, -0.05); bebas = Vector2(1 - 1150 / u.x, 0.8)
	else:
		var dari := _aman() + 130
		var ke := panel.position.y
		gs = Vector2(0, 1 - (dari + ke) / u.y); bebas = Vector2(0.94, (ke - dari) / u.y * 0.9)
	var luas := Vector2(maxf(z.x - a.x + 1.4, 9), maxf(z.y - a.y + 1.4, 6))
	kam.terbang({"s": Vector3(t.x, 0, t.y), "j": kam.jarak_muat(luas, sudut, bebas), "a": sudut, "t": 0.0 if kam.tenang else n.x * 20, "g": gs}, lama)

func pilih(w: int, k := -1):
	var baru := w != kata or layar != SOAL
	layar = SOAL; kata = w; rahasia = -1
	var s := g.sel_kata(w)
	if k < 0:
		k = 0
		for i in s.size(): if not g.isi.has(s[i]): k = i; break
	kursor = k
	panel.visible = true; b_lihat.visible = true
	kota.tegak_ke = 0.12
	_segar()
	if baru:
		await get_tree().process_frame
		if layar != SOAL: return
		_tata_panel()
		_bidik()

func _segar():
	_hud()
	if layar != SOAL: return
	if rahasia >= 0:
		var r: Dictionary = g.papan.rahasia[rahasia]
		var h := g.huruf_rahasia(rahasia)
		var tb: String = g.rahasia_isi[rahasia]
		l_kepala.text = "KATA RAHASIA"
		l_kat.text = "%s, %d huruf" % [nama_distrik(rahasia), r.j.length()]
		l_soal.add_theme_font_size_override("font_size", 39)
		l_soal.text = "Isi kotak berlingkar merah di distrik ini, lalu susun huruf-hurufnya jadi satu kata."
		l_bantu.text = "Belum ada huruf di lingkaran" if h.is_empty() else "Huruf di lingkaran: " + " ".join(h)
		var a := []
		for i in r.j.length(): a.append([tb[i] if i < tb.length() else "", false])
		petak.atur(a, mini(tb.length(), r.j.length() - 1))
		b_kopi.visible = false; b_warung.visible = false; b_rahasia.text = "Kembali ke soal"; b_rahasia.disabled = false
		return
	var w: Dictionary = g.papan.kata[kata]
	l_kepala.text = "%d %s" % [w.n, "MENDATAR" if w.d == 0 else "MENURUN"]
	l_kat.text = "%s, %d huruf, %s" % [w.g, w.j.length(), Bank.SUSAH[kota.tingkat(w.k)]]
	l_soal.text = w.s
	l_soal.add_theme_font_size_override("font_size", 46 if w.s.length() < 62 else 39)
	l_bantu.text = "Kata Warung, hurufnya: " + " ".join(g.buka_acak[kata].split("")) if g.buka_acak.has(kata) else ""
	var a := []
	for c in g.sel_kata(kata): a.append([g.isi.get(c, ""), g.kunci.has(c)])
	petak.atur(a, kursor)
	var terbuka: bool = g.sel_kata(kata).all(func(c): return g.kunci.has(c))
	b_kopi.visible = true; b_warung.visible = true
	b_kopi.text = "Buka huruf (%d kopi)" % g.kopi; b_kopi.disabled = terbuka or g.kopi < 1
	b_warung.text = "Tanya warung (%d)" % g.warung; b_warung.disabled = g.warung < 1 or g.buka_acak.has(kata)
	b_rahasia.text = "Kata rahasia"; b_rahasia.disabled = g.papan.rahasia[w.k].j == ""
	kota.segarkan(kata, kursor)

func _hud():
	bar.max_value = g.jumlah; bar.value = g.terisi()
	var t := "%d dari %d kata" % [g.terisi(), g.jumlah]
	if layar == SOAL: t = "%s: %s" % [nama_distrik(rahasia if rahasia >= 0 else g.papan.kata[kata].k), t]
	l_maju.text = t

func nama_distrik(k: int) -> String:
	var n: int = g.papan.pusat.size() / 4
	var s: String = Bank.TINGKAT[k * 4 / g.papan.pusat.size()]
	return s if n == 1 else "%s %d" % [s, k % n + 1]

func _loncat(d: int):
	suara.putar("pilih")
	if rahasia >= 0: rahasia = -1; _segar(); return
	for i in range(1, g.jumlah + 1):
		var w := posmod(kata + d * i, g.jumlah)
		if not g.penuh(w): pilih(w); return
	pilih(posmod(kata + d, g.jumlah), 0)

func _ketik(h: String):
	if layar != SOAL or atas.get_child_count() > 0: return
	if rahasia >= 0:
		var j: String = g.papan.rahasia[rahasia].j
		var dulu := g.rahasia_penuh(rahasia)
		var tb: String = g.rahasia_isi[rahasia]
		if h == "<": tb = tb.left(-1)
		elif tb.length() < j.length(): tb += h
		g.rahasia_isi[rahasia] = tb
		if g.rahasia_penuh(rahasia) != dulu:
			kota.tugu(rahasia, not dulu)
			if not dulu: suara.putar("bangun"); kabari("Tugu %s berdiri" % nama_distrik(rahasia))
		_simpan = 1.0
		_segar(); return
	var s := g.sel_kata(kata)
	if h == "<":
		if (not g.isi.has(s[kursor]) or g.kunci.has(s[kursor])) and kursor > 0:
			kursor -= 1
			while kursor > 0 and g.kunci.has(s[kursor]): kursor -= 1
		g.tulis(s[kursor], "")
	else:
		if g.kunci.has(s[kursor]):
			for i in range(kursor, s.size()): if not g.kunci.has(s[i]): kursor = i; break
		var kosong := not g.isi.has(s[kursor])
		g.tulis(s[kursor], h)
		_maju(s, kosong)
	_simpan = 1.0
	_bangun()

## Mengisi kotak kosong: loncat ke kotak kosong berikutnya. Mengganti huruf: maju satu kotak.
func _maju(s: Array, kosong: bool):
	if kosong:
		for i in range(kursor + 1, s.size()): if not g.isi.has(s[i]): kursor = i; return
		for i in s.size(): if not g.isi.has(s[i]): kursor = i; return
	for i in range(kursor + 1, s.size()): if not g.kunci.has(s[i]): kursor = i; return

## Gedung mengikuti kata yang terisi, benar atau tidak. Tidak ada petunjuk penilaian di sini.
func _bangun():
	var kena := {}
	for c in g.sel_kata(kata): for z in g.sel[c]: kena[z] = true
	var baru := kota.samakan(kena.keys())
	var hadiah := g.hadiah()
	_segar()
	if baru.is_empty(): return
	suara.putar("bangun")
	g.simpan(); _simpan = -1
	if g.semua_terisi(): _tawarkan(); return
	var teks := ""
	for w in baru:
		var k: int = g.papan.kata[w].k
		if g.distrik_penuh(k): suara.putar("distrik"); teks = "Distrik %s sudah terisi penuh" % nama_distrik(k)
	if teks == "" and hadiah > 0: teks = "%d kata terisi, dapat tambahan bantuan" % g.terisi()
	if teks != "": kabari(teks)
	# Gedungnya berdiri sebentar, lalu rata lagi supaya huruf mudah dibaca.
	kota.tegak_ke = 0.8
	var ini := kata
	await get_tree().create_timer(1.4).timeout
	if layar == SOAL and (kata == ini or kota.tegak_ke > 0.5): kota.tegak_ke = 0.12

func _tawarkan():
	var penuh := g.semua_terisi()
	var v := _kotak_atas("Semua kotak terisi" if penuh else "Serahkan sekarang?")
	var l := Gaya.label("Sudah yakin dengan jawabanmu? Setelah diserahkan, jawaban dinilai dan tidak bisa diubah lagi." if penuh
		else "Baru %d dari %d kata terisi. Setelah diserahkan, jawaban dinilai dan tidak bisa diubah lagi." % [g.terisi(), g.jumlah], 38, 500, Gaya.TINTA, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	v.add_child(Gaya.tombol("Serahkan jawaban", Gaya.HIJAU, _serahkan, 42, 125, Gaya.KERTAS))
	v.add_child(Gaya.tombol("Periksa lagi sendiri", Gaya.GARIS, func():
		_kosongkan_atas()
		if layar == SOAL: kota.tegak_ke = 0.12
		if penuh: kabari("Kalau sudah yakin, buka Menu lalu Serahkan jawaban", 4), 42, 115))

func _kopi():
	var c = g.minum_kopi(kata, g.sel_kata(kata)[kursor])
	if c == null: return
	suara.putar("pilih")
	if g.dipakai == 1: kabari("Huruf dari kopi bernilai 0", 3)
	kursor = g.sel_kata(kata).find(c)
	_maju(g.sel_kata(kata), true); g.simpan(); _bangun()

func _warung():
	if g.tanya_warung(kata) == "": return
	suara.putar("pilih"); g.simpan(); _segar()
	if g.buka_acak.size() == 1: kabari("Kata yang ditanyakan ke warung bernilai setengah", 3)

func _buka_rahasia():
	suara.putar("pilih")
	rahasia = -1 if rahasia >= 0 else g.papan.kata[kata].k
	_segar()

func kabari(t: String, lama := 2.4):
	pesan.text = t; _tata_pesan()
	if _tw_pesan: _tw_pesan.kill()
	_tw_pesan = create_tween()
	_tw_pesan.tween_property(pesan, "modulate:a", 1.0, 0.2)
	_tw_pesan.tween_interval(lama)
	_tw_pesan.tween_property(pesan, "modulate:a", 0.0, 0.4)
func _tata_pesan(): pesan.size.y = 0

# --- Lapisan atas ---
func _kosongkan_atas():
	_b_tahan = null; _tahan = -1; _mundur = -1; _nama_ketik = Callable()
	for c in atas.get_children(): atas.remove_child(c); c.queue_free()

func _kotak_atas(t: String, gelap := 0.5) -> VBoxContainer:
	_kosongkan_atas()
	var r := ColorRect.new(); r.color = Color(0.05, 0.1, 0.12, gelap); r.set_anchors_preset(Control.PRESET_FULL_RECT); atas.add_child(r)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; atas.add_child(c)
	var p := PanelContainer.new(); p.custom_minimum_size.x = 920
	var s := Gaya.kotak(Gaya.KERTAS, 36, 0, Color.BLACK, 40); s.content_margin_top = 36; s.content_margin_bottom = 44
	p.add_theme_stylebox_override("panel", s); c.add_child(p)
	var v := VBoxContainer.new(); _isi(v, 20); p.add_child(v)
	v.add_child(Gaya.label(t, 56, 800, Gaya.TINTA, true))
	return v

func _menu():
	suara.putar("pilih")
	var v := _kotak_atas("Kota Kata")
	v.add_child(Gaya.tombol("Lanjut main", Gaya.HIJAU, _kosongkan_atas, 42, 120, Gaya.KERTAS))
	v.add_child(Gaya.tombol("Daftar pertanyaan", Gaya.KUNING, _daftar, 42, 120))
	v.add_child(Gaya.tombol("Serahkan jawaban", Color("9cc5b4"), func(): suara.putar("pilih"); _tawarkan(), 42, 120))
	v.add_child(Gaya.tombol("Cara penilaian", Gaya.KUNING, func(): suara.putar("pilih"); _cara_nilai(_menu), 42, 120))
	v.add_child(Gaya.tombol("Ke layar awal", Gaya.GARIS, func(): g.simpan(); ke_judul(), 42, 120))
	var h := HBoxContainer.new(); _isi(h, 12); v.add_child(h)
	for x in _tombol_setelan(): h.add_child(x)
	_b_tahan = Gaya.tombol("Tahan untuk membongkar kota", Gaya.MERAH, func(): pass, 38, 120, Gaya.KERTAS)
	_b_tahan.button_down.connect(func(): _tahan = 0.0)
	_b_tahan.button_up.connect(func(): _tahan = -1.0; if _b_tahan: _b_tahan.text = "Tahan untuk membongkar kota")
	v.add_child(_b_tahan)

func _bongkar():
	_simpan = -1; _baca_kunci = false
	Permainan.hapus(); g = null
	ke_judul()

func _daftar():
	suara.putar("pilih")
	var v := _kotak_atas("Daftar pertanyaan")
	var s := ScrollContainer.new(); s.custom_minimum_size = Vector2(840, minf(1400, get_viewport().get_visible_rect().size.y - 560)); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s)
	var d := VBoxContainer.new(); _isi(d, 8); d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(d)
	var k := -1
	for i in g.jumlah:
		var w: Dictionary = g.papan.kata[i]
		if w.k != k:
			k = w.k
			d.add_child(Gaya.label("%s, %s" % [nama_distrik(k), Bank.SUSAH[kota.tingkat(k)]], 38, 800, Gaya.MERAH))
		var b := Gaya.tombol("%d %s. %s" % [w.n, "datar" if w.d == 0 else "turun", w.s if g.tulisan(i).count("_") == w.j.length() else "%s: %s" % [g.tulisan(i), w.s]],
			Color("fbe3a8") if g.penuh(i) else Color.WHITE, func(): _kosongkan_atas(); pilih(i), 32, 84)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_override("font", Gaya.huruf(500)); b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.add_child(b)
	v.add_child(Gaya.tombol("Tutup", Gaya.GARIS, _kosongkan_atas, 40, 110))

## Satu-satunya saat jawaban dinilai.
func _serahkan():
	_kosongkan_atas()
	_simpan = -1
	layar = TAMAT; panel.visible = false; hud.visible = false; rahasia = -1
	kota.tegak_ke = 1; kota.segarkan()
	_pandang_kota(2.4)
	suara.putar("distrik")
	Permainan.hapus()
	var h := g.nilai()
	var skor := h.count(true)
	var kunci := "rekor%d" % g.jumlah
	var rk: Array = _atur(kunci, []).duplicate()
	var nama: String = _atur("nama", "")
	_urutan = Nilai.masuk(rk, {"nama": nama if nama != "" else "PEMAIN", "nilai": g.total(h), "benar": skor, "detik": g.detik, "tanggal": Time.get_date_string_from_system()})
	if _urutan > 0: _setel(kunci, rk)
	await get_tree().create_timer(2.8).timeout
	if layar != TAMAT: return
	kota.hari_ke = 1; kota.nilaikan(h)
	if skor < g.jumlah: suara.putar("kembang")
	await get_tree().create_timer(2.6).timeout
	if layar != TAMAT: return
	_hasil(h, true)
	_mundur = 30.0

func _hasil(h: Array, pertama: bool):
	_baca_kunci = false
	var skor := h.count(true)
	var v := _kotak_atas("Sempurna!" if skor == g.jumlah else ("Kotamu berdiri" if skor * 2 >= g.jumlah else "Kota yang nekat"), 0.15)
	var lu := get_viewport().get_visible_rect().size
	if _lebar_layar(): atas.get_child(1).offset_left = lu.x * 0.55
	else: atas.get_child(1).offset_top = lu.y * 0.4
	var ada: int = g.papan.rahasia.filter(func(x): return x.j != "").size()
	var kena: int = range(g.rahasia_isi.size()).filter(func(k): return g.rahasia_benar(k)).size()
	var tot := g.total(h)
	var ln := Gaya.label(ribu(tot), 120, 800, Gaya.MERAH, true); v.add_child(ln)
	if pertama:
		ln.text = "0"
		ln.create_tween().tween_method(func(x: float): ln.text = ribu(int(x)), 0.0, float(tot), 1.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	v.add_child(Gaya.label("Rekor baru kota %d" % g.jumlah if _urutan == 1 else ("Urutan %d di papan rekor kota %d" % [_urutan, g.jumlah] if _urutan > 1 else "nilai"), 38, 700, Gaya.HIJAU, true))
	for x in [["%d dari %d" % [skor, g.jumlah], "kata benar"], [_waktu(g.detik), "waktu bermain"],
			[str(g.dipakai), "bantuan dipakai"], ["%d dari %d" % [kena, ada], "kata rahasia tepat"]]:
		var b := HBoxContainer.new(); _isi(b, 20); v.add_child(b)
		var a := Gaya.label(x[0], 44, 800, Gaya.MERAH); a.custom_minimum_size.x = 340; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_child(a)
		b.add_child(Gaya.label(x[1], 38, 500))
	v.add_child(Gaya.tombol("Bangun kota baru", Gaya.HIJAU, _bongkar, 44, 125, Gaya.KERTAS))
	v.add_child(Gaya.tombol("Lihat kunci jawaban", Gaya.KUNING, func(): _kunci_jawaban(h), 40, 110))
	v.add_child(Gaya.tombol("Nikmati kotanya dulu", Gaya.GARIS, func():
		_kosongkan_atas()
		var b := Gaya.tombol("Bangun kota baru", Gaya.KUNING, _bongkar, 40, 110)
		atas.add_child(b); b.position = Vector2(24, _aman()), 40, 110))
	_l_mundur = Gaya.label("", 32, 500, Gaya.PUDAR, true); v.add_child(_l_mundur)

func _kunci_jawaban(h: Array):
	_baca_kunci = true
	suara.putar("pilih")
	var v := _kotak_atas("Kunci jawaban")
	var s := ScrollContainer.new(); s.custom_minimum_size = Vector2(840, minf(1400, get_viewport().get_visible_rect().size.y - 560)); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s)
	var d := VBoxContainer.new(); _isi(d, 14); d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(d)
	for lulus in [false, true]:
		if h.count(lulus) == 0: continue
		d.add_child(Gaya.label("Benar (%d)" % h.count(true) if lulus else "Belum tepat (%d)" % h.count(false), 40, 800, Gaya.HIJAU if lulus else Gaya.MERAH))
		for i in g.jumlah:
			if h[i] != lulus: continue
			var w: Dictionary = g.papan.kata[i]
			var t := "%s%s: %s" % [w.j, ", nilai %d" % g.nilai_kata(i) if lulus else "", w.s]
			if not lulus and g.tulisan(i).count("_") < w.j.length(): t += " (jawabanmu %s)" % g.tulisan(i)
			var l := Gaya.label(t, 33, 500); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.add_child(l)
	v.add_child(Gaya.tombol("Kembali ke hasil", Gaya.GARIS, func(): _hasil(h, false), 40, 110))

# --- Tiap bingkai ---
func _process(dt: float):
	if g == null: return
	_diam += dt
	if layar == JUDUL and not kam.tenang: kam.toleh = fposmod(kam.toleh + 180 + dt * 1.6, 360) - 180 if kam._t >= 1 else kam.toleh
	if layar in [KOTA, SOAL] and _diam < 120 and atas.get_child_count() == 0:
		if g.jalan(dt): kabari("Kopi baru datang, satu gelas"); _segar()
	if _simpan > 0:
		_simpan -= dt
		if _simpan <= 0: g.simpan()
	if _tahan >= 0:
		_tahan += dt
		if _b_tahan: _b_tahan.text = "Membongkar " + ".".repeat(int(_tahan * 4) + 1)
		if _tahan > 1.5: _tahan = -1; _bongkar(); return
	if _mundur > 0:
		_mundur -= dt
		_l_mundur.text = "Papan dibersihkan otomatis dalam %d detik" % ceili(_mundur)
		if _mundur <= 0: _bongkar(); return
	if layar == TAMAT and not kota.hasil.is_empty() and kota.hasil.count(true) * 2 >= g.jumlah:
		_letus -= dt
		if _letus <= 0 and kota.hari > 0.9:
			_letus = randf_range(0.35, 0.9); kota.letuskan()
			if randf() < 0.5: suara.putar("kembang")
	# Hemat baterai saat didiamkan; turunkan ketajaman 3D kalau HP keteteran.
	Engine.max_fps = 30 if _diam > 6 and layar != TAMAT else 60
	if _diam < 5 and Engine.get_frames_drawn() > 200:
		_lambat = _lambat + dt if Engine.get_frames_per_second() < 38 else 0.0
		var vp := get_viewport()
		if _lambat > 2.5 and vp.scaling_3d_scale > 0.55: vp.scaling_3d_scale -= 0.15; _lambat = 0

# --- Sentuhan di papan ---
func _unhandled_input(e: InputEvent):
	if g == null: return
	if e is InputEventKey and e.pressed: _papan_ketik(e); return
	if not layar in [KOTA, SOAL, TAMAT]: return
	if atas.get_child_count() > 0 and layar != TAMAT: return
	if e is InputEventScreenTouch:
		_diam = 0
		if e.pressed:
			_sentuh[e.index] = e.position
			if _sentuh.size() == 1: _awal = e.position; _geser = false
			else: _geser = true
		else:
			_sentuh.erase(e.index)
			if _sentuh.is_empty() and not _geser: _ketuk(e.position)
	elif e is InputEventScreenDrag:
		_diam = 0
		var lama: Vector2 = _sentuh.get(e.index, e.position)
		if _sentuh.size() >= 2:
			var lain := Vector2.ZERO
			for i in _sentuh: if i != e.index: lain = _sentuh[i]
			_perbesar(lama.distance_to(lain) / maxf(e.position.distance_to(lain), 1))
			if not kam.tenang: kam.toleh = clampf(kam.toleh + rad_to_deg((e.position - lain).angle_to(lama - lain)) * -1, -75, 75)
		elif _geser or e.position.distance_to(_awal) > 26:
			if not _geser: _geser = true
			_seret(lama, e.position)
		_sentuh[e.index] = e.position
	elif not DisplayServer.is_touchscreen_available() or _sentuh.is_empty(): _tetikus(e)

func _tetikus(e: InputEvent):
	if e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		_diam = 0
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _perbesar(0.9)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _perbesar(1.1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _awal = e.position; _geser = false
			elif not _geser: _ketuk(e.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_mask & 1:
		_diam = 0
		if e.position.distance_to(_awal) > 12: _geser = true
		if _geser: _seret(e.position - e.relative, e.position)

func _seret(a: Vector2, b: Vector2):
	kam.berhenti()
	var p := kam.tanah(a); var q := kam.tanah(b)
	if p == Vector3.INF or q == Vector3.INF: return
	kam.sasaran += (p - q).limit_length(12)
	kam.sasaran = Vector3(clampf(kam.sasaran.x, 0, g.papan.w), 0, clampf(kam.sasaran.z, 0, g.papan.h))

func _perbesar(k: float):
	kam.berhenti()
	kam.jarak = clampf(kam.jarak * k, 12, 260)

func _ketuk(p: Vector2):
	if layar == TAMAT: return
	var t := kam.tanah(p)
	if t == Vector3.INF: return
	var c := Vector2i(floori(t.x), floori(t.z))
	var luas := 3 if layar == KOTA else 1
	var pilihan = null; var dekat := 1e9
	for y in range(-luas, luas + 1): for x in range(-luas, luas + 1):
		var q := c + Vector2i(x, y)
		if g.sel.has(q):
			var d := Vector2(t.x, t.z).distance_to(Vector2(q) + Vector2(0.5, 0.5))
			if d < dekat: dekat = d; pilihan = q
	if pilihan == null or (layar == SOAL and dekat > 1.0): return
	suara.putar("pilih")
	var a: Array = g.sel[pilihan]
	var w: int = a[0]
	for z in a: if not g.penuh(z): w = z; break
	if layar == SOAL and a.size() > 1:
		if a.has(kata) and g.sel_kata(kata)[kursor] == pilihan: w = a[1] if a[0] == kata else a[0]
		elif a.has(kata): w = kata
	elif a.has(kata): w = kata
	pilih(w, g.sel_kata(w).find(pilihan))

func _papan_ketik(e: InputEventKey):
	_diam = 0
	if e.keycode == KEY_ESCAPE: _kembali(); return
	if _nama_ketik.is_valid():
		if e.keycode == KEY_BACKSPACE: _nama_ketik.call("<")
		elif e.keycode == KEY_ENTER: _nama_ketik.call("OK")
		elif e.unicode > 0: _nama_ketik.call(char(e.unicode))
		return
	if layar != SOAL: return
	if e.keycode == KEY_BACKSPACE: _ketik("<")
	elif e.keycode == KEY_ENTER: _loncat(1)
	elif e.keycode == KEY_TAB: _loncat(-1 if e.shift_pressed else 1)
	elif e.keycode in [KEY_LEFT, KEY_UP] and rahasia < 0: kursor = maxi(0, kursor - 1); _segar()
	elif e.keycode in [KEY_RIGHT, KEY_DOWN] and rahasia < 0: kursor = mini(g.sel_kata(kata).size() - 1, kursor + 1); _segar()
	elif e.unicode > 0:
		var h := char(e.unicode).to_upper()
		if h >= "A" and h <= "Z" and h.length() == 1: suara.putar("ketik"); _ketik(h)

func _kembali():
	if sibuk: return
	if _baca_kunci: _hasil(kota.hasil, false)
	elif layar == TAMAT: _bongkar()
	elif atas.get_child_count() > 0: _kosongkan_atas()
	elif rahasia >= 0: rahasia = -1; _segar()
	elif layar == SOAL: ke_kota()
	elif layar == KOTA: g.simpan(); ke_judul()
	elif OS.get_name() != "Web": get_tree().quit()

func _notification(n: int):
	if n == NOTIFICATION_WM_GO_BACK_REQUEST: _kembali()
	elif n in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST]:
		if g and not _contoh and not sibuk and layar in [KOTA, SOAL]: g.simpan()
