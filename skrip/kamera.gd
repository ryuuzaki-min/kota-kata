class_name Kamera extends Camera3D
## Kamera yang terbang antarpemandangan. Kemiringannya mengikuti letak kata di papan.
var sasaran := Vector3.ZERO
var jarak := 60.0
var angguk := 45.0  ## 90 = lurus dari atas
var toleh := 0.0
var geser := Vector2.ZERO ## pergeseran titik tengah layar (NDC)
var tenang := false
var goyang := 1.0
var _dari := {}
var _ke := {}
var _t := 1.0
var _lama := 1.0
var _w := 0.0

func _ready():
	fov = 34; near = 0.5; far = 600; keep_aspect = KEEP_HEIGHT
	_pasang(0)

func terbang(ke: Dictionary, lama := 1.0) -> void:
	_dari = {"s": sasaran, "j": jarak, "a": angguk, "t": toleh, "g": geser}
	_ke = ke
	_t = 0.0
	_lama = 0.01 if tenang else lama

func berhenti() -> void: _t = 1.0

## Jarak supaya bidang `luas` (dalam kotak) muat di bagian layar yang bebas (0-1).
func jarak_muat(luas: Vector2, sudut: float, bebas: Vector2) -> float:
	var u := get_viewport().get_visible_rect().size
	var tv := tan(deg_to_rad(fov / 2))
	return maxf(luas.x / 2 / (tv * u.x / u.y * bebas.x), luas.y * sin(deg_to_rad(sudut)) / 2 / (tv * bebas.y)) \
		+ luas.y / 2 * cos(deg_to_rad(sudut))

func _process(dt: float):
	_w += dt
	if _t < 1.0:
		_t = minf(1.0, _t + dt / _lama)
		var e := _t * _t * _t * (_t * (_t * 6 - 15) + 10)
		sasaran = _dari.s.lerp(_ke.s, e)
		var busur := 0.0 if tenang else sin(e * PI) * minf(12.0, _dari.s.distance_to(_ke.s) * 0.28)
		jarak = lerpf(_dari.j, _ke.j, e) + busur
		angguk = lerpf(_dari.a, _ke.a, e)
		toleh = lerpf(_dari.t, _ke.t, e)
		geser = _dari.g.lerp(_ke.g, e)
	_pasang(0.0 if tenang else goyang)

func _pasang(g: float):
	var a := deg_to_rad(clampf(angguk + sin(_w * 0.5) * 0.7 * g, 15, 89.9))
	var t := deg_to_rad(toleh + sin(_w * 0.37) * 1.1 * g)
	var arah := Vector3(sin(t) * cos(a), sin(a), cos(t) * cos(a))
	position = sasaran + arah * jarak
	basis = Basis.from_euler(Vector3(-a, t, 0))
	var u := get_viewport().get_visible_rect().size
	var th := jarak * tan(deg_to_rad(fov / 2))
	v_offset = -geser.y * th
	h_offset = -geser.x * th * u.x / u.y

## Titik di tanah yang ditunjuk layar.
func tanah(layar: Vector2) -> Vector3:
	var o := project_ray_origin(layar)
	var n := project_ray_normal(layar)
	if n.y > -0.02: return Vector3.INF
	return o - n * (o.y - 0.14) / n.y
