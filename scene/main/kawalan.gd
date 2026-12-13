extends Node3D
## Kawalan sentuh gaya Kenshi untuk iPhone.
## - Tap pada tanah: pemain berjalan ke titik itu.
## - Seret satu jari: pusing kamera (yaw, dan cerun terhad).
## - Cubit dua jari: zoom masuk dan keluar.
## Tap dibezakan daripada seret melalui jarak gerak jari: lebih daripada
## `had_gerak_tap` piksel dianggap seret kamera, bukan tap.

@onready var _pemain: Node3D = get_node_or_null("../Pemain")
@onready var _kamera: Camera3D = get_node_or_null("../Kamera")

@export var jarak_awal := 6.0
@export var jarak_min := 3.0
@export var jarak_maks := 10.0
## Cerun kamera dalam darjah. Negatif = kamera di atas pemain.
@export var cerun_awal := -32.0
@export var cerun_min := -60.0
@export var cerun_maks := -15.0
@export var kepekaan_putar := 0.006
## Jari bergerak lebih daripada ini = seret kamera, bukan tap.
@export var had_gerak_tap := 12.0
@export var kelajuan_ikut := 8.0
## Titik pandang pada pemain (paras badan).
@export var tinggi_sasaran := 0.9
## Satah tanah untuk tap.
@export var paras_tanah := 0.0

var _yaw := 0.0
var _cerun := 0.0
var _jarak := 6.0
var _cerun_min_rad := 0.0
var _cerun_maks_rad := 0.0

## Jari yang sedang menyentuh: indeks -> kedudukan.
var _jari := {}
var _jari_kamera := -1
var _gerak := 0.0
var _seret := false
var _cubit_aktif := false
var _cubit_awal := 0.0


func _ready() -> void:
	_cerun_min_rad = deg_to_rad(cerun_min)
	_cerun_maks_rad = deg_to_rad(cerun_maks)
	_cerun = deg_to_rad(clampf(cerun_awal, cerun_min, cerun_maks))
	_jarak = clampf(jarak_awal, jarak_min, jarak_maks)
	_letak_kamera(1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_mula_sentuh(event)
		else:
			_lepas_sentuh(event)
	elif event is InputEventScreenDrag:
		_gerak_sentuh(event)
	elif event is InputEventMagnifyGesture:
		_zoom_ke(_jarak / maxf(event.factor, 0.01))


func _mula_sentuh(event: InputEventScreenTouch) -> void:
	_jari[event.index] = event.position
	if _jari.size() == 1:
		_jari_kamera = event.index
		_gerak = 0.0
		_seret = false
	else:
		# Dua jari = cubit, bukan seret kamera.
		_jari_kamera = -1
		_seret = false
		_cubit_aktif = true
		_cubit_awal = _jarak_antara_jari()


func _gerak_sentuh(event: InputEventScreenDrag) -> void:
	_jari[event.index] = event.position

	if _jari.size() >= 2:
		var jarak_jari := _jarak_antara_jari()
		if _cubit_aktif and _cubit_awal > 1.0 and jarak_jari > 1.0:
			_zoom_ke(_jarak * _cubit_awal / jarak_jari)
		_cubit_awal = jarak_jari
		return

	if event.index != _jari_kamera:
		return

	_gerak += event.relative.length()
	if not _seret and _gerak > had_gerak_tap:
		_seret = true
	if _seret:
		_yaw -= event.relative.x * kepekaan_putar
		_cerun = clampf(_cerun - event.relative.y * kepekaan_putar,
			_cerun_min_rad, _cerun_maks_rad)


func _lepas_sentuh(event: InputEventScreenTouch) -> void:
	_jari.erase(event.index)

	if _cubit_aktif:
		_cubit_aktif = _jari.size() >= 2
		return

	if event.index != _jari_kamera:
		return

	var tap := not _seret
	_jari_kamera = -1
	if tap:
		_ketuk(event.position)


## Tap pada tanah: cari titik pada satah tanah, kemudian suruh pemain jalan.
func _ketuk(skrin: Vector2) -> void:
	if _pemain == null or _kamera == null:
		return
	var asal := _kamera.project_ray_origin(skrin)
	var arah := _kamera.project_ray_normal(skrin)
	var satah := Plane(Vector3.UP, paras_tanah)
	var titik = satah.intersects_ray(asal, arah)
	if titik == null:
		return
	if _pemain.has_method("jalan_ke"):
		_pemain.call("jalan_ke", titik)


func _jarak_antara_jari() -> float:
	var titik: Array = _jari.values()
	if titik.size() < 2:
		return 0.0
	return (titik[0] as Vector2).distance_to(titik[1] as Vector2)


func _zoom_ke(nilai: float) -> void:
	_jarak = clampf(nilai, jarak_min, jarak_maks)


func _process(delta: float) -> void:
	_letak_kamera(minf(1.0, kelajuan_ikut * delta))


func _letak_kamera(laju: float) -> void:
	if _kamera == null:
		return
	var sasaran := Vector3(0.0, tinggi_sasaran, 0.0)
	if _pemain != null:
		sasaran = _pemain.global_position + Vector3(0.0, tinggi_sasaran, 0.0)
	var mengufuk := cos(_cerun) * _jarak
	var posisi := sasaran + Vector3(
		sin(_yaw) * mengufuk, -sin(_cerun) * _jarak, cos(_yaw) * mengufuk)
	_kamera.global_position = _kamera.global_position.lerp(posisi, laju)
	_kamera.look_at(sasaran, Vector3.UP)
