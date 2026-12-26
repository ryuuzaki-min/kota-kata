class_name Bank extends RefCounted
## Bank soal. Tiap butir: [jawaban, soal, kategori, tingkat 1-4].
const TINGKAT := ["Kampung", "Pasar", "Kantor", "Menara"]
const SUSAH := ["mudah", "sedang", "susah", "susah sekali"]
## Kata rahasia distrik, huruf-hurufnya harus tersedia di distrik itu.
const RAHASIA := [
	["WARUNG", "RONDA", "TETANGGA", "SUMUR", "GAPURA", "LUMBUNG", "SURAU", "HALAMAN", "PONDOK", "KEBUN"],
	["PEDAGANG", "GEROBAK", "TIMBANGAN", "GROSIR", "LAPAK", "KEMBALIAN", "KULAKAN", "PIKULAN", "TAWAR", "LARIS"],
	["LEMBUR", "RAPAT", "STEMPEL", "LAPORAN", "ABSEN", "GAJIAN", "KUBIKEL", "NOTULEN", "ATASAN", "BERKAS"],
	["PUNCAK", "ANTENA", "LANGIT", "PONDASI", "MERCU", "GONDOLA", "ELEVATOR", "PANORAMA", "BAJA", "ARSITEK"]]

static var _semua: Array = []

static func semua() -> Array:
	if _semua.is_empty():
		_semua = JSON.parse_string(FileAccess.get_file_as_string("res://data/bank.json"))
	return _semua

## Pilihan calon kata satu tingkat: yang paling lama tidak muncul didahulukan.
static func calon(tingkat: int, riwayat: Dictionary, rng: RandomNumberGenerator) -> Array:
	var a := []
	for i in semua().size():
		var b: Array = semua()[i]
		if int(b[3]) == tingkat:
			a.append([float(riwayat.get(b[0], 0)) + rng.randf() * 0.9, i])
	a.sort_custom(func(x, y): return x[0] < y[0])
	return a.map(func(x): return x[1])
