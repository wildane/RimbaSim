shader_type spatial;
render_mode unshaded, cull_back;

// Baju guna UV silinder badan: tekstur membalut depan dan sisi, jahitan di
// belakang. Bahagian belakang dan tepi PNG cair ke warna pejal.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec3 warna_baju : source_color = vec3(0.165, 0.482, 0.784);
// Warna darab untuk variasi NPC. Putih = warna asal PNG.
uniform vec3 warna = vec3(1.0);
// Ketatkan tekstur pada paksi mendatar.
uniform float skala_x = 0.9;
// Lebar jalur cair ke warna pejal di tepi UV.
uniform float tepi = 0.03;

varying vec3 pos_tempatan;

void vertex() {
	pos_tempatan = VERTEX;
}

void fragment() {
	vec2 uv = vec2(0.5 + (UV.x - 0.5) / skala_x, UV.y);
	vec4 c = texture(tex, uv);
	// Tepi luar PNG cair ke warna pejal supaya tiada tepi kad lurus.
	float tepi_uv = smoothstep(0.0, tepi, uv.x)
		* smoothstep(0.0, tepi, 1.0 - uv.x)
		* smoothstep(0.0, tepi, uv.y)
		* smoothstep(0.0, tepi, 1.0 - uv.y);
	// Belakang badan kekal warna pejal.
	float belakang = smoothstep(-0.02, 0.06, pos_tempatan.z);
	vec3 depan = mix(warna_baju, c.rgb, c.a);
	ALBEDO = mix(warna_baju, depan, (1.0 - belakang) * tepi_uv) * warna;
}
