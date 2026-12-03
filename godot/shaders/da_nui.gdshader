// Sườn núi: cỏ núi (xanh loang lổ, úa vàng) kể cả dốc 45°; chỉ chỗ quá dốc (>~60°) mới lộ đá.
shader_type spatial;
render_mode cull_disabled;   // vẽ cả hai mặt (không phụ thuộc thứ tự đỉnh)

uniform vec3 co_xanh : source_color = vec3(0.17, 0.31, 0.07);
uniform vec3 co_ua : source_color = vec3(0.42, 0.40, 0.15);
uniform vec3 da_sang : source_color = vec3(0.56, 0.54, 0.50);
uniform vec3 da_toi : source_color = vec3(0.27, 0.26, 0.25);
uniform float ep_da = 0.0;          // 1 = luôn là đá (dùng cho đá tảng)
varying vec3 vi_tri;
varying vec3 phap;

float bam3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float nhieu3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(bam3(i), bam3(i + vec3(1, 0, 0)), u.x), mix(bam3(i + vec3(0, 1, 0)), bam3(i + vec3(1, 1, 0)), u.x), u.y);
	float b = mix(mix(bam3(i + vec3(0, 0, 1)), bam3(i + vec3(1, 0, 1)), u.x), mix(bam3(i + vec3(0, 1, 1)), bam3(i + vec3(1, 1, 1)), u.x), u.y);
	return mix(a, b, u.z);
}

void vertex() {
	vi_tri = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	phap = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = vi_tri;
	float w = length(fwidth(p));
	float n_lon = nhieu3(p * 0.025);
	float n_vua = nhieu3(p * 0.21);
	float n_nho = mix(nhieu3(p * 1.7), 0.5, clamp(w * 3.0, 0.0, 1.0));

	// Cỏ núi
	vec3 co = mix(co_xanh, co_ua, smoothstep(0.55, 0.8, n_lon) * 0.55);
	co *= 0.72 + 0.26 * n_vua + 0.16 * n_nho;

	// Đá: vân lớp nằm ngang uốn lượn + khe nứt sẫm
	float lop = sin(p.y * 1.3 + nhieu3(p * 0.08) * 6.0) * 0.5 + 0.5;
	vec3 da = mix(da_toi, da_sang, 0.35 + 0.35 * lop + 0.3 * n_vua);
	da *= 0.85 + 0.25 * n_nho;
	float khe = abs(nhieu3(p * vec3(0.35, 0.12, 0.35)) - 0.5);
	da *= mix(0.55, 1.0, smoothstep(0.0, 0.05 + w * 0.2, khe));

	float doc = 1.0 - abs(phap.y);
	float m = smoothstep(0.46, 0.62, doc + (n_vua - 0.5) * 0.25);
	m = max(m, ep_da);
	ALBEDO = mix(co, da, m);
	ROUGHNESS = mix(0.95, 0.82, m);
	SPECULAR = mix(0.15, 0.3, m);
}
