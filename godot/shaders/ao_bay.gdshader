// Áo phông bay theo gió: UV.x (ghi từ Blender) = độ bay của vải (0 dính người, 1 vạt áo).
// gio = vận tốc gió tương đối (thế giới, m/s) do nguoi_choi.gd gửi vào mỗi khung hình.
// Chậm: vạt áo lay nhẹ. Nhanh: vạt bị hất lên, phồng ra, vẫy phần phật, dạt ra sau.
// (Camera ở sau lưng nên phải có chuyển động LÊN và NGANG thì mới nhìn thấy rõ.)
shader_type spatial;
render_mode cull_disabled;     // vạt áo hất lên vẫn thấy mặt trong, không bị "thủng"

uniform vec3 mau : source_color = vec3(0.86, 0.86, 0.84);
uniform vec3 gio = vec3(0.0);
uniform float nham = 0.85;
uniform float do_manh = 1.0;   // nhân chung cho cả hiệu ứng

void vertex() {
	float b = UV.x;
	if (b > 0.001) {
		mat4 ve_ao = inverse(MODEL_MATRIX);
		vec3 g = (ve_ao * vec4(gio, 0.0)).xyz;                     // gió trong toạ độ của áo
		vec3 len = normalize((ve_ao * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		float toc = length(gio);
		float muc = pow(clamp(toc / 16.0, 0.0, 1.0), 0.8);          // ~58 km/h là mạnh nhất
		vec3 hg = toc > 0.01 ? g / toc : vec3(0.0);
		vec3 ngang = length(cross(hg, len)) > 0.01 ? normalize(cross(hg, len)) : vec3(0.0);
		vec3 n = normalize(NORMAL);
		float k = b * do_manh;

		// sóng chạy dọc vải: nhanh -> tần số cao
		float pha = TIME * (6.0 + 26.0 * muc) + VERTEX.y * 24.0 + VERTEX.x * 13.0 + VERTEX.z * 9.0;
		float song = sin(pha) * 0.6 + sin(pha * 1.7 + 1.3) * 0.4;
		float song2 = sin(pha * 0.73 + 2.1) * 0.5 + 0.5;

		float phia_sau = clamp(dot(n, hg) * 0.5 + 0.5, 0.0, 1.0);
		// 1) dạt theo gió ra sau
		vec3 dat = hg * k * (0.03 + 0.17 * muc) * (0.7 + 0.3 * song) * (0.35 + 0.65 * phia_sau);
		// 2) bị gió luồn dưới vạt hất lên
		vec3 hat = len * k * (0.012 + 0.11 * muc) * (0.55 + 0.45 * song2);
		// 3) phồng ra quanh người (thấy rõ từ phía sau: bóng áo to ra)
		vec3 phong = n * k * (0.01 + 0.075 * muc) * (0.6 + 0.4 * song);
		// 4) vẫy ngang phần phật
		vec3 vay = ngang * k * song * (0.006 + 0.06 * muc);
		// 5) đi chậm/đứng yên: gió nhẹ thổi lay lay
		vec3 nhe = vec3(sin(TIME * 2.1 + VERTEX.y * 9.0), 0.0, cos(TIME * 1.7 + VERTEX.x * 9.0)) * k * 0.006;

		vec3 lech = dat + hat + phong + vay + nhe;
		// bỏ phần lệch hướng vào trong (vải không được chui vào quần / thân / cánh tay)
		float vao = dot(lech, n);
		if (vao < 0.0) {
			lech -= n * vao;
		}
		VERTEX += lech + n * k * 0.003;
	}
}

void fragment() {
	ALBEDO = mau;
	ROUGHNESS = nham;
	BACKLIGHT = mau * 0.15;     // vải mỏng: nắng chiều xuyên nhẹ
}
