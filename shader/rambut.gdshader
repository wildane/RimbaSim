shader_type spatial;
render_mode unshaded, cull_back;

// Lapisan rambut guna unjuran depan pada sfera yang sedikit lebih besar
// daripada kepala. Bahagian depan guna tekstur PNG; bahagian belakang dan
// ubun guna warna rambut pejal supaya tiada jalur regang.
uniform sampler2D tex : source_color, filter_linear_mipmap;
// Skala 0.88 daripada nilai lama, ikut kepala baharu 0.2816 x 0.3256 x 0.2948 m.
uniform float lebar = 0.2162;
uniform float tinggi = 0.1746;
// Anjak UV menegak: naikkan bangs supaya mata tidak tertutup.
uniform float anjak = 0.0895;
// Warna darab untuk variasi NPC. Putih = warna asal PNG.
uniform vec3 warna = vec3(1.0);
// Warna pejal untuk belakang dan ubun, disampel daripada PNG rambut.
uniform vec3 warna_rambut : source_color = vec3(0.910, 0.627, 0.361);

varying vec3 pos_tempatan;

void vertex() {
	pos_tempatan = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos_tempatan.x / (2.0 * lebar) + 0.5,
		0.5 - pos_tempatan.y / (2.0 * tinggi) + anjak);
	vec4 c = texture(tex, uv);
	// Luar kawasan PNG: anggap lutsinar.
	float dalam = 1.0;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		dalam = 0.0;
	}
	// Peralihan ke belakang bermula sedikit ke hadapan sisi kepala.
	float belakang = smoothstep(-0.0158, 0.0475, pos_tempatan.z);
	// Di ubun, unjuran mengecil jadi lingkaran; guna warna pejal.
	float ubun = smoothstep(0.1030, 0.1505, pos_tempatan.y);
	float pejal = max(belakang, ubun);
	float tampil = mix(c.a * dalam, 1.0, pejal);
	if (tampil < 0.5) {
		discard;
	}
	vec3 warna_depan = c.rgb * warna;
	ALBEDO = mix(warna_depan, warna_rambut * warna, pejal);
}
