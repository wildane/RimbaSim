# RimbaSim

Projek game Godot 4 (3D).

## Buka dalam Godot

1. Buka Godot 4.
2. Pilih **Import**.
3. Pilih fail `project.godot` dalam folder ini.
4. Tekan **Import & Edit**.

## Tambah muka, rambut atau baju baru

Watak guna lapisan PNG gaya kepala anak patung. Setiap watak memilih satu
muka, satu rambut dan satu baju daripada senarai dalam
`scene/watak/bahagian.gd`.

1. Sediakan PNG **512x512 piksel** dengan **latar lutsinar**.
2. Simpan dalam folder yang betul dengan nama bernombor:
   - Muka: `assets/muka/face_01.png`, `face_02.png`, ...
   - Rambut: `assets/rambut/hair_01.png`, `hair_02.png`, ...
   - Baju: `assets/baju/baju_01.png`, `baju_02.png`, ...
3. Tambah laluan fail dalam senarai `MUKA`, `RAMBUT` atau `BAJU` dalam
   `scene/watak/bahagian.gd`.
4. Jika fail tiada, watak guna warna kulit kosong tanpa ralat.

Muka diletak pada muka depan kotak kepala (0.42 x 0.42 m), rambut di atasnya
(0.55 x 0.55 m), dan baju di depan badan (0.5 x 0.5 m).
