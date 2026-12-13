shader_type spatial;
render_mode unshaded, cull_back;

// Unjuran depan PNG baju pada badan silinder. Bahagian depan guna tekstur;
// bahagian belakang dan sisi guna warna pejal supaya tiada jalur regang.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 warna_baju : source_color = vec3(0.165, 0.482, 0.784);
// Warna darab untuk variasi NPC. Putih = warna asal PNG.
uniform vec3 warna = vec3(1.0);
// Separuh lebar dan separuh tinggi kawasan PNG pada permukaan badan.
uniform float lebar = 0.17;
uniform float tinggi = 0.22;

varying vec3 pos_tempatan;

void vertex() {
	pos_tempatan = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos_tempatan.x / (2.0 * lebar) + 0.5,
		0.5 - pos_tempatan.y / (2.0 * tinggi));
	vec4 c = texture(tex, uv);
	// Luar kawasan PNG atau piksel lutsinar: guna warna pejal.
	float dalam = 1.0;
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		dalam = 0.0;
	}
	vec3 depan = mix(warna_baju, c.rgb, c.a * dalam);
	// Peralihan licin ke warna pejal di sisi dan belakang badan.
	float belakang = smoothstep(-0.02, 0.06, pos_tempatan.z);
	ALBEDO = mix(depan, warna_baju, belakang) * warna;
}
