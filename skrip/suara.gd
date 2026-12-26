class_name Suara extends Node
var hidup := true
var _a := {}
var _musik: AudioStreamPlayer
func _ready():
	for n in ["ketik", "pilih", "bangun", "distrik", "kembang"]:
		var p := AudioStreamPlayer.new(); p.stream = load("res://aset/suara/%s.wav" % n); p.volume_db = -6; p.max_polyphony = 3
		add_child(p); _a[n] = p
	_musik = AudioStreamPlayer.new()
	var m: AudioStreamOggVorbis = load("res://aset/suara/musik.ogg"); m.loop = true
	_musik.stream = m; _musik.volume_db = -17
	add_child(_musik)
func putar(n: String): if hidup: _a[n].play()
func musik(ya: bool):
	if ya and not _musik.playing: _musik.play()
	elif not ya: _musik.stop()
