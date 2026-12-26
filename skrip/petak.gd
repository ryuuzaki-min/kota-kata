class_name Petak extends Control
## Deretan kotak huruf untuk kata yang sedang diisi.
signal dipilih(i: int)
var isi: Array = []   ## [huruf, dibuka dengan kopi]
var kursor := -1
func atur(a: Array, k: int): isi = a; kursor = k; queue_redraw()
func _lebar() -> float: return minf(size.y, size.x / maxf(isi.size(), 1))
func _draw():
	var u := _lebar()
	var x := (size.x - u * isi.size()) / 2
	for i in isi.size():
		var r := Rect2(x + i * u + 3, (size.y - u) / 2 + 3, u - 6, u - 6)
		var w := Color.WHITE
		if isi[i][1]: w = Color("e6cba9")
		if i == kursor: w = Gaya.KUNING
		draw_style_box(Gaya.kotak(w, 10, 5, w.darkened(0.2), 0), r)
		if isi[i][0] != "":
			var f := Gaya.huruf(700); var fs := int(u * 0.62)
			var l := f.get_string_size(isi[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2(r.get_center().x - l / 2, r.get_center().y + fs * 0.33), isi[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Gaya.TINTA)
func _gui_input(e: InputEvent):
	if e is InputEventMouseButton and e.pressed and e.button_index == 1:
		var u := _lebar()
		var i := int((e.position.x - (size.x - u * isi.size()) / 2) / u)
		if i >= 0 and i < isi.size(): dipilih.emit(i)
