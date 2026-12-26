class_name Permainan extends RefCounted
## Aturan dan keadaan satu permainan. Tidak menyentuh tampilan, jadi bisa diuji sendiri.
## Permainan terbuka: benar atau salah tidak pernah diberitahukan sebelum nilai() dipanggil saat jawaban diserahkan.
const BERKAS := "user://kota.dat"
var papan := {}
var jumlah := 0
var isi := {}      ## Vector2i -> huruf yang tertulis
var kunci := {}    ## Vector2i -> true kalau huruf dibuka dengan kopi
var buka_acak := {} ## indeks kata -> huruf acak dari Tanya Warung
var rahasia_isi := [] ## tebakan pemain per distrik
var kopi := 5
var warung := 5
var puncak := 0    ## kata terisi terbanyak, untuk hadiah bantuan
var dipakai := 0   ## jumlah bantuan
var detik := 0.0
var _jatah := 0.0
# Turunan
var sel := {}      ## Vector2i -> [indeks kata]
var nomor := {}
var benar := {}    ## Vector2i -> huruf jawaban
var lingkar := {}  ## Vector2i -> distrik

func mulai(p: Dictionary) -> void:
	papan = p
	jumlah = p.kata.size()
	rahasia_isi.resize(p.rahasia.size()); rahasia_isi.fill("")
	kopi = jumlah / 10
	warung = jumlah / 10
	_turunkan()

func _turunkan():
	for w in papan.kata.size():
		var s := sel_kata(w)
		nomor[s[0]] = papan.kata[w].n
		for i in s.size():
			if not sel.has(s[i]): sel[s[i]] = []
			sel[s[i]].append(w)
			benar[s[i]] = papan.kata[w].j[i]
	for k in papan.rahasia.size():
		for c in papan.rahasia[k].c: lingkar[Vector2i(int(c) % 1000, int(c) / 1000)] = k

func sel_kata(w: int) -> Array:
	var k: Dictionary = papan.kata[w]
	var a := []
	for i in k.j.length(): a.append(Vector2i(k.x + (i if k.d == 0 else 0), k.y + (i if k.d == 1 else 0)))
	return a

func terisi() -> int:
	var n := 0
	for i in jumlah: if penuh(i): n += 1
	return n
func kemajuan() -> float: return float(terisi()) / maxi(jumlah, 1)
func semua_terisi() -> bool: return jumlah > 0 and isi.size() == sel.size()

func tulis(c: Vector2i, h: String) -> void:
	if kunci.has(c): return
	if h == "": isi.erase(c)
	else: isi[c] = h

func penuh(w: int) -> bool: return sel_kata(w).all(func(c): return isi.has(c))

## Hadiah bantuan tiap lima kata terisi, tanpa melihat benar atau salah.
func hadiah() -> int:
	var n := terisi()
	var h := 0
	for i in range(puncak + 1, n + 1):
		if i % 5 == 0:
			h += 1
			if i % 10 == 0: warung += 1
			else: kopi += 1
	puncak = maxi(puncak, n)
	return h

## Kopi: membuka huruf di kotak ini, atau kotak berikutnya yang belum dibuka. Mengembalikan kotaknya, atau null.
func minum_kopi(w: int, c: Vector2i) -> Variant:
	if kopi < 1: return null
	var s := sel_kata(w)
	var a := maxi(s.find(c), 0)
	for i in s.size():
		var q: Vector2i = s[(a + i) % s.size()]
		if not kunci.has(q):
			kopi -= 1; dipakai += 1
			isi[q] = benar[q]; kunci[q] = true
			return q
	return null

## Tanya Warung: huruf-huruf jawaban, diacak.
func tanya_warung(w: int) -> String:
	if buka_acak.has(w): return buka_acak[w]
	if warung < 1: return ""
	warung -= 1; dipakai += 1
	var h: Array = Array(papan.kata[w].j.split(""))
	for i in 20:
		h.shuffle()
		if "".join(h) != papan.kata[w].j: break
	buka_acak[w] = "".join(h)
	return buka_acak[w]

## Huruf yang ditulis pemain di kotak berlingkar satu distrik, urut abjad.
func huruf_rahasia(k: int) -> Array:
	var a := []
	for c in papan.rahasia[k].c:
		var v := Vector2i(int(c) % 1000, int(c) / 1000)
		if isi.has(v): a.append(isi[v])
	a.sort()
	return a

func rahasia_penuh(k: int) -> bool: return papan.rahasia[k].j != "" and rahasia_isi[k].length() == papan.rahasia[k].j.length()
func rahasia_benar(k: int) -> bool: return papan.rahasia[k].j != "" and rahasia_isi[k] == papan.rahasia[k].j

func tulisan(w: int) -> String:
	var t := ""
	for c in sel_kata(w): t += isi.get(c, "_")
	return t

## Penilaian, hanya saat jawaban diserahkan: true per kata yang benar.
func nilai() -> Array:
	var a := []
	for w in jumlah: a.append(tulisan(w) == papan.kata[w].j)
	return a

func tingkat(w: int) -> int: return int(papan.kata[w].k) * 4 / int(papan.pusat.size())

## Nilai satu kata kalau benar: jumlah nilai huruf dikali tingkat. Huruf kopi bernilai 0, kata yang ditanyakan ke warung setengah.
## Jangan ditampilkan sebelum jawaban diserahkan, karena membocorkan hurufnya.
func nilai_kata(w: int) -> int:
	var n := 0
	for c in sel_kata(w): if not kunci.has(c): n += Nilai.huruf(benar[c])
	n *= tingkat(w) + 1
	return n / 2 if buka_acak.has(w) else n

func total(h: Array) -> int:
	var n := 0
	for w in jumlah: if h[w]: n += nilai_kata(w)
	return n

func distrik_penuh(k: int) -> bool:
	for i in jumlah: if papan.kata[i].k == k and not penuh(i): return false
	return true

## Waktu berjalan. Kopi yang habis terisi satu tiap dua menit, supaya tidak pernah buntu.
func jalan(dt: float) -> bool:
	detik += dt
	if kopi > 0: _jatah = 0; return false
	_jatah += dt
	if _jatah < 120: return false
	_jatah = 0; kopi += 1
	return true

func simpan(berkas := BERKAS) -> void:
	var f := FileAccess.open(berkas + ".baru", FileAccess.WRITE)
	if f == null: return
	f.store_var({"v": 2, "papan": papan, "isi": isi, "kunci": kunci, "acak": buka_acak,
		"rahasia": rahasia_isi, "kopi": kopi, "warung": warung, "puncak": puncak, "dipakai": dipakai, "detik": detik})
	f.close()
	DirAccess.rename_absolute(berkas + ".baru", berkas)

static func muat(berkas := BERKAS) -> Permainan:
	if not FileAccess.file_exists(berkas): return null
	var f := FileAccess.open(berkas, FileAccess.READ)
	if f == null or f.get_length() < 8: return null
	var d = f.get_var()
	if typeof(d) != TYPE_DICTIONARY or not d.get("v") in [1, 2]: return null
	var p := Permainan.new()
	p.papan = d.papan; p.jumlah = d.papan.kata.size(); p.isi = d.isi; p.kunci = d.kunci
	p.buka_acak = d.acak; p.rahasia_isi = d.rahasia; p.kopi = d.kopi; p.warung = d.warung
	p.dipakai = d.dipakai; p.detik = d.detik
	p._turunkan()
	if d.v == 1: # simpanan 0.1.0
		for k in p.rahasia_isi.size(): p.rahasia_isi[k] = p.papan.rahasia[k].j if d.rahasia[k] else ""
		p.puncak = p.terisi()
	else: p.puncak = d.puncak
	return p

static func hapus() -> void:
	if FileAccess.file_exists(BERKAS): DirAccess.remove_absolute(BERKAS)
