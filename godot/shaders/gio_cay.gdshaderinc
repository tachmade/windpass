// Gió chung cho THÂN và LÁ của cùng một cây: cùng nhịp, cùng biên độ theo độ cao
// -> lá không còn đung đưa lệch khỏi thân.
// v: đỉnh (toạ độ của cây), goc: vị trí gốc cây trong thế giới.
vec3 gio_cay(vec3 v, vec3 goc, float lay, float cao, float time) {
	float h = clamp(v.y / cao, 0.0, 1.0);
	float t = time * 1.2 + goc.x * 0.05 + goc.z * 0.07;
	float k = lay * h * h;
	return vec3(sin(t) * k + sin(t * 3.7) * k * 0.15, 0.0, cos(t * 0.8) * k * 0.6);
}
