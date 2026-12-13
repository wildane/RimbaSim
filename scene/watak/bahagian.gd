extends RefCounted
## Senarai bahagian PNG modular untuk watak gaya kepala anak patung.
## Setiap watak memilih satu muka, satu rambut dan satu baju daripada senarai.
## Untuk tambah bahagian baru: letak PNG 512x512 berlatar lutsinar dalam folder
## yang betul dan tambah laluannya di sini. Komen ringkas ada dalam README.md.

## Muka menutup muka depan kotak kepala (0.42 x 0.42 m).
const MUKA: Array[String] = [
	"res://assets/muka/face_01.png",
]
## Rambut di atas muka, sedikit lebih ke hadapan (0.55 x 0.55 m).
const RAMBUT: Array[String] = [
	"res://assets/rambut/hair_01.png",
]
## Slot baju belum ada gambar. Tambah "res://assets/baju/baju_01.png" bila sedia.
const BAJU: Array[String] = []


## Laluan PNG untuk indeks ini. Senarai kosong pulang "".
static func laluan(senarai: Array[String], indeks: int) -> String:
	if senarai.is_empty():
		return ""
	return senarai[posmod(indeks, senarai.size())]


## Muat PNG dengan mipmap supaya tidak berkelip bila kamera jauh.
## Pulang null tanpa ralat jika fail tiada, jadi watak kekal warna kulit kosong.
static func muat_tekstur(laluan_png: String) -> Texture2D:
	if laluan_png == "" or not ResourceLoader.exists(laluan_png):
		return null
	var tekstur := load(laluan_png) as Texture2D
	if tekstur == null:
		return null
	var imej := tekstur.get_image()
	if imej != null and not imej.is_empty() and not imej.has_mipmaps():
		imej.generate_mipmaps()
		return ImageTexture.create_from_image(imej)
	return tekstur
