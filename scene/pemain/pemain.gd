extends Node3D
## Watak kotak. Dia berjalan ke titik yang ditap pada tanah, berpusing
## menghadap arah gerak, dan berhenti bila hampir sampai.
## Hadapan watak ialah -Z. Cincin `Tanda` di bawah kaki menunjukkan watak
## yang sedang dipilih.

@export var kelajuan := 3.0
## Watak tidak boleh keluar tanah 30x30, jadi had 14.5 m dari pusat.
@export var had_tanah := 14.5
## Berhenti bila jarak ke titik tinggal sejauh ini (elak bergetar).
@export var jarak_berhenti := 0.08
@export var laju_pusing := 10.0

var _sasaran := Vector3.ZERO
var _ada_sasaran := false
var _tanda: Node3D


func _ready() -> void:
	_tanda = get_node_or_null("Tanda") as Node3D
	set_dipilih(false)


## Mula berjalan ke titik pada tanah. Titik di luar tanah akan diketepikan.
func jalan_ke(titik: Vector3) -> void:
	_sasaran = Vector3(
		clampf(titik.x, -had_tanah, had_tanah), 0.0,
		clampf(titik.z, -had_tanah, had_tanah))
	_ada_sasaran = true


func berhenti() -> void:
	_ada_sasaran = false


func sedang_jalan() -> bool:
	return _ada_sasaran


## Tunjuk atau sembunyi cincin pilihan.
func set_dipilih(nilai: bool) -> void:
	if _tanda != null:
		_tanda.visible = nilai


func _process(delta: float) -> void:
	if not _ada_sasaran:
		return

	var arah := _sasaran - global_position
	arah.y = 0.0
	var jarak := arah.length()
	if jarak <= jarak_berhenti:
		_ada_sasaran = false
		return

	var langkah := minf(kelajuan * delta, jarak)
	global_position += arah / jarak * langkah
	global_position.x = clampf(global_position.x, -had_tanah, had_tanah)
	global_position.z = clampf(global_position.z, -had_tanah, had_tanah)
	global_position.y = 0.0

	# Pandang arah gerak. Model hadap -Z, jadi guna atan2(-x, -z).
	var sasaran_pusing := atan2(-arah.x, -arah.z)
	rotation.y = lerp_angle(rotation.y, sasaran_pusing,
		minf(1.0, laju_pusing * delta))
