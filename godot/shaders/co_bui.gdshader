// Bụi cỏ ven đường: gốc sẫm, ngọn sáng úa, lay theo gió.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 goc_co : source_color = vec3(0.10, 0.20, 0.05);
uniform vec3 ngon_co : source_color = vec3(0.58, 0.66, 0.24);
varying float h;

void vertex() {
	h = UV.y;
	vec3 g = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 2.3 + g.x * 0.6 + g.z * 0.4;
	float k = 0.07 * h * h;
	VERTEX.x += sin(t) * k;
	VERTEX.z += cos(t * 1.3) * k;
}

void fragment() {
	vec3 c = mix(goc_co, ngon_co, h) * COLOR.rgb;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.25, 0.3, 0.1);
}
