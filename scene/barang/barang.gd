extends Node3D
## Barang yang diletak di atas tanah. Boleh diambil oleh watak pemain.
## Data disimpan di sini supaya watak hanya perlu salin nilai.

@export var id := "batu"
@export var nama := "Stone"
## "senjata", "ubat", atau "biasa".
@export var jenis := "biasa"
@export var kerosakan := 0.0


## Salinan data barang untuk inventori.
func data() -> Dictionary:
	return {
		"id": id,
		"nama": nama,
		"jenis": jenis,
		"kerosakan": kerosakan,
	}
