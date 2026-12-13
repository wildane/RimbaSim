extends Control
## Ikon pusing di tengah skrin. Dua anak panah melengkung mengelilingi bulatan,
## dilukis dengan kod (tiada fail gambar). Saiz ikut skrin, maksimum 120 piksel.

const SAIZ_MAKS := 120.0
const WARNA := Color(1.0, 0.88, 0.28, 1.0)
const LATAR := Color(0.0, 0.0, 0.0, 0.35)
const MASA_PUDAR := 0.15

var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER)
	var saiz_skrin := get_viewport_rect().size
	var saiz := minf(SAIZ_MAKS, minf(saiz_skrin.x, saiz_skrin.y) * 0.3)
	size = Vector2(saiz, saiz)
	offset_left = -saiz * 0.5
	offset_top = -saiz * 0.5
	offset_right = saiz * 0.5
	offset_bottom = saiz * 0.5
	modulate.a = 0.0
	visible = false


## Tunjuk ikon dengan pudar masuk pendek.
func tunjuk() -> void:
	visible = true
	_pudar(1.0)


## Sembunyi ikon serta-merta, dengan pudar keluar pendek.
func sembunyi() -> void:
	if not visible:
		return
	_pudar(0.0)


func _pudar(sasaran: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", sasaran, MASA_PUDAR)
	if is_zero_approx(sasaran):
		_tween.tween_callback(_sorok)


func _sorok() -> void:
	visible = false


func _draw() -> void:
	var tengah := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	var skala := r / (SAIZ_MAKS * 0.5)

	# Latar gelap separa lutsinar supaya ikon jelas atas tanah hijau.
	draw_circle(tengah, r, LATAR)
	# Bulatan dalam.
	draw_arc(tengah, r * 0.42, 0.0, TAU, 48, WARNA, 3.0 * skala, true)
	# Dua anak panah melengkung mengelilingi bulatan itu.
	_anak_panah(tengah, r * 0.72, deg_to_rad(25.0), deg_to_rad(155.0), skala)
	_anak_panah(tengah, r * 0.72, deg_to_rad(205.0), deg_to_rad(335.0), skala)


func _anak_panah(tengah: Vector2, jejari: float, mula: float, tamat: float,
		skala: float) -> void:
	draw_arc(tengah, jejari, mula, tamat, 24, WARNA, 5.0 * skala, true)
	# Hujung anak panah pada hujung lengkok.
	var hujung := tengah + Vector2(cos(tamat), sin(tamat)) * jejari
	var tangen := Vector2(-sin(tamat), cos(tamat))
	var radial := Vector2(cos(tamat), sin(tamat))
	var hujung_panah := hujung + tangen * 10.0 * skala
	var pangkal := hujung - tangen * 3.0 * skala
	var sisi := radial * 8.0 * skala
	draw_colored_polygon(PackedVector2Array([
		hujung_panah, pangkal + sisi, pangkal - sisi]), WARNA)
