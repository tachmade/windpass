// Hiệu ứng tốc độ hậu kỳ: nhòe hướng tâm CHỈ ở rìa màn hình (giữa vẫn nét)
// + vệt gió mờ chạy từ giữa ra ngoài.
shader_type canvas_item;

uniform sampler2D man_hinh : hint_screen_texture, filter_linear_mipmap;
uniform float do_nhoe : hint_range(0.0, 1.5) = 0.0;
uniform float vet_gio : hint_range(0.0, 1.0) = 0.0;
uniform float thoi_gian = 0.0;
uniform vec2 tam = vec2(0.5, 0.55);

float bam(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - tam;
	float ty_le = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 da = vec2(d.x * ty_le, d.y);
	float r = length(da);

	// Nhòe hướng tâm, mạnh dần ra rìa
	float mat_na = smoothstep(0.20, 0.85, r);
	float luong = do_nhoe * 0.13 * mat_na;
	vec3 mau = vec3(0.0);
	const int N = 12;
	for (int i = 0; i < N; i++) {
		float k = float(i) / float(N - 1);
		mau += textureLod(man_hinh, uv - d * luong * k, 0.0).rgb;
	}
	mau /= float(N);

	// Vệt gió
	float goc = atan(da.y, da.x);
	float so_tia = 46.0;
	float tia = floor(goc * so_tia);
	float ngau = bam(tia);
	float pha = fract(r * 1.4 - thoi_gian * (1.6 + ngau * 2.2) + ngau * 9.0);
	float vet = step(0.80, ngau) * smoothstep(0.0, 0.12, pha) * smoothstep(0.6, 0.12, pha);
	float manh = 1.0 - abs(fract(goc * so_tia) - 0.5) * 2.0;
	vet *= smoothstep(0.55, 1.0, manh);
	vet *= smoothstep(0.32, 0.9, r);
	mau += vec3(1.0) * vet * vet_gio * 0.20;

	COLOR = vec4(mau, 1.0);
}
