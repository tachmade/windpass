// Mặt đường nhựa núi: hạt sạn, mảng vá, vết nứt, vệt bánh xe mòn, vạch sơn trắng ở hai mép.
// UV.x: 0..1 ngang đường (6 m), UV.y: mét dọc đường.
shader_type spatial;

uniform vec3 mau : source_color = vec3(0.25, 0.24, 0.235);
uniform vec3 mau_vach : source_color = vec3(0.86, 0.86, 0.82);
varying vec3 vi_tri;

float bam(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float nhieu(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(bam(i), bam(i + vec2(1.0, 0.0)), u.x),
	           mix(bam(i + vec2(0.0, 1.0)), bam(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	vi_tri = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vi_tri.xz;
	float x = UV.x * 6.0;            // mét tính từ mép trái
	float y = UV.y;
	float w = length(fwidth(p));
	float hat = mix(nhieu(p * 11.0) * 0.6 + nhieu(p * 29.0) * 0.4, 0.5, clamp(w * 18.0, 0.0, 1.0));
	float vua = nhieu(p * 0.3) * 0.6 + nhieu(p * 1.1) * 0.4;
	vec3 c = mau * (0.80 + 0.32 * hat) * (0.80 + 0.36 * vua);

	// Vệt bánh xe mòn sáng hơn ở hai làn
	float vet = exp(-pow((x - 1.6) / 0.45, 2.0)) + exp(-pow((x - 4.4) / 0.45, 2.0));
	c *= 1.0 + 0.10 * vet;
	// Bụi bẩn sát mép
	c *= mix(0.86, 1.0, smoothstep(0.0, 0.6, min(x, 6.0 - x)));
	// Vết nứt mảnh
	float nut = abs(nhieu(vec2(x * 1.3, y * 0.35) + 7.0) - 0.5);
	c *= 1.0 - 0.3 * (1.0 - smoothstep(0.0, 0.005 + w * 0.15, nut)) * step(0.7, nhieu(vec2(y * 0.04, 3.0)));

	// Vạch sơn mép đường (đã mòn, đứt đoạn chỗ bong)
	float vach = smoothstep(0.30, 0.31, x) * (1.0 - smoothstep(0.42, 0.43, x))
	           + smoothstep(5.57, 5.58, x) * (1.0 - smoothstep(5.69, 5.70, x));
	float mon = smoothstep(0.25, 0.6, nhieu(vec2(x * 3.0, y * 0.7)));
	vach *= mix(0.55, 1.0, mon);
	c = mix(c, mau_vach * (0.9 + 0.1 * hat), vach);

	ALBEDO = c;
	ROUGHNESS = mix(0.86 - 0.08 * vet, 0.6, vach);
	SPECULAR = 0.35;
}
