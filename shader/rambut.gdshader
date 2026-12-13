shader_type spatial;
render_mode unshaded, cull_back;

// Lapisan rambut guna unjuran depan yang sama seperti muka, pada sfera yang
// sedikit lebih besar daripada kepala. Piksel lutsinar dibuang (discard).
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float lebar = 0.273;
uniform float tinggi = 0.2205;
// Anjak UV menegak: naikkan bangs supaya mata tidak tertutup.
uniform float anjak = 0.113;
// Warna darab untuk variasi NPC. Putih = warna asal PNG.
uniform vec3 warna = vec3(1.0);

varying vec3 pos_tempatan;

void vertex() {
	pos_tempatan = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos_tempatan.x / (2.0 * lebar) + 0.5,
		0.5 - pos_tempatan.y / (2.0 * tinggi) + anjak);
	vec4 c = texture(tex, uv);
	// Belakang kepala: isi rambut penuh supaya lubang muka tidak tembus.
	if (pos_tempatan.z > 0.0) {
		c.rgb = texture(tex, vec2(uv.x * 0.5 + 0.25, 0.25)).rgb;
		c.a = 1.0;
	}
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb * warna;
}
