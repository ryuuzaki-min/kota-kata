class_name Nilai extends RefCounted
## Nilai huruf dan papan rekor di perangkat ini. Nilai disusun dari kekerapan huruf di bank soal sendiri: makin langka makin mahal.
const KELOMPOK := {1: "ANIERTUSOK", 2: "LMG", 3: "PBD", 4: "H", 5: "CJ", 8: "WYFV", 10: "ZXQ"}
const TERBANYAK := 10

static func huruf(h: String) -> int:
	for n in KELOMPOK: if KELOMPOK[n].contains(h): return n
	return 0

## Menyisipkan hasil ke daftar rekor. Seri: yang lebih cepat di atas. Mengembalikan urutannya (1 = teratas), atau 0 kalau tidak masuk.
static func masuk(daftar: Array, baru: Dictionary) -> int:
	if baru.nilai <= 0: return 0
	var i := 0
	while i < daftar.size() and (daftar[i].nilai > baru.nilai or (daftar[i].nilai == baru.nilai and daftar[i].detik <= baru.detik)): i += 1
	if i >= TERBANYAK: return 0
	daftar.insert(i, baru)
	if daftar.size() > TERBANYAK: daftar.resize(TERBANYAK)
	return i + 1

## Nama panggilan: huruf, angka, dan spasi tunggal, paling banyak 12.
static func rapikan(n: String) -> String:
	var t := ""
	for h in n.to_upper():
		if (h >= "A" and h <= "Z") or (h >= "0" and h <= "9") or (h == " " and t != "" and not t.ends_with(" ")): t += h
	return t.left(12)
