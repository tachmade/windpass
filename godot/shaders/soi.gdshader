// Lề sỏi / rãnh đất sát đường.
shader_type spatial;

uniform vec3 mau : source_color = vec3(0.38, 0.35, 0.30);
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
	float w = length(fwidth(p));
	float soi = mix(nhieu(p * 18.0), 0.5, clamp(w * 25.0, 0.0, 1.0));
	float mang = nhieu(p * 0.8);
	vec3 c = mau * (0.7 + 0.5 * soi) * (0.85 + 0.3 * mang);
	c = mix(c, vec3(0.28, 0.40, 0.14), smoothstep(0.62, 0.8, nhieu(p * 0.45 + 3.0)) * 0.7);
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
