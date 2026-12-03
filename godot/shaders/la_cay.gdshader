// Mảng lá: ảnh chùm lá có trong suốt (cắt theo kênh alpha), pháp tuyến hướng ra từ tâm tán
// để cả tán trông tròn khối, lá phía trong tối hơn, nắng xuyên qua lá (backlight), lay theo gió.
// kieu_non = 1: tán hình nón (thông) -> pháp tuyến hướng ra từ trục thân, lá sát thân tối hơn.
shader_type spatial;
#include "res://shaders/gio_cay.gdshaderinc"
render_mode cull_disabled;

uniform sampler2D anh : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 mau : source_color = vec3(1.0);
uniform vec3 tam_tan = vec3(0.0, 7.0, 0.0);
uniform float cao = 10.0;
uniform float lay = 0.3;
uniform float kieu_non = 0.0;
uniform float non_day = 4.0;     // bán kính tán nón ở gốc
uniform float non_z0 = 1.5;      // độ cao bắt đầu tán
varying vec3 phap_tan;
varying float h;
varying float sau;               // 0 = sát thân (tối), 1 = rìa tán

void vertex() {
	h = clamp(VERTEX.y / cao, 0.0, 1.0);
	vec3 n;
	if (kieu_non > 0.5) {
		float r = length(VERTEX.xz);
		float r_max = max(non_day * (1.0 - clamp((VERTEX.y - non_z0) / (cao - non_z0), 0.0, 1.0)) + 0.4, 0.5);
		sau = clamp(r / r_max, 0.0, 1.0);
		n = normalize(vec3(VERTEX.x, 0.45 * r + 0.25, VERTEX.z));
	} else {
		n = normalize(VERTEX - tam_tan + vec3(0.0, 0.4, 0.0));
		sau = 1.0;
	}
	phap_tan = (MODELVIEW_MATRIX * vec4(n, 0.0)).xyz;
	vec3 goc = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// cả cây lắc theo cùng một hàm gió với thân
	VERTEX += gio_cay(VERTEX, goc, lay, cao, TIME);
	// rung nhẹ riêng của đầu cành/mảng lá: chỗ gắn vào thân thì đứng yên theo thân
	float t = TIME * 1.2 + goc.x * 0.05 + goc.z * 0.07;
	float tu_do = kieu_non > 0.5 ? clamp(length(VERTEX.xz) / 1.8, 0.0, 1.0) : 1.0;
	VERTEX.x += sin(t * 4.1 + VERTEX.y) * 0.035 * tu_do;
	VERTEX.z += cos(t * 3.3 + VERTEX.x) * 0.035 * tu_do;
}

void fragment() {
	vec4 a = texture(anh, UV);
	ALPHA = a.a;
	// Ở xa ảnh lá bị thu nhỏ (mipmap) làm kim/lá mỏng dần -> hạ ngưỡng cắt để tán vẫn dày
	ALPHA_SCISSOR_THRESHOLD = mix(0.5, 0.1, smoothstep(15.0, 90.0, length(VERTEX)));
	NORMAL = normalize(phap_tan);
	float bong_trong = mix(0.35, 1.05, smoothstep(0.1, 0.95, sau));
	ALBEDO = a.rgb * mau * COLOR.rgb * mix(0.6, 1.1, h) * bong_trong;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	// kim thông dày, ít xuyên sáng hơn lá to (tránh mảng cam như lá úa khi ngược nắng)
	BACKLIGHT = a.rgb * mau * (kieu_non > 0.5 ? 0.22 : 0.55) * bong_trong;
}
