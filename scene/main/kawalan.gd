extends Node3D
## Kawalan sentuh kamera bebas gaya Kenshi untuk iPhone.
## - Tap pada watak: pilih watak itu.
## - Tap pada tanah: watak terpilih berjalan ke titik itu.
## - Seret satu jari: pan kamera selari dengan tanah.
## - Seret dua jari: pusing kamera (yaw) dan ubah cerun.
## - Cubit dua jari: zoom masuk dan keluar.
## Kamera tidak mengikut watak. Ia hanya beralih bila watak baharu yang
## dipilih berada di luar skrin.
## Tap dibezakan daripada seret melalui jarak gerak jari: lebih daripada
## `had_gerak_tap` piksel dianggap seret, bukan tap.

const IKON_PUSING := preload("res://scene/main/ikon_pusing.gd")
## Masa maksimum antara dua tap supaya dikira tap dua kali (saat).
const MASA_TAP_DUA := 0.35
## Jarak maksimum antara dua tap (piksel).
const JARAK_TAP_DUA := 30.0

## Dihantar bila watak dipilih berubah.
signal watak_dipilih(watak: Node3D)

@onready var _kamera: Camera3D = get_node_or_null("../Kamera")

@export var jarak_awal := 6.0
@export var jarak_min := 3.0
@export var jarak_maks := 80.0
## Cerun kamera dalam darjah. Negatif = kamera di atas titik fokus.
@export var cerun_awal := -32.0
@export var cerun_min := -60.0
@export var cerun_maks := -15.0
@export var kepekaan_putar := 0.006
## Jari bergerak lebih daripada ini = seret, bukan tap.
@export var had_gerak_tap := 12.0
## Ketinggian titik fokus dari tanah. Watak kini 1.25 m tinggi, jadi fokus
## diturunkan sedikit supaya watak masih di tengah skrin.
@export var tinggi_sasaran := 0.85
## Satah tanah untuk tap.
@export var paras_tanah := 0.0
## Jejari kotak watak untuk tujuan tap pilih (sedikit lebih besar).
@export var jejari_pilih := 0.45
## Kelajuan pan ikut jarak kamera (meter per piksel = nisbah ini x jarak).
## Nilai kecil = pan perlahan dan senang dikawal.
@export var kepekaan_pan := 0.0008
## Dua jari mesti hampir diam selama ini (saat) sebelum mod pusing masuk.
@export var masa_calon_pusing := 0.35
## Jari bergerak lebih daripada ini (piksel) sebelum masa itu = cubit zoom.
@export var had_gerak_pusing := 10.0

var _yaw := 0.0
var _cerun := 0.0
var _jarak := 6.0
var _cerun_min_rad := 0.0
var _cerun_maks_rad := 0.0
var _dipilih: Node3D

## Titik pandang kamera. Hanya berubah bila perlu.
var _fokus := Vector3.ZERO
var _fokus_sasaran := Vector3.ZERO
## Margin skrin (nisbah) yang dianggap masih kelihatan.
var _margin_skrin := 0.1

## Jari yang sedang menyentuh: indeks -> kedudukan.
var _jari := {}
var _jari_kamera := -1
var _gerak := 0.0
var _seret := false
## Ada dua jari menyentuh sejak sentuhan bermula (cubit atau putar).
var _dua_jari := false
var _jarak_jari := 0.0
## "cubit" sehingga dua jari diam cukup lama, kemudian "putar".
var _mod := "cubit"
var _masa_dua := 0.0
var _gerak_dua := 0.0
var _penunjuk: Control
## Tap terakhir, untuk kesan tap dua kali (lari atau serang).
var _masa_tap := 0
var _pos_tap := Vector2.ZERO
## Watak yang ditap kali terakhir. null = tanah.
var _tap_watak: Node3D
## Pemain terakhir yang dipilih, untuk arahan serang dua tap.
var _pemain_lepas: Node3D


func _ready() -> void:
	_cerun_min_rad = deg_to_rad(cerun_min)
	_cerun_maks_rad = deg_to_rad(cerun_maks)
	_cerun = deg_to_rad(clampf(cerun_awal, cerun_min, cerun_maks))
	_jarak = clampf(jarak_awal, jarak_min, jarak_maks)
	var semua := get_tree().get_nodes_in_group("watak")
	if not semua.is_empty():
		_dipilih = semua[0] as Node3D
		if _dipilih.has_method("set_dipilih"):
			_dipilih.call("set_dipilih", true)
		if _dipilih.call("boleh_diarah_sekarang"):
			_pemain_lepas = _dipilih
	_fokus = _titik_pandang(_dipilih)
	_fokus_sasaran = _fokus
	# Pastikan tanah tidak terpotong pada zoom paling jauh.
	if _kamera != null:
		_kamera.far = maxf(_kamera.far, 500.0)
	_letak_kamera(1.0)
	_buat_penunjuk()


## Ikon pusing di tengah skrin bila mod pusing dua jari aktif.
func _buat_penunjuk() -> void:
	var lapis := CanvasLayer.new()
	lapis.name = "LapisanPenunjuk"
	add_child(lapis)
	_penunjuk = IKON_PUSING.new()
	_penunjuk.name = "IkonPusing"
	lapis.add_child(_penunjuk)


## Pilih satu watak. Kamera hanya beralih jika watak baharu di luar skrin.
func _pilih(watak: Node3D) -> void:
	if watak == null or watak == _dipilih:
		return
	# Watak roboh tidak boleh dipilih.
	if watak.has_method("boleh_dipilih") and not watak.call("boleh_dipilih"):
		return
	# Batal arahan serang watak yang dipilih sebelum ini.
	if _dipilih != null and _dipilih.has_method("batalkan_serang"):
		_dipilih.call("batalkan_serang")
	if _dipilih != null and _dipilih.has_method("set_dipilih"):
		_dipilih.call("set_dipilih", false)
	_dipilih = watak
	if _dipilih.has_method("set_dipilih"):
		_dipilih.call("set_dipilih", true)
	if _dipilih.call("boleh_diarah_sekarang"):
		_pemain_lepas = _dipilih
	else:
		# NPC yang dipilih: tiada serangan, hanya papar stat.
		if _dipilih.has_method("batalkan_serang"):
			_dipilih.call("batalkan_serang")
	watak_dipilih.emit(_dipilih)
	if not _kelihatan_di_skrin(_dipilih):
		_fokus_sasaran = _titik_pandang(_dipilih)


## Adakah watak kelihatan dalam skrin, dengan margin di tepi?
func _kelihatan_di_skrin(watak: Node3D) -> bool:
	if _kamera == null or watak == null:
		return false
	var titik := watak.global_position + Vector3(0.0, tinggi_sasaran, 0.0)
	if _kamera.is_position_behind(titik):
		return false
	var skrin := _kamera.unproject_position(titik)
	var saiz := get_viewport().get_visible_rect().size
	var kiri := saiz.x * _margin_skrin
	var kanan := saiz.x * (1.0 - _margin_skrin)
	var atas := saiz.y * _margin_skrin
	var bawah := saiz.y * (1.0 - _margin_skrin)
	return skrin.x >= kiri and skrin.x <= kanan and skrin.y >= atas \
		and skrin.y <= bawah


## Watak yang sedang dipilih sekarang.
func pemain_dipilih() -> Node3D:
	return _dipilih


func _titik_pandang(watak: Node3D) -> Vector3:
	var pos := Vector3.ZERO if watak == null else watak.global_position
	return pos + Vector3(0.0, tinggi_sasaran, 0.0)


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
	# Sentuhan pada butang atau panel skrin bukan untuk kamera atau arahan.
	if _di_atas_ui(event.position):
		return
	_jari[event.index] = event.position
	if _jari.size() == 1:
		_jari_kamera = event.index
		_gerak = 0.0
		_seret = false
		_dua_jari = false
	else:
		# Dua jari: mula dalam mod cubit. Mod pusing masuk kemudian
		# jika jari hampir tidak bergerak.
		_jari_kamera = -1
		_seret = false
		_dua_jari = true
		_jarak_jari = _jarak_antara_jari()
		_mod = "cubit"
		_masa_dua = 0.0
		_gerak_dua = 0.0
		_atur_penunjuk(false)


## Adakah titik ini di atas kawalan antara muka (butang beg, panel)?
func _di_atas_ui(titik: Vector2) -> bool:
	for nod in get_tree().get_nodes_in_group("ui"):
		var kawalan := nod as Control
		if kawalan != null and kawalan.is_visible_in_tree() \
				and kawalan.get_global_rect().has_point(titik):
			return true
	return false


func _gerak_sentuh(event: InputEventScreenDrag) -> void:
	if not _jari.has(event.index) and _jari.size() < 2:
		return
	_jari[event.index] = event.position

	if _jari.size() >= 2:
		var jarak_jari := _jarak_antara_jari()
		_gerak_dua += event.relative.length()
		if _mod == "putar":
			_yaw -= event.relative.x * kepekaan_putar
			_cerun = clampf(_cerun - event.relative.y * kepekaan_putar,
				_cerun_min_rad, _cerun_maks_rad)
		elif _jarak_jari > 1.0 and jarak_jari > 1.0:
			# Mod cubit: zoom ikut perubahan jarak antara jari.
			_zoom_ke(_jarak * _jarak_jari / jarak_jari)
		_jarak_jari = jarak_jari
		return

	if event.index != _jari_kamera:
		return

	_gerak += event.relative.length()
	if not _seret and _gerak > had_gerak_tap:
		_seret = true
	if _seret:
		_pan(event.relative)


func _lepas_sentuh(event: InputEventScreenTouch) -> void:
	_jari.erase(event.index)

	if _dua_jari:
		if _jari.size() < 2:
			_dua_jari = false
			_jarak_jari = 0.0
			_jari_kamera = -1
			_mod = "cubit"
			_atur_penunjuk(false)
		return

	if event.index != _jari_kamera:
		return

	var tap := not _seret
	_jari_kamera = -1
	if tap:
		_ketuk(event.position)


## Pan kamera selari dengan tanah, ikut arah seret pada skrin.
## Seret ke kanan menggerakkan pandangan ke kanan, seret ke bawah ke bawah.
func _pan(gerak: Vector2) -> void:
	var skala := _meter_per_piksel()
	var hadapan := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var kanan := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var anjak := kanan * -gerak.x * skala + hadapan * gerak.y * skala
	_fokus += anjak
	_fokus_sasaran += anjak
	_fokus.y = tinggi_sasaran
	_fokus_sasaran.y = tinggi_sasaran


## Meter dunia bagi satu piksel skrin, pada jarak kamera sekarang.
## Dengan nilai lalai, seret 1 piksel lebih kurang sama dengan 1 piksel tanah.
func _meter_per_piksel() -> float:
	return _jarak * kepekaan_pan


## Tap: watak di bawah jari dipilih. Tap dua kali pada NPC semasa pemain
## dipilih pula memberi arahan serang. Jika tiada watak, watak terpilih jalan.
func _ketuk(skrin: Vector2) -> void:
	if _kamera == null:
		return
	var asal := _kamera.project_ray_origin(skrin)
	var arah := _kamera.project_ray_normal(skrin)
	var watak := _watak_di_bawah_jari(asal, arah)

	if watak != null:
		var tap_dua := _rekod_tap(skrin, watak)
		# Dua tap pada NPC: pemain terakhir yang dipilih menyerang.
		if tap_dua and _pemain_lepas != null and _boleh_menyerang(_pemain_lepas, watak):
			_pemain_lepas.call("serang_watak", watak)
			_pilih(_pemain_lepas)
			return
		# Satu tap = pilih watak sahaja, tiada serangan.
		_pilih(watak)
		return

	# Barang di tanah: minta watak pemain ambil.
	var barang := _barang_di_bawah_jari(asal, arah)
	if barang != null:
		if _dipilih != null and bool(_dipilih.call("boleh_diarah_sekarang")):
			_dipilih.call("ambil_barang", barang)
		return

	var tap_dua := _rekod_tap(skrin, null)
	var satah := Plane(Vector3.UP, paras_tanah)
	var titik = satah.intersects_ray(asal, arah)
	if titik == null or _dipilih == null:
		return

	# NPC yang dipilih tidak menerima arahan jalan.
	if not _dipilih.has_method("boleh_diarah_sekarang"):
		return
	if not _dipilih.call("boleh_diarah_sekarang"):
		return
	# Dua tap cepat pada tanah = lari ke situ.
	_dipilih.call("jalan_ke", titik, tap_dua)


## Rekod tap dan beritahu sama ada ia tap dua kali pada sasaran yang sama.
func _rekod_tap(skrin: Vector2, watak: Node3D) -> bool:
	var sekarang := Time.get_ticks_msec()
	var sama_tempat := skrin.distance_to(_pos_tap) <= JARAK_TAP_DUA
	var cepat := _masa_tap > 0 \
		and (sekarang - _masa_tap) <= int(MASA_TAP_DUA * 1000.0)
	var tap_dua := cepat and sama_tempat and _tap_watak == watak
	_masa_tap = sekarang
	_pos_tap = skrin
	_tap_watak = watak
	return tap_dua


## Pemain boleh menyerang watak ini (NPC yang belum roboh).
func _boleh_menyerang(pemain: Node3D, sasaran: Node3D) -> bool:
	if pemain == null or sasaran == null or pemain == sasaran:
		return false
	if not pemain.call("boleh_diarah_sekarang"):
		return false
	if not sasaran.has_method("boleh_diarah_sekarang"):
		return false
	if sasaran.call("boleh_diarah_sekarang"):
		return false
	if sasaran.has_method("boleh_dipilih") and not sasaran.call("boleh_dipilih"):
		return false
	return true


## Cari watak paling hampir dengan sinar kamera. Guna jarak dari sinar ke
## batang menegak watak, jadi tiada physics body diperlukan.
func _watak_di_bawah_jari(asal: Vector3, arah: Vector3) -> Node3D:
	var hujung := asal + arah * 200.0
	var paling_hampir: Node3D = null
	var jarak_terbaik := INF
	for nod in get_tree().get_nodes_in_group("watak"):
		var w := nod as Node3D
		if w == null:
			continue
		var bawah := w.global_position
		var atas := bawah + Vector3(0.0, 1.2, 0.0)
		var titik := Geometry3D.get_closest_points_between_segments(
			asal, hujung, bawah, atas)
		if titik.size() < 2:
			continue
		var jarak_sinar := titik[0].distance_to(titik[1])
		if jarak_sinar > jejari_pilih:
			continue
		var jarak_kamera := asal.distance_to(titik[1])
		if jarak_kamera < jarak_terbaik:
			jarak_terbaik = jarak_kamera
			paling_hampir = w
	return paling_hampir


## Cari barang di tanah paling hampir dengan sinar kamera.
func _barang_di_bawah_jari(asal: Vector3, arah: Vector3) -> Node3D:
	var hujung := asal + arah * 200.0
	var paling_hampir: Node3D = null
	var jarak_terbaik := INF
	for nod in get_tree().get_nodes_in_group("barang"):
		var b := nod as Node3D
		if b == null:
			continue
		var titik := Geometry3D.get_closest_point_to_segment(
			b.global_position + Vector3(0.0, 0.2, 0.0), asal, hujung)
		var jarak_sinar := titik.distance_to(
			b.global_position + Vector3(0.0, 0.2, 0.0))
		if jarak_sinar > 0.45:
			continue
		var jarak_kamera := asal.distance_to(titik)
		if jarak_kamera < jarak_terbaik:
			jarak_terbaik = jarak_kamera
			paling_hampir = b
	return paling_hampir


func _jarak_antara_jari() -> float:
	var titik: Array = _jari.values()
	if titik.size() < 2:
		return 0.0
	return (titik[0] as Vector2).distance_to(titik[1] as Vector2)


func _zoom_ke(nilai: float) -> void:
	_jarak = clampf(nilai, jarak_min, jarak_maks)


func _process(delta: float) -> void:
	# Dua jari hampir diam cukup lama: masuk mod pusing.
	if _dua_jari and _mod == "cubit" and _gerak_dua <= had_gerak_pusing:
		_masa_dua += delta
		if _masa_dua >= masa_calon_pusing:
			_mod = "putar"
			_atur_penunjuk(true)
	# Beralih perlahan kira-kira 0.4 saat bila perlu.
	_fokus = _fokus.lerp(_fokus_sasaran, minf(1.0, delta / 0.4))
	_letak_kamera(1.0)


func _atur_penunjuk(nilai: bool) -> void:
	if _penunjuk == null:
		return
	if nilai:
		_penunjuk.call("tunjuk")
	else:
		_penunjuk.call("sembunyi")


func _letak_kamera(laju: float) -> void:
	if _kamera == null:
		return
	var sasaran := _fokus
	var mengufuk := cos(_cerun) * _jarak
	var posisi := sasaran + Vector3(
		sin(_yaw) * mengufuk, -sin(_cerun) * _jarak, cos(_yaw) * mengufuk)
	_kamera.global_position = _kamera.global_position.lerp(posisi, laju)
	_kamera.look_at(sasaran, Vector3.UP)
