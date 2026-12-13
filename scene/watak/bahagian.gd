extends RefCounted
## Senarai bahagian PNG modular untuk watak gaya kepala anak patung.
## Setiap watak memilih satu muka, satu rambut dan satu baju daripada senarai.
## Untuk tambah bahagian baru: letak PNG 512x512 berlatar lutsinar dalam folder
## yang betul dan tambah laluannya di sini. Komen ringkas ada dalam README.md.

## Muka diunjurkan pada sfera kepala dari depan (kawasan 0.52 x 0.42 m).
const MUKA: Array[String] = [
	"res://assets/muka/face_01.png",
]
## Rambut diunjurkan pada sfera yang 1.05 kali kepala (0.546 x 0.441 m).
const RAMBUT: Array[String] = [
	"res://assets/rambut/hair_01.png",
]
## Baju: tekstur belang dibalut penuh pada badan silinder.
const BAJU: Array[String] = [
	"res://assets/baju/baju_belang.png",
]
## Seluar: warna purata PNG dipakai sebagai warna pejal kaki.
const SELUAR: Array[String] = [
	"res://assets/seluar/seluar_01.png",
]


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
