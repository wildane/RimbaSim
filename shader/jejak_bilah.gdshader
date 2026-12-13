shader_type spatial;
// Jejak bilah: jalur rata yang menyala di tepi dan pudar pada bahagian lama.
// Semua kesan dibuat dengan math, tiada tekstur luar. Selamat untuk renderer
// mobile kerana hanya guna unshaded, blend_add dan vertex color.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 warna : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float kegelapan : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// UV.x melintang jalur: tepi luar lebih lembut dan lebih terang sedikit.
	float tepi = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
	// Jalur halus di sepanjang jalur supaya tepi tidak rata.
	float jalur = 0.8 + 0.2 * sin(UV.y * 26.0 + UV.x * 7.0);
	float pudar = COLOR.a * tepi * jalur * (1.0 - kegelapan);
	ALBEDO = warna.rgb * COLOR.rgb;
	ALPHA = clamp(pudar, 0.0, 1.0);
}
