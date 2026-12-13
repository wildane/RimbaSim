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
## Baju diunjurkan pada badan silinder (0.34 x 0.40 m).
const BAJU: Array[String] = [
	"res://assets/baju/baju_01.png",
]
## Seluar: warna purata PNG dipakai sebagai warna pejal kaki.
const SELUAR: Array[String] = [
	"res://assets/seluar/seluar_01.png",
]


## Warna purata piksel legap dalam PNG. Dipakai untuk jadikan warna pejal
## seluar daripada PNG seluar, jadi slot seluar masih boleh ditukar.
static func warna_purata(tekstur: Texture2D) -> Color:
	if tekstur == null:
		return Color(0, 0, 0, 0)
	var imej := tekstur.get_image()
	if imej == null or imej.is_empty():
		return Color(0, 0, 0, 0)
	var jumlah := Vector3.ZERO
	var bilangan := 0
	var langkah := maxi(1, imej.get_width() / 64)
	for y in range(0, imej.get_height(), langkah):
		for x in range(0, imej.get_width(), langkah):
			var piksel := imej.get_pixel(x, y)
			if piksel.a > 0.9:
				jumlah += Vector3(piksel.r, piksel.g, piksel.b)
				bilangan += 1
	if bilangan == 0:
		return Color(0, 0, 0, 0)
	return Color(jumlah.x / bilangan, jumlah.y / bilangan,
		jumlah.z / bilangan, 1.0)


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
