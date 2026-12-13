extends "res://scene/pemain/pemain.gd"
## NPC kotak dengan otak mudah: berkeliaran dalam radius kecil di sekeliling
## tempat asal, berhenti sekejap, kemudian pilih titik baharu.
## NPC hanya jalan, tenaga kekal penuh, dan tidak boleh diarah oleh pemain.

@export var radius_keliling := 6.0
@export var masa_diam_min := 1.0
@export var masa_diam_maks := 3.0

var _rumah := Vector3.ZERO
var _masa_diam := 0.0
var _rng := RandomNumberGenerator.new()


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
