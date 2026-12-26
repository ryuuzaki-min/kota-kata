class_name Gaya extends RefCounted
## Warna, huruf, dan pabrik tombol: suasana buku TTS kertas koran.
const KERTAS := Color("f6efdc")
const TINTA := Color("23201c")
const PUDAR := Color("6f6757")
const MERAH := Color("cf4029")
const KUNING := Color("f2b63c")
const HIJAU := Color("2b7a78")
const GARIS := Color("d9cdae")
static var _huruf := {}

static func huruf(tebal := 500) -> Font:
	if not _huruf.has(tebal):
		var f := FontVariation.new()
		f.base_font = preload("res://aset/huruf/Bricolage.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): tebal, TextServerManager.get_primary_interface().name_to_tag("opsz"): 24}
		_huruf[tebal] = f
	return _huruf[tebal]

static func kotak(w: Color, jari := 24, bawah := 0, wb := Color.BLACK, isi := 20) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = w
	s.set_corner_radius_all(jari)
	s.border_width_bottom = bawah
	s.border_color = wb
	s.content_margin_left = isi; s.content_margin_right = isi
	s.content_margin_top = isi * 0.5; s.content_margin_bottom = isi * 0.5 + bawah
	return s

static func label(t: String, u := 40, tebal := 500, w := TINTA, tengah := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", huruf(tebal))
	l.add_theme_font_size_override("font_size", u)
	l.add_theme_color_override("font_color", w)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tengah: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func tombol(t: String, w: Color, aksi: Callable, u := 40, tinggi := 110, wt := TINTA) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, tinggi)
	b.add_theme_font_override("font", huruf(700))
	b.add_theme_font_size_override("font_size", u)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, wt)
	b.add_theme_color_override("font_disabled_color", Color(wt, 0.4))
	b.add_theme_stylebox_override("normal", kotak(w, 22, 8, w.darkened(0.22), 16))
	b.add_theme_stylebox_override("hover", kotak(w.lightened(0.06), 22, 8, w.darkened(0.22), 16))
	var tk := kotak(w.darkened(0.06), 22, 2, w.darkened(0.22), 16)
	tk.expand_margin_top = -6
	b.add_theme_stylebox_override("pressed", tk)
	b.add_theme_stylebox_override("disabled", kotak(w.lerp(GARIS, 0.6), 22, 8, GARIS.darkened(0.1), 16))
	b.pressed.connect(aksi)
	return b
