extends Control
## Butang beg di kanan atas dan panel inventori. Semua dilukis dengan kod.
## Panel tunjuk inventori watak pemain yang sedang dipilih. Tap senjata untuk
## lengkapkan, tap ubat untuk guna.

const SAIZ_BUTANG := Vector2(76.0, 44.0)
const MARGIN := 12.0
## Ruang atas tambahan supaya UI tidak bertindih Dynamic Island iPhone.
const MARGIN_ATAS := 80.0
const LEBAR_PANEL := 320.0
const TINGGI_KEPALA := 44.0
const TINGGI_BARIS := 36.0
const WARNA_BUTANG := Color(0.12, 0.14, 0.18, 0.75)
const WARNA_PANEL := Color(0.08, 0.1, 0.13, 0.85)
const WARNA_BARIS := Color(1, 1, 1, 0.08)
const WARNA_SENJATA := Color(1.0, 0.72, 0.25, 0.25)
const WARNA_TEKS := Color(1, 1, 1, 0.95)

var _butang: Control
var _panel: Control
var _terbuka := false
var _watak: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_butang = Control.new()
	_butang.name = "ButangBeg"
	_butang.add_to_group("ui")
	_butang.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_butang)
	_butang.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_butang.offset_left = -(SAIZ_BUTANG.x + MARGIN)
	_butang.offset_top = MARGIN_ATAS
	_butang.offset_right = -MARGIN
	_butang.offset_bottom = MARGIN_ATAS + SAIZ_BUTANG.y
	_butang.draw.connect(_lukis_butang)
	_butang.gui_input.connect(_input_butang)

	_panel = Control.new()
	_panel.name = "PanelInventori"
	_panel.add_to_group("ui")
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	add_child(_panel)
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.draw.connect(_lukis_panel)
	_panel.gui_input.connect(_input_panel)

	var kawalan := get_node_or_null("../../Kawalan")
	if kawalan != null:
		if kawalan.has_signal("watak_dipilih"):
			kawalan.connect("watak_dipilih", _pada_pilih)
		if kawalan.has_method("pemain_dipilih"):
			_pada_pilih(kawalan.call("pemain_dipilih"))


func _pada_pilih(watak: Node3D) -> void:
	if _watak == watak:
		return
	if _watak != null and _watak.is_connected("inventori_berubah", _kemas_ulang):
		_watak.disconnect("inventori_berubah", _kemas_ulang)
	_watak = watak
	if _watak != null and _watak.has_signal("inventori_berubah"):
		_watak.connect("inventori_berubah", _kemas_ulang)
	_kemas_ulang()


func _kemas_ulang() -> void:
	_atur_panel()
	_butang.queue_redraw()
	_panel.queue_redraw()


func _barang() -> Array:
	if _watak == null:
		return []
	return _watak.get("inventori")


func _senjata() -> String:
	if _watak == null:
		return ""
	return str(_watak.get("senjata_dilengkapkan"))


func _kini_boleh_arahan() -> bool:
	return _watak != null and bool(_watak.call("boleh_diarah_sekarang"))


## Letak butang dan panel pada tempat yang betul.
func _atur_panel() -> void:
	var baris := maxi(1, _barang().size())
	var tinggi := TINGGI_KEPALA + baris * TINGGI_BARIS + MARGIN
	_panel.offset_left = -(LEBAR_PANEL + MARGIN)
	_panel.offset_top = MARGIN_ATAS + SAIZ_BUTANG.y + 8.0
	_panel.offset_right = -MARGIN
	_panel.offset_bottom = _panel.offset_top + tinggi
	_panel.visible = _terbuka


func _input_butang(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_terbuka = not _terbuka
		_kemas_ulang()
		accept_event()


func _input_panel(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	accept_event()
	var y: float = event.position.y - TINGGI_KEPALA
	var baris := int(floor(y / TINGGI_BARIS))
	var senarai := _barang()
	if baris < 0 or baris >= senarai.size():
		return
	if not _kini_boleh_arahan():
		return
	var barang: Dictionary = senarai[baris]
	if barang["jenis"] == "senjata":
		_watak.call("lengkapkan_senjata", str(barang["id"]))
	elif barang["id"] == "ubat":
		_watak.call("guna_ubat")
	_kemas_ulang()


func _lukis_butang() -> void:
	var saiz := _butang.size
	_butang.draw_rect(Rect2(Vector2.ZERO, saiz), WARNA_BUTANG)
	_butang.draw_rect(Rect2(0.0, 0.0, saiz.x, 2.0), Color(1, 0.85, 0.3, 0.9))
	var fon := ThemeDB.fallback_font
	_butang.draw_string(fon, Vector2(14.0, saiz.y * 0.66), "BEG",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, WARNA_TEKS)


func _lukis_panel() -> void:
	var saiz := _panel.size
	_panel.draw_rect(Rect2(Vector2.ZERO, saiz), WARNA_PANEL)
	var fon := ThemeDB.fallback_font
	_panel.draw_string(fon, Vector2(14.0, 28.0), "INVENTORI",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.85, 0.3, 1))

	var senarai := _barang()
	if senarai.is_empty():
		_panel.draw_string(fon, Vector2(14.0, TINGGI_KEPALA + 24.0),
			"Kosong", HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			Color(1, 1, 1, 0.6))
		return

	var senjata := _senjata()
	for i in senarai.size():
		var barang: Dictionary = senarai[i]
		var y := TINGGI_KEPALA + i * TINGGI_BARIS
		var dilengkapkan: bool = str(barang["jenis"]) == "senjata" \
			and str(barang["id"]) == senjata
		if dilengkapkan:
			_panel.draw_rect(Rect2(0.0, y, saiz.x, TINGGI_BARIS), WARNA_SENJATA)
		else:
			_panel.draw_rect(Rect2(0.0, y, saiz.x, TINGGI_BARIS), WARNA_BARIS)
		var awalan := "* " if dilengkapkan else ""
		var teks := "%s%s x%d" % [awalan, str(barang["nama"]), int(barang["bilangan"])]
		_panel.draw_string(fon, Vector2(14.0, y + 24.0), teks,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 17, WARNA_TEKS)
