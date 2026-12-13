extends Node3D
## Watak kotak umum: dipakai oleh pemain dan NPC.
## Keadaan: DIAM, JALAN, LARI, ROBOH. Stat: kesihatan dan tenaga 0..100.
## Lari guna tenaga; jalan dan diam pulihkan tenaga. Jika tenaga habis semasa
## lari, watak turun ke JALAN dan tidak boleh lari sehingga tenaga cukup.
## Watak yang kesihatannya 0 masuk ROBOH dan kekal begitu.
## Hadapan watak ialah -Z. Cincin `Tanda` menunjukkan watak yang dipilih.

enum Keadaan { DIAM, JALAN, LARI, ROBOH }

## Dihantar bila keadaan watak berubah.
signal keadaan_berubah(keadaan: int)
## Dihantar bila kesihatan atau tenaga berubah.
signal stat_berubah(kesihatan: float, tenaga: float)
## Dihantar bila barang atau senjata dilengkapkan berubah.
signal inventori_berubah()

const HAD_INVENTORI := 8
## Kedudukan dan sudut asas senjata di tangan kanan watak.
const SUDUT_SENJATA_ASAS := Vector3(-20.0, 0.0, 0.0)
const KEDUDUKAN_SENJATA_ASAS := Vector3(0.226, 0.552, -0.02)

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
## NPC kekalkan tenaga penuh.
@export var tenaga_kekal := false

## Boleh diarah oleh pemain (tap tanah).
@export var boleh_diarah := true
## Kerosakan setiap serangan.
@export var kerosakan := 10.0
## Kerosakan tanpa senjata.
@export var kerosakan_tangan := 10.0
## Jarak untuk mula menyerang.
@export var jarak_serang := 1.2
## Selang antara dua serangan (saat).
@export var masa_serang := 1.0
## Busur: jarak tembak maksimum dan selang antara dua tembakan (saat).
@export var jarak_tembak_maks := 15.0
@export var masa_tembak := 0.8
## Kelajuan anak panah (meter per saat).
@export var kelajuan_anak_panah := 25.0
## Kejar sasaran yang jauh. NPC tidak mengejar, hanya balas bila dekat.
@export var kejar_sasaran := true

var kesihatan := 100.0
var tenaga := 100.0
var keadaan: int = Keadaan.DIAM

var _sasaran := Vector3.ZERO
var _ada_sasaran := false
var _tanda: Node3D
var _sasaran_serang: Node3D
var _sasaran_ambil: Node3D
var _baki_serang := 0.0
var _pangsi_senjata: Node3D
var _senjata_nampak: MeshInstance3D
var _tween_senjata: Tween
var _tween_badan: Tween
## Ofset kedudukan Badan dalam ruang watak (0, 0.67, 0). Senjata anak kepada
## Badan supaya ia ikut badan berpusing.
var _letak_badan := Vector3(0.0, 0.69, 0.0)
var _badan_asas := Vector3(0.0, 0.69, 0.0)
## Nod badan ringkas untuk gerakan jalan.
var _kaki_kiri: Node3D
var _kaki_kanan: Node3D
var _lutut_kiri: Node3D
var _lutut_kanan: Node3D
var _kasut_kiri: Node3D
var _kasut_kanan: Node3D
var _lengan_kiri: Node3D
var _lengan_kanan: Node3D
var _siku_kiri: Node3D
var _siku_kanan: Node3D
var _tangan_kiri: Node3D
var _tangan_kanan: Node3D
var _kepala: Node3D
## Rangka tulang dan mesh gabungan yang berkulit.
var _rangka: Skeleton3D
var _pegang_kepala: BoneAttachment3D
var _kepala_mesh: Node3D
var _mesh_gabung: MeshInstance3D
var _tulang := {}
var _jumlah_poligon := 0
var _tween_lengan: Tween
## Baki masa hayunan serangan dan sama ada kaki perlu terus berjalan.
var _hayun_baki := 0.0
var _hayun_jalan := false
## Fasa kitaran langkah (radian), baki masa langkah dan campuran lembut 0..1.
var _fasa_langkah := 0.0
var _masa_langkah := 0.0
var _campuran := 0.0
var _masa_nafas := 0.0
## Sudut asas lengan, dikira supaya tangan sampai ke pemegang senjata.
var _lengan_kiri_asas := Vector3.ZERO
var _lengan_kanan_asas := Vector3.ZERO
## Kedudukan senjata dalam ruang tangan kanan dan tangan kiri.
var _pegangan_kanan := Transform3D.IDENTITY
var _pegangan_kiri := Transform3D.IDENTITY

## Watak ringkas: badan, kaki, kasut, lengan, leher dan kepala berbingkai anak
## patung. Leher 0.075 m dari 0.90 m ke 0.975 m; dagu di 0.975 m; atas
## tengkorak 1.29 m. Tinggi penuh 1.297 m dengan rambut. Badan (pusat pinggul)
## di 0.69 m; badan 0.47 m ke 0.85 m, bahu menirus ke 0.91 m, camfer bulat
## 0.06 m tinggi di 0.90 m, tengkorak bujur 0.28 m di atas rahang menirus.
## Semua bahagian badan, leher dan kepala digabung menjadi satu mesh berkulit
## dengan Skeleton3D; muka dan rambut kekal berasingan.
const Bahagian := preload("res://scene/watak/bahagian.gd")
## Badan: lebar 0.38 m dan 0.22 m dalam di 0.85 m, menirus ke 0.21 m lebar di
## 0.91 m, pinggul mengecil ke 0.29 m. Camfer bulat 0.25 m lebar dan 0.06 m
## tinggi di 0.90 m (0.87 m ke 0.93 m) menutup hujung menirus supaya bahu
## licin, bukan rata, tanpa menenggelamkan leher.
const BADAN_PINGGUL := 0.47
const BADAN_BAHU := 0.91
const BADAN_BAHU_PENUH := 0.85
const BAHU_CAMFER_LEBAR := 0.25
const BAHU_CAMFER_TINGGI := 0.06
const BAHU_CAMFER_KEDUDUKAN := 0.90
## Leher menirus: 0.11 m lebar di bawah, 0.09 m di atas, 0.075 m tinggi,
## pusat 0.9375 m. Ia masuk ke dalam camfer dan dagu, jadi hanya 0.045 m
## kelihatan antara camfer (0.93 m) dan dagu (0.975 m). Berat pada tulang
## belakang supaya leher tidak meregang bila kepala berpusing.
const LEHER_BAWAH := 0.055
const LEHER_ATAS := 0.045
const LEHER_TINGGI := 0.075
const LEHER_KEDUDUKAN := 0.9375
const LEHER_SEGMEN := 12
## Kaki: pinggul 0.47 m, lutut 0.28 m, kasut bawah 0.00 m.
const KAKI_JARAK := 0.075
const KAKI_JEJARI := 0.075
## Peha: kapsul 0.24 m dari pinggul ke lutut.
const PEHA_TINGGI := 0.24
const PEHA_KEDUDUKAN := -0.095
## Lutut: pangsi kedua di 0.28 m.
const LUTUT_TINGGI := 0.28
## Betis: kapsul 0.26 m dari lutut ke kasut.
const BETIS_TINGGI := 0.26
const BETIS_KEDUDUKAN := -0.11
## Kasut: pusat 0.03 m dari tanah.
const KASUT_KEDUDUKAN := -0.25
## Lengan: bahu 0.89 m, dua bahagian 0.17 m dengan siku di tengah, tangan
## sfera 0.07 m di hujung.
const LENGAN_JARAK := 0.19
const LENGAN_TINGGI := 0.34
const LENGAN_JEJARI := 0.055
## Lengan tergantung ke bawah, hanya 6 darjah keluar dari badan.
const LENGAN_SUDUT := 6.0
## Kitaran langkah: 1.0 saat untuk sepasang langkah pada kelajuan jalan.
const MASA_KITARAN := 1.0
## Ayun kaki ke depan dan ke belakang, 24 darjah setiap arah.
const LANGKAH_SUDUT := 24.0
## Ayun tangan, berlawanan arah dengan kaki.
const LENGAN_AYUN := 16.0
## Lutut bengkok paling banyak 22 darjah semasa kaki diayun ke depan.
const LUTUT_BENGKOK := 22.0
## Badan naik-turun 0.02 m, goyang sisi 0.01 m dan guling 3 darjah.
const BADAN_OMBAK := 0.02
const BADAN_SISI := 0.01
const BADAN_GULING := 3.0
## Hujung kasut diangkat 8 darjah semasa kaki di belakang.
const KASUT_ANGKAT := 8.0
## Campuran lembut semasa mula dan berhenti berjalan (saat).
const LEMBUT_TUKAR := 0.15
## Pernafasan semasa berdiam: badan naik 0.005 m dalam 3 saat.
const NAFAS_TINGGI := 0.005
const NAFAS_MASA := 3.0
const NAFAS_AYUN := 2.0


## Tengkorak: 0.2816 m lebar, 0.30 m dalam, 0.28 m tinggi. Pusat 1.15 m,
## diaju 0.008 m ke hadapan supaya belakang kepala tidak bulat penuh.
const TENGKORAK_LEBAR := 0.2816
const TENGKORAK_TINGGI := 0.28
const TENGKORAK_DALAM := 0.30
## Pusat tengkorak dalam ruang Badan: 1.15 m - 0.69 m = 0.46 m.
const TENGKORAK_KEDUDUKAN := Vector3(0.0, 0.46, -0.008)
## Rahang menirus ikut garis muka: jejari 0.092 m di atas (1.025 m), 0.086 m
## di tengah dan 0.046 m di dagu (0.975 m). Hujung bawahnya kecil dan duduk
## di atas leher, jadi tiada cakera rata atau bebibir kelihatan.
const RAHANG_ATAS := 0.092
const RAHANG_TENGAH := 0.086
const RAHANG_BAWAH := 0.046
const RAHANG_ATAS_Y := 1.025
const RAHANG_TENGAH_Y := 0.995
const RAHANG_BAWAH_Y := 0.975
## Titik tulang kepala dan nod pemandu: pusat kepala 1.138 m.
const KEPALA_KEDUDUKAN := Vector3(0.0, 0.448, 0.0)
## Muka: separuh depan sfera 0.2816 x 0.3256 x 0.2948 m. Saiz mesh sama
## seperti kepala lama supaya unjuran PNG tidak berubah; pusatnya di 1.135 m.
const MUKA_MESH_LEBAR := 0.2816
const MUKA_MESH_TINGGI := 0.3256
const MUKA_MESH_DALAM := 0.2948
## Pusat muka dalam meter dunia, untuk potongan atas dan bawah mesh.
const MUKA_PUSAT_Y := 1.135
## Muka dipotong tepat pada garis dagu 0.975 m, dan di atas 1.28 m.
const MUKA_POTONG_BAWAH := 0.975
const MUKA_POTONG_ATAS := 1.28
## Muka duduk 0.003 m di bawah pusat tulang kepala, di depan tengkorak.
const MUKA_KEDUDUKAN := Vector3(0.0, 1.135 - 1.138, -0.0127)
## Warna kulit kosong pada kepala, #FCEBD5.
const WARNA_KULIT := Color8(252, 235, 213)
## Kawasan PNG yang diunjurkan ke kepala: separuh lebar 0.2059 m dan separuh
## tinggi 0.1663 m, iaitu 0.88 kali nilai kepala lama supaya muka tidak
## terkeluar.
const MUKA_LEBAR := 0.2059
const MUKA_TINGGI := 0.1663
## Lapisan rambut: sfera 1.05 kali kepala, tekstur dinaikkan 0.0895 UV supaya
## bangs duduk di atas mata.
const RAMBUT_BESAR := 1.05
const RAMBUT_ANJAK := 0.0895
## Warna pejal di belakang dan ubun rambut, disampel daripada PNG rambut.
const WARNA_RAMBUT := Color8(232, 160, 92)
## Baju: warna biru utama #2A7BC8 untuk lengan dan bahu.
const WARNA_BAJU := Color8(42, 123, 200)
## Seluar: warna zaitun #5A5140 yang sepadan dengan PNG seluar.
const WARNA_SELUAR := Color8(90, 81, 64)
## Busur dipegang di tangan kiri: pangsi di sisi kiri dekat tangan.
const KEDUDUKAN_BUSUR := Vector3(-0.226, 0.552, -0.02)

## Pilihan PNG setiap watak. NPC memilih sendiri dalam npc.gd.
@export var indeks_muka := 0
@export var indeks_rambut := 0
@export var indeks_baju := 0
## Warna darab untuk rambut. Putih = warna asal PNG.
@export var warna_rambut := Color(1.0, 1.0, 1.0)
## Warna darab untuk baju. Putih = warna asal PNG baju.
@export var rona_baju := Color(1.0, 1.0, 1.0)

const ANAK_PANAH_JALAN := "res://scene/busur/anak_panah.gd"
## Saiz busur: separuh panjang 0.45 m, lengkok 0.16 m ke depan.
const BUSUR_SEPARUH := 0.45
const BUSUR_LENGKOK := 0.16
const BUSUR_LEBAR := 0.03
const BUSUR_SEGMEN := 12

# Jejak bilah: riwayat kedudukan hujung senjata, dibina semula setiap frame.
# Ia hidup sepanjang hayunan serangan (0.45 saat).
const JEJAK_BILANGAN := 10
const JEJAK_HIDUP := 0.28
const JEJAK_SELANG := 0.02
const JEJAK_LEBAR := 0.06
const JEJAK_MASA := 0.45
## Hayunan serangan: 0.45 saat, tiga fasa 0.14 + 0.16 + 0.15. Kena pada
## sasaran 0.18 saat selepas mula, iaitu di tengah fasa hayun.
const HAYUN_MASA := 0.45
const HAYUN_ANGKAT := 0.14
const HAYUN_LENCONG := 0.16
const HAYUN_IKUT := 0.05
const HAYUN_BALIK := 0.10
const HAYUN_KENA := 0.18
var _jejak: MeshInstance3D
var _bahan_jejak: ShaderMaterial
var _titik_pos: Array[Vector3] = []
var _titik_sisi: Array[Vector3] = []
var _titik_umur: Array[float] = []
var _jejak_baki := 0.0
var _jejak_selang := 0.0
var _panjang_senjata := 0.0

## Barang yang dibawa: {id, nama, jenis, kerosakan, bilangan}.
var inventori: Array[Dictionary] = []
## Id senjata yang sedang dilengkapkan. Kosong = tiada senjata.
var senjata_dilengkapkan := ""


func _ready() -> void:
	kesihatan = kesihatan_maks
	tenaga = tenaga_maks
	_buat_tubuh()
	_buat_kepala()
	# Senjata dibina selepas lengan kerana ia ikut kedudukan tangan.
	_buat_senjata_nampak()
	_buat_jejak()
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


## Arahan pemain: jalan atau lari ke titik. Arahan ini membatalkan serangan.
func jalan_ke(titik: Vector3, lari := false) -> void:
	if keadaan == Keadaan.ROBOH:
		return
	_sasaran_serang = null
	_mula_bergerak(titik, lari)


## Mula bergerak tanpa membatalkan sasaran serangan (untuk kejar sasaran).
func _mula_bergerak(titik: Vector3, lari := false) -> void:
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
	if keadaan != Keadaan.ROBOH:
		tukar_keadaan(Keadaan.DIAM)


func sedang_jalan() -> bool:
	return _ada_sasaran


## Boleh lari hanya jika tenaga sudah cukup (atau masih penuh).
func boleh_lari() -> bool:
	return tenaga >= tenaga_lari_min


## Watak roboh tidak boleh dipilih atau diarah.
func boleh_dipilih() -> bool:
	return keadaan != Keadaan.ROBOH


## Boleh menerima arahan jalan daripada pemain.
func boleh_diarah_sekarang() -> bool:
	return boleh_diarah and keadaan != Keadaan.ROBOH


## Arahan serang: kejar sasaran, kemudian serang bila dekat.
func serang_watak(sasaran: Node3D) -> void:
	if keadaan == Keadaan.ROBOH or sasaran == null:
		return
	if sasaran.has_method("boleh_dipilih") and not sasaran.call("boleh_dipilih"):
		return
	_sasaran_serang = sasaran
	_ada_sasaran = false
	_baki_serang = 0.0
	if keadaan != Keadaan.LARI:
		tukar_keadaan(Keadaan.JALAN)


## Kerosakan serangan ikut senjata yang dilengkapkan.
func kerosakan_semasa() -> float:
	for barang in inventori:
		if barang["id"] == senjata_dilengkapkan:
			return float(barang["kerosakan"])
	return kerosakan_tangan


## Cuba tambah barang. Pulang false jika inventori penuh.
func tambah_barang(data: Dictionary) -> bool:
	for barang in inventori:
		if barang["id"] == data["id"]:
			barang["bilangan"] = int(barang["bilangan"]) + 1
			inventori_berubah.emit()
			return true
	if inventori.size() >= HAD_INVENTORI:
		return false
	inventori.append({
		"id": data["id"],
		"nama": data["nama"],
		"jenis": data["jenis"],
		"kerosakan": data["kerosakan"],
		"bilangan": 1,
	})
	inventori_berubah.emit()
	return true


## Lengkapkan senjata daripada inventori.
func lengkapkan_senjata(id: String) -> void:
	for barang in inventori:
		if barang["id"] == id and barang["jenis"] == "senjata":
			senjata_dilengkapkan = id
			_kemas_senjata_nampak()
			inventori_berubah.emit()
			return


## Guna ubat: pulihkan 30 kesihatan sehingga maksimum.
func guna_ubat() -> void:
	for i in inventori.size():
		var barang := inventori[i]
		if barang["id"] != "ubat":
			continue
		if kesihatan >= kesihatan_maks:
			return
		kesihatan = minf(kesihatan_maks, kesihatan + 30.0)
		barang["bilangan"] = int(barang["bilangan"]) - 1
		if int(barang["bilangan"]) <= 0:
			inventori.remove_at(i)
		stat_berubah.emit(kesihatan, tenaga)
		inventori_berubah.emit()
		return


## Arahan ambil barang: jalan ke barang, kemudian masukkan ke inventori.
func ambil_barang(barang: Node3D) -> void:
	if keadaan == Keadaan.ROBOH or barang == null:
		return
	_sasaran_serang = null
	_sasaran_ambil = barang
	_mula_bergerak(barang.global_position, false)


## Kotak senjata di sebelah tangan kanan watak. Tiada senjata = tersembunyi.
## Pangsi diletak di luar badan (badan 0.6 lebar, jadi 0.52 dari pusat) supaya
## seluruh senjata kelihatan dan pangkalnya dekat tangan.
func _buat_senjata_nampak() -> void:
	var badan := get_node_or_null("Badan") as Node3D
	var ibu: Node3D = badan if badan != null else self
	if badan != null:
		_letak_badan = badan.position
		_badan_asas = badan.position
	_pangsi_senjata = Node3D.new()
	_pangsi_senjata.name = "PangsiSenjata"
	ibu.add_child(_pangsi_senjata)
	_pangsi_senjata.position = _letak_senjata(KEDUDUKAN_SENJATA_ASAS)
	_pangsi_senjata.rotation_degrees = SUDUT_SENJATA_ASAS
	_pangsi_senjata.visible = false
	# Pegangan pada tangan: senjata duduk di tengah tangan, putaran lengan
	# berlawanan supaya bilah kekal tegak seperti sebelum berjalan.
	_pegangan_kanan = Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(SUDUT_SENJATA_ASAS.x), 0.0,
			deg_to_rad(-_lengan_kanan_asas.z))),
		Vector3(0.0, 0.0, -0.02))
	_pegangan_kiri = Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(SUDUT_SENJATA_ASAS.x), 0.0,
			deg_to_rad(-_lengan_kiri_asas.z))),
		Vector3(0.0, 0.0, -0.02))

	_senjata_nampak = MeshInstance3D.new()
	_senjata_nampak.name = "SenjataNampak"
	_senjata_nampak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pangsi_senjata.add_child(_senjata_nampak)
	_kemas_senjata_nampak()


## Saiz dan warna kotak senjata ikut jenis senjata. Mesh diletak supaya
## pangkal senjata berada dekat tangan, bukan di tengah badan.
func _kemas_senjata_nampak() -> void:
	if _senjata_nampak == null or _pangsi_senjata == null:
		return
	if senjata_dilengkapkan == "busur":
		_senjata_nampak.mesh = _mesh_busur()
		_senjata_nampak.material_override = _bahan_busur()
		_senjata_nampak.position = Vector3.ZERO
		_panjang_senjata = 0.0
		_kosongkan_jejak()
		_senjata_nampak.visible = true
		_pangsi_senjata.visible = true
		_pangsi_senjata.position = _letak_senjata(KEDUDUKAN_BUSUR)
		_pangsi_senjata.rotation_degrees = SUDUT_SENJATA_ASAS
		return
	var kotak := BoxMesh.new()
	var bahan := StandardMaterial3D.new()
	bahan.roughness = 0.7
	var panjang := 0.0
	match senjata_dilengkapkan:
		"kayu":
			panjang = 0.6
			kotak.size = Vector3(0.08, panjang, 0.08)
			bahan.albedo_color = Color(0.45, 0.3, 0.16)
		"pedang":
			panjang = 0.95
			kotak.size = Vector3(0.07, panjang, 0.07)
			bahan.albedo_color = Color(0.62, 0.66, 0.72)
			bahan.metallic = 0.3
		_:
			_pangsi_senjata.visible = false
			_senjata_nampak.visible = false
			_panjang_senjata = 0.0
			_kosongkan_jejak()
			return
	_panjang_senjata = panjang
	_senjata_nampak.mesh = kotak
	_senjata_nampak.material_override = bahan
	# Pangkal senjata di pangsi, hujung naik ke atas.
	_senjata_nampak.position = Vector3(0.0, panjang * 0.5, 0.0)
	if _bahan_jejak != null:
		match senjata_dilengkapkan:
			"kayu":
				_bahan_jejak.set_shader_parameter("warna",
					Color(1.0, 0.8, 0.35, 1.0))
			"pedang":
				_bahan_jejak.set_shader_parameter("warna",
					Color(0.75, 0.86, 1.0, 1.0))
	_senjata_nampak.visible = true
	_pangsi_senjata.visible = true
	_pangsi_senjata.position = _letak_senjata(KEDUDUKAN_SENJATA_ASAS)
	_pangsi_senjata.rotation_degrees = SUDUT_SENJATA_ASAS


## Senjata dan busur ikut tangan yang memegangnya semasa berjalan, supaya ia
## masih nampak dipegang walaupun tangan berayun. Semasa menyerang, tween
## senjata yang mengawal kedudukannya, jadi ini dilangkau.
func _ikut_tangan() -> void:
	if _pangsi_senjata == null or not _pangsi_senjata.visible:
		return
	if _tween_senjata != null and _tween_senjata.is_valid():
		return
	var tangan := _tangan_kiri if _genggam_busur() else _tangan_kanan
	var pegang := _pegangan_kiri if _genggam_busur() else _pegangan_kanan
	if tangan == null:
		return
	_pangsi_senjata.global_transform = tangan.global_transform * pegang


## Hayunan senjata tiga fasa (jumlah 0.45 s). Senjata tidak bergerak sendiri:
## ia ikut tangan kanan yang berputar dari pangsi bahu, jadi hujung bilah
## melukis lengkok penuh dan jejak bilah ikut hujung senjata.
## Tanpa senjata, badan bergerak sedikit supaya serangan masih nampak.
func _ayun_senjata() -> void:
	# Busur tidak diayun seperti bilah: ia kekal di hadapan menghala sasaran,
	# jadi serangan dekat hanya tolak badan.
	if _genggam_busur():
		_ayun_badan()
		return
	if _pangsi_senjata != null and _pangsi_senjata.visible:
		if _tween_senjata != null and _tween_senjata.is_valid():
			_tween_senjata.kill()
		# Kaki terus berjalan kalau watak memang sedang berjalan.
		_hayun_baki = HAYUN_MASA
		_hayun_jalan = _campuran > 0.5
		_ayun_badan_slash()
		_hayun_lengan_kanan()
		_mula_jejak()
		return
	var badan := get_node_or_null("Badan") as Node3D
	if badan == null:
		return
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(badan, "rotation_degrees:x", -14.0, 0.15)
	tween.tween_property(badan, "rotation_degrees:x", 0.0, 0.19)


## Lengkok nipis kayu dalam satah YZ tempatan, melengkung ke -Z (hadapan
## watak). Tali lurus di z = 0, iaitu di sisi watak, jadi lengkok membuka ke
## arah sasaran. Hujung atas dan bawah dijarakkan 0.9 m.
func _mesh_busur() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var jalur := PackedVector3Array()
	for i in BUSUR_SEGMEN + 1:
		var t := float(i) / float(BUSUR_SEGMEN)
		var y := lerpf(-BUSUR_SEPARUH, BUSUR_SEPARUH, t)
		var nisbah := 1.0 - pow(y / BUSUR_SEPARUH, 2.0)
		var z := -BUSUR_LENGKOK * nisbah
		jalur.append(Vector3(-BUSUR_LEBAR * 0.5, y, z))
		jalur.append(Vector3(BUSUR_LEBAR * 0.5, y, z))
	var permukaan := []
	permukaan.resize(Mesh.ARRAY_MAX)
	permukaan[Mesh.ARRAY_VERTEX] = jalur
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, permukaan)
	# Tali busur: jalur nipis lurus dari hujung bawah ke hujung atas.
	var tali := PackedVector3Array([
		Vector3(-0.004, -BUSUR_SEPARUH, 0.0),
		Vector3(0.004, -BUSUR_SEPARUH, 0.0),
		Vector3(-0.004, BUSUR_SEPARUH, 0.0),
		Vector3(0.004, BUSUR_SEPARUH, 0.0),
	])
	var permukaan_tali := []
	permukaan_tali.resize(Mesh.ARRAY_MAX)
	permukaan_tali[Mesh.ARRAY_VERTEX] = tali
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, permukaan_tali)
	return mesh


## Kayu untuk lengkok dan tali kelabu cair. Culling dimatikan supaya jalur
## nipis kelihatan dari kedua-dua belah.
func _bahan_busur() -> StandardMaterial3D:
	var bahan := StandardMaterial3D.new()
	bahan.albedo_color = Color(0.45, 0.3, 0.16)
	bahan.roughness = 0.8
	bahan.cull_mode = BaseMaterial3D.CULL_DISABLED
	return bahan


## Watak sedang memegang busur.
func _genggam_busur() -> bool:
	return senjata_dilengkapkan == "busur"


## Tembak anak panah ke arah sasaran. Busur diangkat ke depan dahulu, kemudian
## dilepas dan kembali ke tangan.
func _tembak(sasaran: Node3D) -> void:
	if sasaran == null or not is_instance_valid(sasaran):
		return
	_angkat_busur()
	# Anak panah keluar dari busur di depan dada, ikut pusingan watak, bukan
	# dari tengah badan atau dari belakang.
	var asal := to_global(Vector3(0.18, 1.0, -0.5))
	var titik := sasaran.global_position + Vector3(0.0, 0.8, 0.0)
	var arah := (titik - asal).normalized()
	if arah.length() < 0.001:
		return
	var skrip := load(ANAK_PANAH_JALAN) as GDScript
	if skrip == null:
		return
	var anak := skrip.new() as Node3D
	if anak == null:
		return
	var ibu := get_parent()
	if ibu == null:
		return
	ibu.add_child(anak)
	anak.global_position = asal + arah * 0.35
	anak.call("sediakan", self, sasaran, arah,
		kelajuan_anak_panah, kerosakan_semasa())


## Busur diangkat ke depan (-Z tempatan) dan dilepas semula dalam 0.3 saat.
## Busur kekal tegak dan lengkoknya kekal menghala ke sasaran (tiada pusingan
## sisi), jadi anak panah ikut arah yang sama.
func _angkat_busur() -> void:
	if _pangsi_senjata == null or not _pangsi_senjata.visible:
		return
	if _tween_senjata != null and _tween_senjata.is_valid():
		_tween_senjata.kill()
	_pangsi_senjata.position = _letak_senjata(KEDUDUKAN_BUSUR)
	_pangsi_senjata.rotation_degrees = SUDUT_SENJATA_ASAS
	_tween_senjata = create_tween()
	_tween_senjata.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_senjata.tween_property(_pangsi_senjata, "position",
		_letak_senjata(Vector3(0.18, 1.0, -0.5)), 0.12)
	_tween_senjata.parallel().tween_property(_pangsi_senjata, "rotation_degrees",
		Vector3.ZERO, 0.12)
	_tween_senjata.tween_property(_pangsi_senjata, "position",
		_letak_senjata(KEDUDUKAN_BUSUR), 0.18)
	_tween_senjata.parallel().tween_property(_pangsi_senjata, "rotation_degrees",
		SUDUT_SENJATA_ASAS, 0.18)


## Tukar kedudukan senjata dalam ruang watak kepada ruang Badan.
func _letak_senjata(titik: Vector3) -> Vector3:
	return titik - _letak_badan


## Badan berpusing ikut hayunan bilah: ke belakang 12 darjah semasa angkat,
## kemudian ke depan 18 darjah dengan satu langkah kecil 0.08 m, lalu balik.
## Masa sama dengan hayunan tangan supaya kedua-duanya serentak.
func _ayun_badan_slash() -> void:
	var badan := get_node_or_null("Badan") as Node3D
	if badan == null:
		return
	if _tween_badan != null and _tween_badan.is_valid():
		_tween_badan.kill()
	badan.rotation_degrees = Vector3.ZERO
	badan.position = _badan_asas
	_tween_badan = create_tween()
	_tween_badan.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Fasa 1: angkat pedang, badan pusing sedikit ke belakang.
	_tween_badan.tween_property(badan, "rotation_degrees:y", -12.0,
		HAYUN_ANGKAT)
	# Fasa 2: hayun laju ke hadapan dan melangkah 0.08 m ke depan.
	_tween_badan.tween_property(badan, "rotation_degrees:y", 18.0,
		HAYUN_LENCONG)
	_tween_badan.parallel().tween_property(badan, "position",
		_badan_asas + Vector3(0.0, 0.0, -0.08), HAYUN_LENCONG)
	# Fasa 3: ikut lajak sedikit, kemudian balik lembut ke asal.
	_tween_badan.tween_property(badan, "rotation_degrees:y", 22.0,
		HAYUN_IKUT)
	_tween_badan.tween_property(badan, "rotation_degrees:y", 0.0,
		HAYUN_BALIK)
	_tween_badan.parallel().tween_property(badan, "position", _badan_asas,
		HAYUN_BALIK)


## Badan berpusing sedikit ke belakang, kemudian ke depan ke arah musuh dengan
## condong dan anjakan kecil, lalu balik. Dipakai untuk busur dan serangan
## tanpa senjata.
func _ayun_badan() -> void:
	var badan := get_node_or_null("Badan") as Node3D
	if badan == null:
		return
	if _tween_badan != null and _tween_badan.is_valid():
		_tween_badan.kill()
	badan.rotation_degrees = Vector3.ZERO
	badan.position = _badan_asas
	_tween_badan = create_tween()
	_tween_badan.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Fasa angkat: pusing sedikit ke belakang.
	_tween_badan.tween_property(badan, "rotation_degrees",
		Vector3(0.0, -8.0, 0.0), 0.10)
	_tween_badan.parallel().tween_property(badan, "position",
		_badan_asas + Vector3(0.0, 0.0, 0.02), 0.10)
	# Fasa swing: pusing ke arah musuh, condong ke depan, badan ke depan.
	_tween_badan.tween_property(badan, "rotation_degrees",
		Vector3(-6.0, 33.0, 0.0), 0.14)
	_tween_badan.parallel().tween_property(badan, "position",
		_badan_asas + Vector3(0.0, 0.0, -0.10), 0.14)
	# Fasa balik: kembali lembut ke arah asal.
	_tween_badan.tween_property(badan, "rotation_degrees", Vector3.ZERO, 0.14)
	_tween_badan.parallel().tween_property(badan, "position", _badan_asas, 0.14)


## Bahan warna rata untuk bahagian badan. Semua bahagian guna lorekan biasa
## supaya warna baju dan seluar kekal beza antara watak.
func _bahan_warna(warna: Color) -> StandardMaterial3D:
	var bahan := StandardMaterial3D.new()
	bahan.albedo_color = warna
	bahan.roughness = 0.85
	return bahan


## Kumpulan vertex untuk satu bahan dalam mesh gabungan.
class KumpulanMesh:
	var vert := PackedVector3Array()
	var norm := PackedVector3Array()
	var uv := PackedVector2Array()
	var indeks := PackedInt32Array()
	var tulang := PackedInt32Array()
	var berat := PackedFloat32Array()
	var bahan: Material


## Badan manusia ringkas digabung menjadi satu mesh berkulit. Satu `ArrayMesh`
## memegang badan, bahu, camfer, lengan, tangan, kaki dan kasut. Muka dan
## rambut kekal berasingan kerana ia guna shader sendiri (nod anak tulang
## kepala). Nod pemandu tanpa mesh masih dikawal oleh gerakan sedia ada, dan
## `_kemas_tulang` menyalin putarannya ke tulang setiap frame.
func _buat_tubuh() -> void:
	var badan := get_node_or_null("Badan") as Node3D
	if badan == null or badan.get_node_or_null("KakiKiri") != null:
		return
	# Baju: tekstur belang dibalut penuh pada silinder badan. UV silinder
	# membalut 360 darjah dan jahitan sudah berada di belakang badan.
	var tekstur_baju := Bahagian.muat_tekstur(Bahagian.laluan(Bahagian.BAJU, indeks_baju))
	var bahan_badan := StandardMaterial3D.new()
	if tekstur_baju != null:
		bahan_badan.albedo_texture = tekstur_baju
		bahan_badan.texture_repeat = true
		bahan_badan.uv1_scale = Vector3(1.0, 1.04, 1.0)
		bahan_badan.albedo_color = rona_baju
	else:
		bahan_badan.albedo_color = WARNA_BAJU * rona_baju
	bahan_badan.roughness = 0.85
	bahan_badan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Seluar: warna pejal zaitun gelap yang sepadan dengan PNG seluar.
	var bahan_seluar := _bahan_warna(WARNA_SELUAR.srgb_to_linear())
	bahan_seluar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Lengan dan bahu guna warna pejal yang sama dengan warna_baju baju.
	var bahan_baju_semua := _bahan_warna((WARNA_BAJU * rona_baju).srgb_to_linear())
	bahan_baju_semua.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bahan_kasut := _bahan_warna(Color(0.12, 0.11, 0.1))
	var bahan_kulit := _bahan_warna(WARNA_KULIT.srgb_to_linear())

	# Nod pemandu tanpa mesh. Gerakan jalan, slash dan serangan masih menulis
	# pada nod ini, jadi tingkah laku lama kekal.
	_kaki_kiri = _buat_kaki(badan, "KakiKiri", -KAKI_JARAK, "LututKiri")
	_kaki_kanan = _buat_kaki(badan, "KakiKanan", KAKI_JARAK, "LututKanan")
	_lutut_kiri = _kaki_kiri.get_node("LututKiri") as Node3D
	_lutut_kanan = _kaki_kanan.get_node("LututKanan") as Node3D
	_kasut_kiri = _lutut_kiri.get_node("Kasut") as Node3D
	_kasut_kanan = _lutut_kanan.get_node("Kasut") as Node3D
	_lengan_kiri = _buat_lengan(badan, "LenganKiri", -LENGAN_JARAK)
	_lengan_kanan = _buat_lengan(badan, "LenganKanan", LENGAN_JARAK)
	_siku_kiri = _lengan_kiri.get_node("Siku") as Node3D
	_siku_kanan = _lengan_kanan.get_node("Siku") as Node3D
	_tangan_kiri = _lengan_kiri.get_node("Siku/Tangan") as Node3D
	_tangan_kanan = _lengan_kanan.get_node("Siku/Tangan") as Node3D
	# Kedua-dua lengan tergantung ke bawah, sedikit keluar dari badan.
	_lengan_kiri.rotation_degrees = Vector3(0.0, 0.0, -LENGAN_SUDUT)
	_lengan_kanan.rotation_degrees = Vector3(0.0, 0.0, LENGAN_SUDUT)
	_lengan_kiri_asas = _lengan_kiri.rotation_degrees
	_lengan_kanan_asas = _lengan_kanan.rotation_degrees

	# Rangka: satu tulang bagi setiap bahagian yang bergerak.
	_rangka = Skeleton3D.new()
	_rangka.name = "Rangka"
	badan.add_child(_rangka)
	var b_root := _tambah_tulang(_rangka, "root", -1,
		Vector3(0.0, -_letak_badan.y, 0.0), 0.0)
	var b_pinggul := _tambah_tulang(_rangka, "pinggul", b_root,
		Vector3(0.0, BADAN_PINGGUL, 0.0), 0.0)
	var b_belakang := _tambah_tulang(_rangka, "tulang_belakang", b_pinggul,
		Vector3.ZERO, 0.0)
	# Tulang kepala ikut pusat kepala baharu di 1.058 m.
	var b_kepala := _tambah_tulang(_rangka, "kepala", b_belakang,
		Vector3(0.0, KEPALA_KEDUDUKAN.y + _letak_badan.y - BADAN_PINGGUL, 0.0),
		0.0)
	var b_peha_kiri := _tambah_tulang(_rangka, "peha_kiri", b_pinggul,
		Vector3(-KAKI_JARAK, 0.0, 0.0), 0.0)
	var b_betis_kiri := _tambah_tulang(_rangka, "betis_kiri", b_peha_kiri,
		Vector3(0.0, LUTUT_TINGGI - BADAN_PINGGUL, 0.0), 0.0)
	var b_kasut_kiri := _tambah_tulang(_rangka, "kasut_kiri", b_betis_kiri,
		Vector3(0.0, KASUT_KEDUDUKAN, 0.0), 0.0)
	var b_peha_kanan := _tambah_tulang(_rangka, "peha_kanan", b_pinggul,
		Vector3(KAKI_JARAK, 0.0, 0.0), 0.0)
	var b_betis_kanan := _tambah_tulang(_rangka, "betis_kanan", b_peha_kanan,
		Vector3(0.0, LUTUT_TINGGI - BADAN_PINGGUL, 0.0), 0.0)
	var b_kasut_kanan := _tambah_tulang(_rangka, "kasut_kanan", b_betis_kanan,
		Vector3(0.0, KASUT_KEDUDUKAN, 0.0), 0.0)
	var b_bahu_kiri := _tambah_tulang(_rangka, "bahu_kiri", b_belakang,
		Vector3(-LENGAN_JARAK, 0.89 - BADAN_PINGGUL, 0.0), -LENGAN_SUDUT)
	var b_lengan_kiri := _tambah_tulang(_rangka, "lengan_kiri", b_bahu_kiri,
		Vector3(0.0, -LENGAN_TINGGI * 0.5, 0.0), 0.0)
	var b_bahu_kanan := _tambah_tulang(_rangka, "bahu_kanan", b_belakang,
		Vector3(LENGAN_JARAK, 0.89 - BADAN_PINGGUL, 0.0), LENGAN_SUDUT)
	var b_lengan_kanan := _tambah_tulang(_rangka, "lengan_kanan", b_bahu_kanan,
		Vector3(0.0, -LENGAN_TINGGI * 0.5, 0.0), 0.0)

	# Kulit: setiap tulang diikat pada kedudukan rehatnya (inverse bind).
	var kulit := Skin.new()
	for i in _rangka.get_bone_count():
		kulit.add_bind(i, _rangka.get_bone_global_rest(i).affine_inverse())

	# Semua geometri dibina dalam ruang Badan pada pose rehat.
	var kumpulan: Array = []
	# Bawah badan: silinder bertekstur, tepi bawah dibulatkan dengan sfera nipis
	# 0.29 m lebar dan 0.08 m tinggi di 0.48 m supaya punggung tidak tajam.
	var silinder_bawah := CylinderMesh.new()
	silinder_bawah.top_radius = 0.19
	silinder_bawah.bottom_radius = 0.145
	silinder_bawah.height = BADAN_BAHU_PENUH - BADAN_PINGGUL
	silinder_bawah.radial_segments = 12
	silinder_bawah.rings = 1
	# Penutup atas dan bawah tersembunyi di dalam sfera dan bahu; buang penutup
	# itu untuk jimat poligon.
	silinder_bawah.cap_top = false
	silinder_bawah.cap_bottom = false
	_tambah_bahagian(silinder_bawah,
		Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.579)),
			Vector3(0.0,
				(BADAN_PINGGUL + BADAN_BAHU_PENUH) * 0.5 - _letak_badan.y, 0.0)),
		b_belakang, bahan_badan, kumpulan)
	var sfera_bawah := SphereMesh.new()
	sfera_bawah.radius = 0.145
	sfera_bawah.height = 0.08
	sfera_bawah.radial_segments = 10
	sfera_bawah.rings = 4
	_tambah_bahagian(sfera_bawah,
		Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.58)),
			Vector3(0.0, 0.48 - _letak_badan.y, 0.0)),
		b_belakang, bahan_badan, kumpulan)
	# Sedikit kelengkungan di tengah badan supaya tepi sisi tidak lurus tebing.
	var sfera_perut := SphereMesh.new()
	sfera_perut.radius = 0.175
	sfera_perut.height = 0.26
	sfera_perut.radial_segments = 12
	sfera_perut.rings = 4
	_tambah_bahagian(sfera_perut,
		Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.579)),
			Vector3(0.0, 0.65 - _letak_badan.y, 0.0)),
		b_belakang, bahan_badan, kumpulan)
	# Bahu menirus: 0.38 m lebar di 0.85 m, 0.21 m lebar di 0.91 m.
	var silinder_bahu := CylinderMesh.new()
	silinder_bahu.top_radius = 0.105
	silinder_bahu.bottom_radius = 0.19
	silinder_bahu.height = BADAN_BAHU - BADAN_BAHU_PENUH
	silinder_bahu.radial_segments = 12
	silinder_bahu.rings = 1
	# Penutup bawah dan atas tersembunyi di dalam badan dan camfer.
	silinder_bahu.cap_top = false
	silinder_bahu.cap_bottom = false
	_tambah_bahagian(silinder_bahu,
		Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.579)),
			Vector3(0.0,
				(BADAN_BAHU + BADAN_BAHU_PENUH) * 0.5 - _letak_badan.y, 0.0)),
		b_belakang, bahan_baju_semua, kumpulan)
	# Camfer bulat 0.25 x 0.09 m di atas hujung menirus.
	var sfera_camfer := SphereMesh.new()
	sfera_camfer.radius = BAHU_CAMFER_LEBAR * 0.5
	sfera_camfer.height = BAHU_CAMFER_TINGGI
	sfera_camfer.radial_segments = 14
	sfera_camfer.rings = 4
	_tambah_bahagian(sfera_camfer,
		Transform3D(Basis().scaled(Vector3(1.0, 1.0, 0.5)),
			Vector3(0.0, BAHU_CAMFER_KEDUDUKAN - _letak_badan.y, 0.0)),
		b_belakang, bahan_baju_semua, kumpulan)
	# Sfera kecil di bahu supaya hujung badan tidak lurus tajam.
	for sisi in [-1.0, 1.0]:
		var sfera_bahu := SphereMesh.new()
		sfera_bahu.radius = 0.07
		sfera_bahu.height = 0.14
		sfera_bahu.radial_segments = 6
		sfera_bahu.rings = 3
		_tambah_bahagian(sfera_bahu,
			Transform3D(Basis(), Vector3(sisi * 0.17, 0.89 - _letak_badan.y, 0.0)),
			b_belakang, bahan_baju_semua, kumpulan)

	# Leher menirus: 0.11 m lebar di bawah, 0.09 m di atas, dari 0.90 m ke
	# 0.975 m. Ia masuk ke dalam camfer dan dagu, jadi hanya 0.045 m kelihatan.
	var silinder_leher := CylinderMesh.new()
	silinder_leher.top_radius = LEHER_ATAS
	silinder_leher.bottom_radius = LEHER_BAWAH
	silinder_leher.height = LEHER_TINGGI
	silinder_leher.radial_segments = LEHER_SEGMEN
	silinder_leher.rings = 1
	_tambah_bahagian(silinder_leher,
		Transform3D(Basis(), Vector3(0.0, LEHER_KEDUDUKAN - _letak_badan.y, 0.0)),
		b_belakang, bahan_kulit, kumpulan)
	# Nod pemandu leher: tiada mesh, hanya penanda kedudukan leher.
	var leher := Node3D.new()
	leher.name = "Leher"
	leher.position = Vector3(0.0, LEHER_KEDUDUKAN - _letak_badan.y, 0.0)
	badan.add_child(leher)

	# Tengkorak: bujur 0.2816 x 0.28 x 0.30 m di 1.15 m. Dalam lebih panjang
	# daripada lebar supaya kepala tidak bulat seperti bola.
	var sfera_tengkorak := SphereMesh.new()
	sfera_tengkorak.radius = TENGKORAK_LEBAR * 0.5
	sfera_tengkorak.height = TENGKORAK_TINGGI
	sfera_tengkorak.radial_segments = 12
	sfera_tengkorak.rings = 5
	_tambah_bahagian(sfera_tengkorak,
		Transform3D(Basis().scaled(Vector3(1.0, 1.0,
			TENGKORAK_DALAM / TENGKORAK_LEBAR)), TENGKORAK_KEDUDUKAN),
		b_kepala, bahan_kulit, kumpulan)
	# Rahang menirus ikut garis muka. Tiada penutup rata terdedah: bumbung
	# naik ke dalam tengkorak dan dagu ditutup di dalam camfer bahu.
	_tambah_bahagian(_mesh_rahang(), Transform3D(), b_kepala, bahan_kulit, kumpulan)

	# Lengan: lengan atas ikut tulang bahu, lengan bawah dan tangan ikut tulang
	# lengan. Tangan sfera kekal bulat.
	var separuh_lengan := LENGAN_TINGGI * 0.5
	for sisi in [-1.0, 1.0]:
		var lengan := _lengan_kiri if sisi < 0.0 else _lengan_kanan
		var siku := _siku_kiri if sisi < 0.0 else _siku_kanan
		var bahu_t := b_bahu_kiri if sisi < 0.0 else b_bahu_kanan
		var lengan_t := b_lengan_kiri if sisi < 0.0 else b_lengan_kanan
		var kapsul := CapsuleMesh.new()
		kapsul.radius = LENGAN_JEJARI
		kapsul.height = separuh_lengan
		kapsul.radial_segments = 6
		kapsul.rings = 1
		_tambah_bahagian(kapsul,
			lengan.transform * Transform3D(Basis(),
				Vector3(0.0, -separuh_lengan * 0.5, 0.0)),
			bahu_t, bahan_baju_semua, kumpulan)
		var silinder_baju := CylinderMesh.new()
		silinder_baju.top_radius = 0.075
		silinder_baju.bottom_radius = 0.075
		silinder_baju.height = 0.12
		silinder_baju.radial_segments = 6
		silinder_baju.rings = 1
		_tambah_bahagian(silinder_baju,
			lengan.transform * Transform3D(Basis(), Vector3(0.0, -0.06, 0.0)),
			bahu_t, bahan_baju_semua, kumpulan)
		var kapsul_bawah := CapsuleMesh.new()
		kapsul_bawah.radius = LENGAN_JEJARI
		kapsul_bawah.height = separuh_lengan
		kapsul_bawah.radial_segments = 6
		kapsul_bawah.rings = 1
		_tambah_bahagian(kapsul_bawah,
			lengan.transform * siku.transform * Transform3D(Basis(),
				Vector3(0.0, -separuh_lengan * 0.5, 0.0)),
			lengan_t, bahan_baju_semua, kumpulan)
		var sfera_tangan := SphereMesh.new()
		sfera_tangan.radius = 0.035
		sfera_tangan.height = 0.07
		sfera_tangan.radial_segments = 6
		sfera_tangan.rings = 3
		_tambah_bahagian(sfera_tangan,
			lengan.transform * siku.transform * Transform3D(Basis(),
				Vector3(0.0, -separuh_lengan, 0.0)),
			lengan_t, bahan_kulit, kumpulan)

	# Kaki: peha ikut tulang peha, betis ikut tulang betis, kasut ikut tulang
	# kasut. Kasut sfera ditekan rata kekal di bawah kaki.
	for sisi in [-1.0, 1.0]:
		var kaki := _kaki_kiri if sisi < 0.0 else _kaki_kanan
		var lutut := _lutut_kiri if sisi < 0.0 else _lutut_kanan
		var kasut := _kasut_kiri if sisi < 0.0 else _kasut_kanan
		var peha_t := b_peha_kiri if sisi < 0.0 else b_peha_kanan
		var betis_t := b_betis_kiri if sisi < 0.0 else b_betis_kanan
		var kasut_t := b_kasut_kiri if sisi < 0.0 else b_kasut_kanan
		var kapsul_peha := CapsuleMesh.new()
		kapsul_peha.radius = KAKI_JEJARI
		kapsul_peha.height = PEHA_TINGGI
		kapsul_peha.radial_segments = 6
		kapsul_peha.rings = 1
		_tambah_bahagian(kapsul_peha,
			kaki.transform * Transform3D(Basis(), Vector3(0.0, PEHA_KEDUDUKAN, 0.0)),
			peha_t, bahan_seluar, kumpulan)
		var kapsul_betis := CapsuleMesh.new()
		kapsul_betis.radius = KAKI_JEJARI
		kapsul_betis.height = BETIS_TINGGI
		kapsul_betis.radial_segments = 6
		kapsul_betis.rings = 1
		_tambah_bahagian(kapsul_betis,
			kaki.transform * lutut.transform * Transform3D(Basis(),
				Vector3(0.0, BETIS_KEDUDUKAN, 0.0)),
			betis_t, bahan_seluar, kumpulan)
		var sfera_kasut := SphereMesh.new()
		sfera_kasut.radius = 0.06
		sfera_kasut.height = 0.06
		sfera_kasut.radial_segments = 6
		sfera_kasut.rings = 3
		_tambah_bahagian(sfera_kasut,
			kaki.transform * lutut.transform * kasut.transform * Transform3D(
				Basis().scaled(Vector3(1.0, 1.0, 1.3333)), Vector3.ZERO),
			kasut_t, bahan_kasut, kumpulan)

	# Satu ArrayMesh, satu MeshInstance3D, beberapa permukaan ikut bahan.
	var mesh_gab := ArrayMesh.new()
	for k in kumpulan:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = k.vert
		arr[Mesh.ARRAY_NORMAL] = k.norm
		arr[Mesh.ARRAY_TEX_UV] = k.uv
		arr[Mesh.ARRAY_BONES] = k.tulang
		arr[Mesh.ARRAY_WEIGHTS] = k.berat
		arr[Mesh.ARRAY_INDEX] = k.indeks
		mesh_gab.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh_gab.surface_set_material(mesh_gab.get_surface_count() - 1, k.bahan)
		_jumlah_poligon += int(k.indeks.size() / 3.0)
	_mesh_gabung = MeshInstance3D.new()
	_mesh_gabung.name = "BadanGabung"
	_mesh_gabung.mesh = mesh_gab
	_mesh_gabung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	badan.add_child(_mesh_gabung)
	_mesh_gabung.skeleton = _mesh_gabung.get_path_to(_rangka)
	_mesh_gabung.skin = kulit


## Tambah satu tulang rehat. `pos` ialah kedudukan dalam ruang ibu bapa dan
## `sudut_z` darjah putaran pada paksi z, sama seperti nod pemandu.
func _tambah_tulang(rangka: Skeleton3D, nama: String, induk: int,
		pos: Vector3, sudut_z: float) -> int:
	var idx := rangka.get_bone_count()
	rangka.add_bone(nama)
	if induk >= 0:
		rangka.set_bone_parent(idx, induk)
	var putar := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(sudut_z))
	rangka.set_bone_rest(idx, Transform3D(putar, pos))
	rangka.set_bone_pose(idx, Transform3D(putar, pos))
	_tulang[nama] = idx
	return idx


## Kumpulan vertex bagi satu bahan. Kumpulan dicipta sekali sahaja.
func _kumpulan_bahan(kumpulan: Array, bahan: Material) -> KumpulanMesh:
	for k in kumpulan:
		if k.bahan == bahan:
			return k
	var baharu := KumpulanMesh.new()
	baharu.bahan = bahan
	kumpulan.append(baharu)
	return baharu


## Salin satu mesh asas ke kumpulan, dengan transform dan berat tulang 1.0.
func _tambah_bahagian(mesh: Mesh, xform: Transform3D, tulang: int,
		bahan: Material, kumpulan: Array) -> void:
	var k := _kumpulan_bahan(kumpulan, bahan)
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var indeks: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var asas := k.vert.size()
	var putar := xform.basis.inverse().transposed()
	for i in v.size():
		k.vert.append(xform * v[i])
		k.norm.append((putar * n[i]).normalized() if i < n.size() else Vector3.UP)
		k.uv.append(uv[i] if i < uv.size() else Vector2.ZERO)
		k.tulang.append(tulang)
		k.tulang.append(0)
		k.tulang.append(0)
		k.tulang.append(0)
		k.berat.append(1.0)
		k.berat.append(0.0)
		k.berat.append(0.0)
		k.berat.append(0.0)
	if indeks.is_empty():
		for i in v.size():
			k.indeks.append(asas + i)
	else:
		for i in indeks.size():
			k.indeks.append(asas + indeks[i])


## Nod pemandu kaki: pangsi pinggul di 0.47 m, pangsi lutut di 0.28 m dan
## kasut di 0.03 m. Mesh digabung dalam `_buat_tubuh`.
func _buat_kaki(ibu: Node3D, nama: String, x: float, nama_lutut: String) -> Node3D:
	var pinggul := Node3D.new()
	pinggul.name = nama
	pinggul.position = Vector3(x, BADAN_PINGGUL - _letak_badan.y, 0.0)
	ibu.add_child(pinggul)
	var lutut := Node3D.new()
	lutut.name = nama_lutut
	lutut.position = Vector3(0.0, LUTUT_TINGGI - BADAN_PINGGUL, 0.0)
	pinggul.add_child(lutut)
	var kasut := Node3D.new()
	kasut.name = "Kasut"
	kasut.position = Vector3(0.0, KASUT_KEDUDUKAN, 0.0)
	lutut.add_child(kasut)
	return pinggul


## Nod pemandu lengan: pangsi di bahu (0.89 m), siku di tengah dan tangan di
## hujung. Mesh digabung dalam `_buat_tubuh`.
func _buat_lengan(ibu: Node3D, nama: String, x: float) -> Node3D:
	var pangsi := Node3D.new()
	pangsi.name = nama
	pangsi.position = Vector3(x, 0.89 - _letak_badan.y, 0.0)
	ibu.add_child(pangsi)
	var siku := Node3D.new()
	siku.name = "Siku"
	siku.position = Vector3(0.0, -LENGAN_TINGGI * 0.5, 0.0)
	pangsi.add_child(siku)
	var tangan := Node3D.new()
	tangan.name = "Tangan"
	tangan.position = Vector3(0.0, -LENGAN_TINGGI * 0.5, 0.0)
	siku.add_child(tangan)
	return pangsi


## Gerakan badan semasa berjalan dan berdiam. Kaki berputar dari pinggul,
## lutut bengkok, tangan berlawanan arah dengan kaki, badan naik-turun dan
## bergoyang sisi. Semua guna sinus licin dan dicampur lembut 0.15 saat.
func _kemas_gerak(delta: float) -> void:
	if _kaki_kiri == null or _kaki_kanan == null:
		return
	# Semasa menyerang: kalau watak sedang berjalan, kaki terus melangkah di
	# tempat sampai hayunan habis. Kalau diam, kaki kekal diam.
	if _hayun_baki > 0.0:
		_hayun_baki = maxf(0.0, _hayun_baki - delta)
		if _hayun_jalan:
			_masa_langkah = maxf(_masa_langkah, 0.1)
			_fasa_langkah = fmod(_fasa_langkah
				+ delta * TAU / MASA_KITARAN, TAU)
	var mahu := 1.0 if _masa_langkah > 0.0 else 0.0
	_masa_langkah = maxf(0.0, _masa_langkah - delta)
	_campuran = move_toward(_campuran, mahu, delta / LEMBUT_TUKAR)
	_masa_nafas += delta
	var b := _campuran
	var ayun := sin(_fasa_langkah)
	var kos2 := cos(_fasa_langkah * 2.0)
	# Kaki kiri dan kanan berlawanan fasa: satu depan, satu belakang.
	var sudut_kiri := LANGKAH_SUDUT * ayun * b
	var sudut_kanan := -LANGKAH_SUDUT * ayun * b
	# Lutut bengkok semasa kaki diayun ke depan, hampir lurus semasa menapak.
	var lutut_kiri := -LUTUT_BENGKOK * maxf(0.0, cos(_fasa_langkah)) * b
	var lutut_kanan := -LUTUT_BENGKOK * maxf(0.0, -cos(_fasa_langkah)) * b
	_kaki_kiri.rotation_degrees.x = sudut_kiri
	_kaki_kanan.rotation_degrees.x = sudut_kanan
	_lutut_kiri.rotation_degrees.x = lutut_kiri
	_lutut_kanan.rotation_degrees.x = lutut_kanan
	# Kasut rata di tanah, hujung diangkat sedikit semasa kaki di belakang.
	_kasut_kiri.rotation_degrees.x = -(sudut_kiri + lutut_kiri) \
		+ KASUT_ANGKAT * maxf(0.0, -ayun) * b
	_kasut_kanan.rotation_degrees.x = -(sudut_kanan + lutut_kanan) \
		+ KASUT_ANGKAT * maxf(0.0, ayun) * b
	# Tangan berlawanan arah dengan kaki: kaki kanan depan, tangan kanan belakang.
	var ayun_tangan := LENGAN_AYUN * ayun * b
	var nafas_ayun := NAFAS_AYUN * sin(_masa_nafas * TAU / NAFAS_MASA) \
		* (1.0 - b)
	if _lengan_kiri != null:
		_lengan_kiri.rotation_degrees = _lengan_kiri_asas \
			+ Vector3(-ayun_tangan + nafas_ayun, 0.0, 0.0)
	if _lengan_kanan != null \
			and not (_tween_lengan != null and _tween_lengan.is_valid()):
		_lengan_kanan.rotation_degrees = _lengan_kanan_asas \
			+ Vector3(ayun_tangan + nafas_ayun, 0.0, 0.0)
	# Badan: naik 0.02 m dua kali setiap kitaran, goyang sisi 0.01 m dan guling
	# 3 darjah. Semasa berdiam, badan bernafas 0.005 m.
	var ombak := BADAN_OMBAK * 0.5 * kos2 * b
	var sisi := BADAN_SISI * ayun * b
	var guling := BADAN_GULING * ayun * b
	var nafas := NAFAS_TINGGI * 0.5 \
		* (1.0 - cos(_masa_nafas * TAU / NAFAS_MASA)) * (1.0 - b)
	var badan := get_node_or_null("Badan") as Node3D
	if badan != null and not (_tween_badan != null and _tween_badan.is_valid()):
		badan.position = _badan_asas + Vector3(sisi, ombak + nafas, 0.0)
		badan.rotation_degrees = Vector3(0.0, 0.0, guling)
	# Kepala tidak ikut naik-turun badan supaya muka tidak bergoyang kuat.
	if _kepala != null:
		_kepala.position.y = KEPALA_KEDUDUKAN.y - ombak


## Salin putaran nod pemandu ke tulang rangka setiap frame. Tulang statik
## (root, pinggul, tulang belakang) kekal pada pose rehat. Badan dan kepala
## masih bergerak melalui nod Badan sendiri, jadi roboh dan slash tidak berubah.
func _kemas_tulang() -> void:
	if _rangka == null:
		return
	var root := Transform3D(Basis(), Vector3(0.0, -_letak_badan.y, 0.0))
	var pinggul := Transform3D(Basis(),
		Vector3(0.0, BADAN_PINGGUL - _letak_badan.y, 0.0))
	var belakang := pinggul
	var kepala := belakang * Transform3D(Basis(),
		Vector3(0.0, KEPALA_KEDUDUKAN.y + _letak_badan.y - BADAN_PINGGUL, 0.0))
	_rangka.set_bone_pose(_tulang["root"], root)
	_rangka.set_bone_pose(_tulang["pinggul"], root.affine_inverse() * pinggul)
	_rangka.set_bone_pose(_tulang["tulang_belakang"],
		pinggul.affine_inverse() * belakang)
	_rangka.set_bone_pose(_tulang["kepala"], belakang.affine_inverse() * kepala)
	for sisi in ["kiri", "kanan"]:
		var kaki := _kaki_kiri if sisi == "kiri" else _kaki_kanan
		var lutut := _lutut_kiri if sisi == "kiri" else _lutut_kanan
		var kasut := _kasut_kiri if sisi == "kiri" else _kasut_kanan
		var peha := kaki.transform
		var betis := peha * lutut.transform
		var kaki_kasut := betis * kasut.transform
		_rangka.set_bone_pose(_tulang["peha_" + sisi],
			pinggul.affine_inverse() * peha)
		_rangka.set_bone_pose(_tulang["betis_" + sisi],
			peha.affine_inverse() * betis)
		_rangka.set_bone_pose(_tulang["kasut_" + sisi],
			betis.affine_inverse() * kaki_kasut)
		var lengan := _lengan_kiri if sisi == "kiri" else _lengan_kanan
		var siku := _siku_kiri if sisi == "kiri" else _siku_kanan
		var bahu := lengan.transform
		var lengan_bawah := bahu * siku.transform
		_rangka.set_bone_pose(_tulang["bahu_" + sisi],
			belakang.affine_inverse() * bahu)
		_rangka.set_bone_pose(_tulang["lengan_" + sisi],
			bahu.affine_inverse() * lengan_bawah)
	if _kepala_mesh != null and _kepala != null:
		_kepala_mesh.position.y = _kepala.position.y - KEPALA_KEDUDUKAN.y


## Hayunan tangan kanan dari pangsi bahu, tiga fasa dalam 0.45 saat:
## 1. angkat: bahu ke belakang 40 darjah dan naik 35 darjah, siku bengkok 15.
## 2. hayun laju: bahu ke hadapan 75 darjah dan turun ke 0, siku lurus.
## 3. ikut lajak 10 darjah, kemudian campur balik 0.10 saat ke hayunan jalan.
func _hayun_lengan_kanan() -> void:
	if _lengan_kanan == null:
		return
	if _tween_lengan != null and _tween_lengan.is_valid():
		_tween_lengan.kill()
	var asas := _lengan_kanan_asas
	_lengan_kanan.rotation_degrees = asas
	if _siku_kanan != null:
		_siku_kanan.rotation_degrees = Vector3.ZERO
	_tween_lengan = create_tween()
	_tween_lengan.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Fasa 1: angkat senjata ke belakang dan ke atas, siku bengkok sedikit.
	_tween_lengan.tween_property(_lengan_kanan, "rotation_degrees",
		asas + Vector3(-35.0, -40.0, 0.0), HAYUN_ANGKAT)
	if _siku_kanan != null:
		_tween_lengan.parallel().tween_property(_siku_kanan,
			"rotation_degrees:x", 15.0, HAYUN_ANGKAT)
	# Fasa 2: hayun ke hadapan 75 darjah dari posisi angkat dan siku lurus.
	_tween_lengan.tween_property(_lengan_kanan, "rotation_degrees",
		asas + Vector3(0.0, 35.0, 0.0), HAYUN_LENCONG)
	if _siku_kanan != null:
		_tween_lengan.parallel().tween_property(_siku_kanan,
			"rotation_degrees:x", 0.0, HAYUN_LENCONG)
	# Fasa 3: ikut lajak 10 darjah, kemudian balik lembut 0.10 saat.
	_tween_lengan.tween_property(_lengan_kanan, "rotation_degrees",
		asas + Vector3(0.0, 45.0, 0.0), HAYUN_IKUT)
	_tween_lengan.tween_property(_lengan_kanan, "rotation_degrees", asas,
		HAYUN_BALIK)


## Muka: separuh depan sfera 0.2816 x 0.3256 x 0.2948 m, dipotong tepat pada
## garis dagu 0.975 m dan di atas 1.28 m. Koordinat tempatan sama seperti sfera
## kepala lama, jadi unjuran PNG dalam shader tidak berubah.
func _mesh_muka() -> ArrayMesh:
	var rx := MUKA_MESH_LEBAR * 0.5
	var ry := MUKA_MESH_TINGGI * 0.5
	var rz := MUKA_MESH_DALAM * 0.5
	var baris := 8
	var lajur := 24
	var th_atas := acos(clampf((MUKA_POTONG_ATAS - MUKA_PUSAT_Y) / ry, -1.0, 1.0))
	var th_bawah := acos(clampf((MUKA_POTONG_BAWAH - MUKA_PUSAT_Y) / ry, -1.0, 1.0))
	var titik := PackedVector3Array()
	var indeks := PackedInt32Array()
	for i in baris + 1:
		var theta := lerpf(th_atas, th_bawah, float(i) / baris)
		var sin_t := sin(theta)
		var y := ry * cos(theta)
		for j in lajur + 1:
			var phi := PI * float(j) / lajur
			titik.append(Vector3(rx * sin_t * cos(phi), y, -rz * sin_t * sin(phi)))
	for i in baris:
		for j in lajur:
			var a := i * (lajur + 1) + j
			var b := a + 1
			var c := a + lajur + 1
			var d := c + 1
			indeks.append_array([a, c, b, b, c, d])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = titik
	arr[Mesh.ARRAY_INDEX] = indeks
	var muka := ArrayMesh.new()
	muka.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return muka


## Rahang menirus tanpa penutup rata yang terdedah: cincin sisi dari 0.945 m
## turun ke dagu 0.895 m, bumbung naik ke dalam tengkorak, dan penutup bawah
## kecil yang duduk di dalam camfer bahu.
func _mesh_rahang() -> ArrayMesh:
	var radial := 8
	# Tinggi dunia ditukar ke ruang Badan: kepala dibina 0.69 m di atas asalan.
	var asas := -_letak_badan.y
	var profil := [
		[RAHANG_ATAS, RAHANG_ATAS_Y + asas],
		[RAHANG_TENGAH, RAHANG_TENGAH_Y + asas],
		[RAHANG_BAWAH, RAHANG_BAWAH_Y + asas],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Bahan rahang warna pejal, jadi UV sifar memadai.
	st.set_uv(Vector2.ZERO)
	for i in profil.size() - 1:
		var atas: Array = profil[i]
		var bawah: Array = profil[i + 1]
		for j in radial:
			var a0 := TAU * float(j) / radial
			var a1 := TAU * float(j + 1) / radial
			var ua0 := Vector3(atas[0] * cos(a0), atas[1], atas[0] * sin(a0))
			var ua1 := Vector3(atas[0] * cos(a1), atas[1], atas[0] * sin(a1))
			var la0 := Vector3(bawah[0] * cos(a0), bawah[1], bawah[0] * sin(a0))
			var la1 := Vector3(bawah[0] * cos(a1), bawah[1], bawah[0] * sin(a1))
			st.add_vertex(ua0)
			st.add_vertex(ua1)
			st.add_vertex(la0)
			st.add_vertex(ua1)
			st.add_vertex(la1)
			st.add_vertex(la0)
	# Bumbung: dari bibir atas rahang naik ke dalam tengkorak, supaya tiada
	# permukaan rata menghadap ke atas di bawah kepala.
	var hujung := Vector3(0.0, RAHANG_ATAS_Y + 0.019 + asas, 0.0)
	for j in radial:
		var a0 := TAU * float(j) / radial
		var a1 := TAU * float(j + 1) / radial
		st.add_vertex(hujung)
		st.add_vertex(Vector3(RAHANG_ATAS * cos(a1), RAHANG_ATAS_Y + asas,
			RAHANG_ATAS * sin(a1)))
		st.add_vertex(Vector3(RAHANG_ATAS * cos(a0), RAHANG_ATAS_Y + asas,
			RAHANG_ATAS * sin(a0)))
	# Penutup bawah kecil di dagu; ia berada di dalam camfer bahu.
	var pusat_bawah := Vector3(0.0, RAHANG_BAWAH_Y + asas, 0.0)
	for j in radial:
		var a0 := TAU * float(j) / radial
		var a1 := TAU * float(j + 1) / radial
		st.add_vertex(pusat_bawah)
		st.add_vertex(Vector3(RAHANG_BAWAH * cos(a0), RAHANG_BAWAH_Y + asas,
			RAHANG_BAWAH * sin(a0)))
		st.add_vertex(Vector3(RAHANG_BAWAH * cos(a1), RAHANG_BAWAH_Y + asas,
			RAHANG_BAWAH * sin(a1)))
	st.generate_normals()
	# Indeks diperlukan kerana mesh gabungan membaca ARRAY_INDEX.
	st.index()
	return st.commit()


## Kepala anak patung: tengkorak dan rahang dalam mesh gabungan, muka dan
## rambut sebagai lapisan shader pada tulang kepala (`BoneAttachment3D`).
## Dagu di 0.975 m; atas tengkorak 1.29 m; atas rambut 1.297 m.
func _buat_kepala() -> void:
	var badan := get_node_or_null("Badan") as Node3D
	if badan == null or _rangka == null \
			or badan.get_node_or_null("Kepala") != null:
		return

	# Nod pemandu kepala: hanya mengawal kedudukan bertentang ombak badan.
	var kepala := Node3D.new()
	kepala.name = "Kepala"
	kepala.position = KEPALA_KEDUDUKAN
	badan.add_child(kepala)
	_kepala = kepala

	_pegang_kepala = BoneAttachment3D.new()
	_pegang_kepala.name = "PegangKepala"
	_rangka.add_child(_pegang_kepala)
	_pegang_kepala.bone_name = "kepala"
	_kepala_mesh = Node3D.new()
	_kepala_mesh.name = "KepalaMesh"
	# Tulang kepala sudah berada di pusat kepala, jadi tiada ofset asas.
	_kepala_mesh.position = Vector3.ZERO
	_pegang_kepala.add_child(_kepala_mesh)

	# Muka hanya menutup depan tengkorak, bukan rahang. Jejari dalam meter supaya
	# shader boleh guna VERTEX terus.
	var bahan_muka := _bahan_unjuran("res://shader/muka.gdshader",
		Bahagian.MUKA, indeks_muka, 1.0)
	var mesh_kepala := MeshInstance3D.new()
	mesh_kepala.name = "BentukKepala"
	mesh_kepala.mesh = _mesh_muka()
	mesh_kepala.position = MUKA_KEDUDUKAN
	if bahan_muka != null:
		bahan_muka.set_shader_parameter("kulit", WARNA_KULIT)
		mesh_kepala.material_override = bahan_muka
	else:
		# Tiada PNG muka: kepala kekal warna kulit kosong.
		var bahan_kulit := StandardMaterial3D.new()
		bahan_kulit.albedo_color = WARNA_KULIT.srgb_to_linear()
		bahan_kulit.roughness = 1.0
		mesh_kepala.material_override = bahan_kulit
	_kepala_mesh.add_child(mesh_kepala)

	# Lapisan rambut: sfera kedua, sedikit lebih besar, shader unjuran sama.
	var bahan_rambut := _bahan_unjuran("res://shader/rambut.gdshader",
		Bahagian.RAMBUT, indeks_rambut, RAMBUT_BESAR)
	if bahan_rambut != null:
		bahan_rambut.set_shader_parameter("warna", warna_rambut)
		bahan_rambut.set_shader_parameter("warna_rambut", WARNA_RAMBUT)
		var sfera_rambut := SphereMesh.new()
		sfera_rambut.radius = TENGKORAK_LEBAR * 0.5 * RAMBUT_BESAR
		sfera_rambut.height = TENGKORAK_TINGGI * RAMBUT_BESAR
		sfera_rambut.radial_segments = 32
		sfera_rambut.rings = 16
		var mesh_rambut := MeshInstance3D.new()
		mesh_rambut.name = "Rambut"
		mesh_rambut.mesh = sfera_rambut
		# Pusat rambut ikut pusat tengkorak 1.15 m, bukan pusat muka.
		mesh_rambut.position = Vector3(0.0, 0.012, -0.008)
		mesh_rambut.scale = Vector3(1.0, 1.0,
			TENGKORAK_DALAM / TENGKORAK_LEBAR)
		mesh_rambut.material_override = bahan_rambut
		mesh_rambut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_kepala_mesh.add_child(mesh_rambut)


## Bahan unjuran untuk satu PNG bahagian. `kali` membesarkan kawasan unjuran
## ikut saiz lapisan, jadi rambut kekal sejajar dengan muka. Pulang null jika
## PNG tiada supaya watak kekal warna kulit kosong tanpa ralat.
func _bahan_unjuran(laluan_shader: String, senarai: Array[String],
		indeks: int, kali: float) -> ShaderMaterial:
	var tekstur := Bahagian.muat_tekstur(Bahagian.laluan(senarai, indeks))
	if tekstur == null:
		return null
	var bahan := ShaderMaterial.new()
	bahan.shader = load(laluan_shader)
	bahan.set_shader_parameter("tex", tekstur)
	bahan.set_shader_parameter("lebar", MUKA_LEBAR * kali)
	bahan.set_shader_parameter("tinggi", MUKA_TINGGI * kali)
	if kali > 1.0:
		bahan.set_shader_parameter("anjak", RAMBUT_ANJAK)
	return bahan


## Mesh jejak bilah. Top level supaya titik dunia boleh dipakai terus.
func _buat_jejak() -> void:
	_jejak = MeshInstance3D.new()
	_jejak.name = "JejakBilah"
	_jejak.mesh = ImmediateMesh.new()
	_jejak.top_level = true
	_jejak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jejak.visible = false
	_bahan_jejak = ShaderMaterial.new()
	_bahan_jejak.shader = load("res://shader/jejak_bilah.gdshader")
	_bahan_jejak.set_shader_parameter("warna", Color(1, 1, 1, 1))
	_jejak.material_override = _bahan_jejak
	add_child(_jejak)


## Mula merekod jejak untuk satu ayunan.
func _mula_jejak() -> void:
	if _jejak == null or _pangsi_senjata == null or not _pangsi_senjata.visible:
		return
	_titik_pos.clear()
	_titik_sisi.clear()
	_titik_umur.clear()
	_jejak_baki = JEJAK_MASA
	_jejak_selang = 0.0


func _kosongkan_jejak() -> void:
	_jejak_baki = 0.0
	_titik_pos.clear()
	_titik_sisi.clear()
	_titik_umur.clear()
	if _jejak != null:
		var im := _jejak.mesh as ImmediateMesh
		if im != null:
			im.clear_surfaces()
		_jejak.visible = false


## Rekod hujung bilah dan bina semula jalur setiap frame.
func _kemas_jejak(delta: float) -> void:
	if _jejak == null:
		return

	if _jejak_baki > 0.0:
		_jejak_baki -= delta
		_jejak_selang -= delta
		if _jejak_selang <= 0.0:
			_jejak_selang = JEJAK_SELANG
			_tambah_titik_jejak()

	for i in _titik_umur.size():
		_titik_umur[i] += delta
	while not _titik_umur.is_empty() \
			and _titik_umur[0] > JEJAK_HIDUP:
		_titik_umur.remove_at(0)
		_titik_pos.remove_at(0)
		_titik_sisi.remove_at(0)
	while _titik_pos.size() > JEJAK_BILANGAN:
		_titik_umur.remove_at(0)
		_titik_pos.remove_at(0)
		_titik_sisi.remove_at(0)

	var im := _jejak.mesh as ImmediateMesh
	if im == null:
		return
	im.clear_surfaces()
	if _titik_pos.size() < 2:
		_jejak.visible = false
		return

	_jejak.visible = true
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var jumlah := _titik_pos.size()
	for i in jumlah:
		var umur := _titik_umur[i]
		var nisbah := clampf(1.0 - umur / JEJAK_HIDUP, 0.0, 1.0)
		# Lebar 0.12 m di pangkal, menirus ke hujung.
		var lebar := JEJAK_LEBAR * nisbah
		var sisi := _titik_sisi[i] * lebar
		var p := _titik_pos[i]
		var v := float(i) / float(jumlah - 1)
		var warna := Color(1.0, 1.0, 1.0, nisbah)
		im.surface_set_color(warna)
		im.surface_set_uv(Vector2(0.0, v))
		im.surface_add_vertex(p + sisi)
		im.surface_set_color(warna)
		im.surface_set_uv(Vector2(1.0, v))
		im.surface_add_vertex(p - sisi)
	im.surface_end()


func _tambah_titik_jejak() -> void:
	if _pangsi_senjata == null:
		return
	var hujung := _pangsi_senjata.to_global(Vector3(0.0, _panjang_senjata, 0.0))
	var sisi := _pangsi_senjata.global_transform.basis.x.normalized()
	_titik_pos.append(hujung)
	_titik_sisi.append(sisi)
	_titik_umur.append(0.0)


## Nombor kerosakan terapung di atas watak, naik dan hilang dalam 0.8 saat.
func _nombor_kerosakan(jumlah: float) -> void:
	var angka := Label3D.new()
	angka.text = str(roundi(jumlah))
	angka.font_size = 64
	angka.pixel_size = 0.008
	angka.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	angka.no_depth_test = true
	angka.outline_size = 16
	# NPC kena serangan: merah. Pemain kena serangan: kuning.
	angka.modulate = Color(1, 0.35, 0.3) if not boleh_diarah else Color(1, 0.9, 0.3)
	var ibu := get_parent()
	if ibu == null:
		angka.queue_free()
		return
	ibu.add_child(angka)
	angka.global_position = global_position + Vector3(0.0, 1.7, 0.0)
	var tween := create_tween()
	tween.tween_property(angka, "position:y", angka.position.y + 0.9, 0.8)
	tween.parallel().tween_property(angka, "modulate:a", 0.0, 0.8)
	tween.chain().tween_callback(angka.queue_free)


## Batal arahan serang yang sedang berjalan.
func batalkan_serang() -> void:
	if _sasaran_serang != null:
		_sasaran_serang = null
		berhenti()


## Tunjuk atau sembunyi cincin pilihan.
func set_dipilih(nilai: bool) -> void:
	if _tanda != null:
		_tanda.visible = nilai


func _process(delta: float) -> void:
	_kemas_jejak(delta)

	if keadaan == Keadaan.ROBOH:
		return

	_kemas_gerak(delta)
	_kemas_tulang()
	_ikut_tangan()
	_kemas_tenaga(delta)

	if _sasaran_serang != null:
		_kemas_serangan(delta)
		return

	if _sasaran_ambil != null:
		_kemas_ambil(delta)
		return

	if not _ada_sasaran:
		return

	var arah := _sasaran - global_position
	arah.y = 0.0
	var jarak := arah.length()
	if jarak <= jarak_berhenti:
		berhenti()
		return

	var kelajuan := kelajuan_lari if keadaan == Keadaan.LARI else kelajuan_jalan
	_langkah(arah, jarak, kelajuan * delta)


func _langkah(arah: Vector3, jarak: float, langkah: float) -> void:
	global_position += arah / jarak * minf(langkah, jarak)
	global_position.x = clampf(global_position.x, -had_tanah, had_tanah)
	global_position.z = clampf(global_position.z, -had_tanah, had_tanah)
	global_position.y = 0.0
	_hadap(arah)
	# Kitaran ikut jarak yang dilalui: laju dua kali ganda, kitaran dua kali
	# lebih cepat. Satu kitaran penuh pada kelajuan jalan ambil 1.0 saat.
	_fasa_langkah = fmod(_fasa_langkah
		+ langkah * TAU / (kelajuan_jalan * MASA_KITARAN), TAU)
	_masa_langkah = 0.1


func _hadap(arah: Vector3) -> void:
	if arah.length() < 0.001:
		return
	var sasaran_pusing := atan2(-arah.x, -arah.z)
	rotation.y = lerp_angle(rotation.y, sasaran_pusing,
		minf(1.0, laju_pusing * get_process_delta_time()))


func _kemas_serangan(delta: float) -> void:
	if not is_instance_valid(_sasaran_serang):
		_sasaran_serang = null
		berhenti()
		return
	var sasaran := _sasaran_serang
	if sasaran.has_method("boleh_dipilih") and not sasaran.call("boleh_dipilih"):
		_sasaran_serang = null
		berhenti()
		return

	var ke := sasaran.global_position - global_position
	ke.y = 0.0
	var jarak := ke.length()

	# Busur: tembak dari jauh sehingga 15 m. Dekat kekal serangan biasa.
	if _genggam_busur() and jarak > jarak_serang:
		if jarak <= jarak_tembak_maks:
			berhenti()
			_hadap(ke)
			_baki_serang -= delta
			if _baki_serang <= 0.0:
				_baki_serang = masa_tembak
				_tembak(sasaran)
			return
		if kejar_sasaran:
			_mula_bergerak(sasaran.global_position, false)
			_langkah(ke, jarak, kelajuan_jalan * delta)
		else:
			berhenti()
			_hadap(ke)
		return

	if jarak > jarak_serang:
		if kejar_sasaran:
			_mula_bergerak(sasaran.global_position, false)
			_langkah(ke, jarak, kelajuan_jalan * delta)
		else:
			berhenti()
			_hadap(ke)
		return

	berhenti()
	_hadap(ke)
	_baki_serang -= delta
	if _baki_serang <= 0.0:
		_baki_serang = masa_serang
		_ayun_senjata()
		_kena_kemudian(sasaran)


## Kerosakan hanya dikenakan 0.18 saat selepas hayunan bermula, iaitu di
## tengah fasa hayun, bukan serta-merta. Jumlah kerosakan diambil pada awal
## hayunan supaya tukar senjata di tengah hayunan tidak mengubahnya.
func _kena_kemudian(sasaran: Node3D) -> void:
	var jumlah := kerosakan_semasa()
	await get_tree().create_timer(HAYUN_KENA).timeout
	if keadaan == Keadaan.ROBOH or not is_instance_valid(sasaran):
		return
	if sasaran.has_method("_kena_serangan"):
		sasaran.call("_kena_serangan", self, jumlah)


## Jalan ke barang, kemudian ambil bila cukup dekat.
func _kemas_ambil(delta: float) -> void:
	if not is_instance_valid(_sasaran_ambil):
		_sasaran_ambil = null
		berhenti()
		return
	var barang := _sasaran_ambil
	var ke := barang.global_position - global_position
	ke.y = 0.0
	var jarak := ke.length()
	if jarak > 1.0:
		_mula_bergerak(barang.global_position, false)
		_langkah(ke, jarak, kelajuan_jalan * delta)
		return

	berhenti()
	_sasaran_ambil = null
	var data: Dictionary = barang.call("data")
	if tambah_barang(data):
		barang.queue_free()


## Dipanggil bila watak ini kena serangan.
func _kena_serangan(dari: Node3D, jumlah: float) -> void:
	if keadaan == Keadaan.ROBOH:
		return
	kesihatan = maxf(0.0, kesihatan - jumlah)
	stat_berubah.emit(kesihatan, tenaga)
	_nombor_kerosakan(jumlah)
	_kilat_merah()
	if not boleh_diarah and dari != null:
		# NPC bertindak balas: serang balik penyerang selagi dekat.
		serang_watak(dari)
	if kesihatan <= 0.0:
		_roboh()


## Kilat merah sekejap pada mesh badan bila kena serangan.
func _kilat_merah() -> void:
	if _mesh_gabung == null:
		return
	var asal := _mesh_gabung.material_override
	var merah := StandardMaterial3D.new()
	merah.albedo_color = Color(1.0, 0.2, 0.2)
	merah.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh_gabung.material_override = merah
	await get_tree().create_timer(0.1).timeout
	if is_instance_valid(_mesh_gabung):
		_mesh_gabung.material_override = asal


## Roboh: berhenti, jatuh mengiring, kekal dalam scene.
func _roboh() -> void:
	tukar_keadaan(Keadaan.ROBOH)
	_ada_sasaran = false
	_sasaran_serang = null
	set_dipilih(false)
	var badan := get_node_or_null("Badan") as Node3D
	if badan != null:
		badan.rotation_degrees.z = 90.0
		badan.position.y = 0.3


func _kemas_tenaga(delta: float) -> void:
	if tenaga_kekal:
		if not is_equal_approx(tenaga, tenaga_maks):
			tenaga = tenaga_maks
			stat_berubah.emit(kesihatan, tenaga)
		return
	var tenaga_lama := tenaga
	if keadaan == Keadaan.LARI and _ada_sasaran:
		tenaga = maxf(0.0, tenaga - guna_tenaga_lari * delta)
		if tenaga <= 0.0:
			tukar_keadaan(Keadaan.JALAN)
	else:
		tenaga = minf(tenaga_maks, tenaga + pulih_tenaga * delta)
	if not is_equal_approx(tenaga_lama, tenaga):
		stat_berubah.emit(kesihatan, tenaga)
