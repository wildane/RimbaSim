extends Control
## Dua bar nipis di sudut kiri atas: kesihatan (merah) dan tenaga (kuning).
## Bar ikut watak yang sedang dipilih. Semua dilukis dengan kod.

const LEBAR := 160.0
const TINGGI := 8.0
const JARAK_BAR := 8.0
const WARNA_KESIHATAN := Color(0.85, 0.25, 0.25, 1.0)
const WARNA_TENAGA := Color(0.95, 0.75, 0.2, 1.0)
const WARNA_LATAR := Color(0.0, 0.0, 0.0, 0.45)

var _watak: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kawalan := get_node_or_null("../../Kawalan")
	if kawalan == null:
		return
	if kawalan.has_signal("watak_dipilih"):
		kawalan.connect("watak_dipilih", _pada_pilih)
	if kawalan.has_method("pemain_dipilih"):
		_pada_pilih(kawalan.call("pemain_dipilih"))


## Tukar bar kepada watak baharu dan ikut perubahannya.
func _pada_pilih(watak: Node3D) -> void:
	if _watak == watak:
		return
	if _watak != null and _watak.is_connected("stat_berubah", _pada_stat):
		_watak.disconnect("stat_berubah", _pada_stat)
	_watak = watak
	if _watak != null and _watak.has_signal("stat_berubah"):
		_watak.connect("stat_berubah", _pada_stat)
	queue_redraw()


func _pada_stat(_kesihatan: float, _tenaga: float) -> void:
	queue_redraw()


func _draw() -> void:
	if _watak == null:
		return
	var kesihatan := float(_watak.get("kesihatan"))
	var tenaga := float(_watak.get("tenaga"))
	var maks := maxf(float(_watak.get("kesihatan_maks")), 1.0)
	var maks_tenaga := maxf(float(_watak.get("tenaga_maks")), 1.0)
	_bar(0.0, kesihatan / maks, WARNA_KESIHATAN)
	_bar(TINGGI + JARAK_BAR, tenaga / maks_tenaga, WARNA_TENAGA)
	# Angka kesihatan di sebelah bar kesihatan.
	var fon := ThemeDB.fallback_font
	var teks := "%d/%d" % [roundi(kesihatan), roundi(maks)]
	draw_string(fon, Vector2(LEBAR + 8.0, TINGGI), teks,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.9, 0.9, 1))


func _bar(atas: float, nisbah: float, warna: Color) -> void:
	draw_rect(Rect2(0.0, atas, LEBAR, TINGGI), WARNA_LATAR)
	draw_rect(Rect2(0.0, atas, LEBAR * clampf(nisbah, 0.0, 1.0), TINGGI), warna)
