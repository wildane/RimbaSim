shader_type spatial;
render_mode unshaded, cull_disabled;

// Unjuran depan: tekstur muka dipetakan ikut kedudukan tempatan vertex pada
// sfera kepala, bukan ikut UV mesh. Jadi muka melengkung bersama kepala dan
// tiada lagi kuad rata yang terapung di depan.
uniform sampler2D tex : source_color, filter_linear_mipmap;
// Warna kulit untuk bahagian kosong: atas ubun, bawah dagu dan sisi.
uniform vec3 kulit : source_color = vec3(0.984, 0.961, 0.902);
// Separuh lebar dan separuh tinggi kawasan PNG yang dipetakan ke kepala.
// Skala 0.88 daripada nilai lama, ikut kepala baharu 0.2816 x 0.3256 x 0.2948 m.
uniform float lebar = 0.2059;
uniform float tinggi = 0.1663;

varying vec3 pos_tempatan;

void vertex() {
	// VERTEX dalam vertex() ialah ruang tempatan mesh (meter untuk sfera ini).
	pos_tempatan = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos_tempatan.x / (2.0 * lebar) + 0.5,
		0.5 - pos_tempatan.y / (2.0 * tinggi));
	vec4 c = texture(tex, uv);
	// Luar kawasan PNG: guna kulit kosong.
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		c.a = 0.0;
	}
	// Belakang kepala: kulit kosong, bukan muka.
	float depan = smoothstep(0.0158, 0.1109, -pos_tempatan.z);
	ALBEDO = mix(kulit, c.rgb, c.a * depan);
}
