extends "res://scene/pemain/pemain.gd"
## NPC kotak dengan otak mudah: berkeliaran dalam radius kecil di sekeliling
## tempat asal, berhenti sekejap, kemudian pilih titik baharu.
## NPC hanya jalan, tenaga kekal penuh, dan tidak boleh diarah oleh pemain.

@export var radius_keliling := 6.0
@export var masa_diam_min := 1.0
@export var masa_diam_maks := 3.0

## Warna darab rambut untuk NPC. Putih = warna asal PNG; yang lain memberi
## variasi supaya NPC tidak kelihatan serupa walaupun guna PNG sama.
const WARNA_RAMBUT_NPC: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(1.0, 0.82, 0.6),
	Color(0.8, 0.62, 0.48),
	Color(1.0, 0.95, 0.85),
]

## Rona darab baju untuk NPC: variasi ringan sahaja supaya corak belang
## masih jelas. Putih = warna asal PNG.
const RONA_BAJU_NPC: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.88, 0.92, 1.0),
	Color(1.0, 0.95, 0.88),
	Color(0.85, 0.9, 0.86),
]

var _rumah := Vector3.ZERO
var _masa_diam := 0.0
var _rng := RandomNumberGenerator.new()


## Pilih muka dan rambut sebelum bahagian watak dibina dalam _ready.
func _init() -> void:
	var bilangan_rambut := maxi(1, Bahagian.RAMBUT.size())
	indeks_rambut = randi() % bilangan_rambut
	indeks_muka = randi() % maxi(1, Bahagian.MUKA.size())
	warna_rambut = WARNA_RAMBUT_NPC[randi() % WARNA_RAMBUT_NPC.size()]
	rona_baju = RONA_BAJU_NPC[randi() % RONA_BAJU_NPC.size()]


func _ready() -> void:
	super._ready()
	boleh_diarah = false
	tenaga_kekal = true
	_rumah = global_position
	_rng.randomize()
	_pilih_titik()


func _process(delta: float) -> void:
	super._process(delta)
	if keadaan == Keadaan.ROBOH:
		return
	# Sedang menyerang atau dikejar: jangan berkeliaran.
	if _sasaran_serang != null:
		return
	if _ada_sasaran:
		return
	if _masa_diam <= 0.0:
		_masa_diam = _rng.randf_range(masa_diam_min, masa_diam_maks)
	_masa_diam -= delta
	if _masa_diam <= 0.0:
		_pilih_titik()


## Pilih titik rawak dalam radius di sekeliling tempat asal.
func _pilih_titik() -> void:
	var sudut := _rng.randf_range(0.0, TAU)
	var jarak := sqrt(_rng.randf()) * radius_keliling
	var titik := _rumah + Vector3(cos(sudut) * jarak, 0.0, sin(sudut) * jarak)
	titik.x = clampf(titik.x, -had_tanah, had_tanah)
	titik.z = clampf(titik.z, -had_tanah, had_tanah)
	jalan_ke(titik, false)
