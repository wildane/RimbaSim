extends Node3D
## Anak panah busur: batang nipis dengan hujung tajam. Bergerak lurus pada
## kelajuan tetap, kemudian hilang bila kena watak lain, kena tanah, atau
## selepas 2 saat. Anak panah tidak boleh kena watak yang menembaknya.

const HAYAT := 2.0
## Jejari hentaman pada badan watak.
const JEJARI_KENA := 0.55
## Ketinggian tengah badan watak dari tapak kaki.
const TINGGI_BADAN := 0.7

var kelajuan := 25.0
var kerosakan := 18.0

var _arah := Vector3.FORWARD
var _penembak: Node3D
var _sasaran: Node3D
var _hayat := HAYAT


func _ready() -> void:
	add_to_group("anak_panah")
	_buat_rupa()


## Dipanggil sejurus selepas anak panah ditambah ke scene.
func sediakan(penembak: Node3D, sasaran: Node3D, arah: Vector3,
		laju: float, rosak: float) -> void:
	_penembak = penembak
	_sasaran = sasaran
	_arah = arah.normalized()
	kelajuan = laju
	kerosakan = rosak
	# Hujung tajam anak panah menghala ke -Z, jadi hadap arah tembakan.
	if _arah.length() > 0.001:
		look_at(global_position + _arah, Vector3.UP)


## Batang kayu nipis dan hujung kelabu. Semua dilukis dengan kod.
func _buat_rupa() -> void:
	var batang := MeshInstance3D.new()
	var silinder := CylinderMesh.new()
	silinder.top_radius = 0.012
	silinder.bottom_radius = 0.012
	silinder.height = 0.7
	silinder.radial_segments = 6
	silinder.rings = 1
	batang.mesh = silinder
	batang.rotation_degrees.x = 90.0
	var bahan_batang := StandardMaterial3D.new()
	bahan_batang.albedo_color = Color(0.5, 0.34, 0.18)
	bahan_batang.roughness = 0.8
	batang.material_override = bahan_batang
	add_child(batang)

	var hujung := MeshInstance3D.new()
	var kon := CylinderMesh.new()
	kon.top_radius = 0.0
	kon.bottom_radius = 0.03
	kon.height = 0.14
	kon.radial_segments = 6
	kon.rings = 1
	hujung.mesh = kon
	hujung.rotation_degrees.x = -90.0
	hujung.position = Vector3(0.0, 0.0, -0.42)
	var bahan_hujung := StandardMaterial3D.new()
	bahan_hujung.albedo_color = Color(0.55, 0.58, 0.62)
	bahan_hujung.metallic = 0.4
	bahan_hujung.roughness = 0.5
	hujung.material_override = bahan_hujung
	add_child(hujung)


func _process(delta: float) -> void:
	_hayat -= delta
	if _hayat <= 0.0:
		queue_free()
		return

	var dari := global_position
	global_position += _arah * kelajuan * delta

	# Kena tanah: anak panah hilang.
	if global_position.y <= 0.05:
		queue_free()
		return

	# Kena watak lain (sasaran atau halangan). Watak penembak diabaikan.
	for nod in get_tree().get_nodes_in_group("watak"):
		var watak := nod as Node3D
		if watak == null or watak == _penembak:
			continue
		var tengah := watak.global_position + Vector3(0.0, TINGGI_BADAN, 0.0)
		var titik := Geometry3D.get_closest_point_to_segment(
			tengah, dari, global_position)
		if titik.distance_to(tengah) > JEJARI_KENA:
			continue
		if watak.has_method("_kena_serangan"):
			watak.call("_kena_serangan", _penembak, kerosakan)
		queue_free()
		return
