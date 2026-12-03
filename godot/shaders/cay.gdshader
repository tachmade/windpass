// Cây / bụi: màu theo từng cây (MultiMesh), gốc tán tối hơn ngọn, đung đưa nhẹ theo gió.
shader_type spatial;
#include "res://shaders/gio_cay.gdshaderinc"

uniform vec3 mau : source_color = vec3(0.1, 0.25, 0.1);
uniform float cao = 16.0;
uniform float lay = 0.25;
varying float h;

void vertex() {
	h = clamp(VERTEX.y / cao, 0.0, 1.0);
	vec3 goc = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX += gio_cay(VERTEX, goc, lay, cao, TIME);
}

void fragment() {
	vec3 c = mau * COLOR.rgb;
	c *= mix(0.5, 1.12, h);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.12, 0.14, 0.05);
}
