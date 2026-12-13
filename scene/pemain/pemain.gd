extends Node3D
## Watak kotak dengan keadaan dan stat ringkas.
## Keadaan: DIAM, JALAN, LARI. Stat: kesihatan dan tenaga, kedua-duanya 0..100.
## Lari guna tenaga; jalan dan diam pulihkan tenaga. Jika tenaga habis semasa
## lari, watak turun ke JALAN dan tidak boleh lari sehingga tenaga cukup.
## Hadapan watak ialah -Z. Cincin `Tanda` menunjukkan watak yang dipilih.

enum Keadaan { DIAM, JALAN, LARI }

## Dihantar bila keadaan watak berubah.
signal keadaan_berubah(keadaan: int)
## Dihantar bila kesihatan atau tenaga berubah.
signal stat_berubah(kesihatan: float, tenaga: float)

@export var kelajuan_jalan := 3.0
@export var kelajuan_lari := 6.0
## Watak tidak boleh keluar tanah 30x30, jadi had 14.5 m dari pusat.
@export var had_tanah := 14.5
## Berhenti bila jarak ke titik tinggal sejauh ini (elak bergetar).
@export var jarak_berhenti := 0.08
@export var laju_pusing := 10.0

@export var kesihatan_maks := 100.0
@export var tenaga_maks := 100.0
## Tenaga yang hilang setiap saat semasa lari.
@export var guna_tenaga_lari := 15.0
## Tenaga yang pulih setiap saat semasa jalan atau diam.
@export var pulih_tenaga := 10.0
## Tenaga minimum sebelum boleh lari semula.
@export var tenaga_lari_min := 20.0

var kesihatan := 100.0
var tenaga := 100.0
var keadaan: int = Keadaan.DIAM

var _sasaran := Vector3.ZERO
var _ada_sasaran := false
var _tanda: Node3D


func _ready() -> void:
	kesihatan = kesihatan_maks
	tenaga = tenaga_maks
	_tanda = get_node_or_null("Tanda") as Node3D
	set_dipilih(false)
	tukar_keadaan(Keadaan.DIAM)
	stat_berubah.emit(kesihatan, tenaga)


## Satu-satunya tempat keadaan watak ditukar.
func tukar_keadaan(nilai: int) -> void:
	if keadaan == nilai:
		return
	keadaan = nilai
	keadaan_berubah.emit(keadaan)


## Mula berjalan atau berlari ke titik pada tanah.
## Titik di luar tanah akan diketepikan.
func jalan_ke(titik: Vector3, lari := false) -> void:
	_sasaran = Vector3(
		clampf(titik.x, -had_tanah, had_tanah), 0.0,
		clampf(titik.z, -had_tanah, had_tanah))
	_ada_sasaran = true
	if lari and boleh_lari():
		tukar_keadaan(Keadaan.LARI)
	else:
		tukar_keadaan(Keadaan.JALAN)


func berhenti() -> void:
	_ada_sasaran = false
	tukar_keadaan(Keadaan.DIAM)


func sedang_jalan() -> bool:
	return _ada_sasaran


## Boleh lari hanya jika tenaga sudah cukup (atau masih penuh).
func boleh_lari() -> bool:
	return tenaga >= tenaga_lari_min


## Tunjuk atau sembunyi cincin pilihan.
func set_dipilih(nilai: bool) -> void:
	if _tanda != null:
		_tanda.visible = nilai


func _process(delta: float) -> void:
	_kemas_tenaga(delta)

	if not _ada_sasaran:
		return

	var arah := _sasaran - global_position
	arah.y = 0.0
	var jarak := arah.length()
	if jarak <= jarak_berhenti:
		berhenti()
		return

	var kelajuan := kelajuan_lari if keadaan == Keadaan.LARI else kelajuan_jalan
	var langkah := minf(kelajuan * delta, jarak)
	global_position += arah / jarak * langkah
	global_position.x = clampf(global_position.x, -had_tanah, had_tanah)
	global_position.z = clampf(global_position.z, -had_tanah, had_tanah)
	global_position.y = 0.0

	# Pandang arah gerak. Model hadap -Z, jadi guna atan2(-x, -z).
	var sasaran_pusing := atan2(-arah.x, -arah.z)
	rotation.y = lerp_angle(rotation.y, sasaran_pusing,
		minf(1.0, laju_pusing * delta))


func _kemas_tenaga(delta: float) -> void:
	var tenaga_lama := tenaga
	if keadaan == Keadaan.LARI and _ada_sasaran:
		tenaga = maxf(0.0, tenaga - guna_tenaga_lari * delta)
		if tenaga <= 0.0:
			# Tenaga habis: turun ke JALAN, tidak boleh lari lagi.
			tukar_keadaan(Keadaan.JALAN)
	else:
		tenaga = minf(tenaga_maks, tenaga + pulih_tenaga * delta)
	if not is_equal_approx(tenaga_lama, tenaga):
		stat_berubah.emit(kesihatan, tenaga)
