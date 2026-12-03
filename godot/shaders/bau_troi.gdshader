// Bầu trời hoàng hôn: chân trời cam vàng phía mặt trời, hồng tím phía đối diện, đỉnh trời xanh tím,
// mây nhuộm nắng (rìa sáng cam, đáy tím), mặt trời to có quầng sáng.
shader_type sky;

uniform vec3 mau_dinh : source_color = vec3(0.16, 0.22, 0.45);
uniform vec3 mau_giua : source_color = vec3(0.55, 0.50, 0.72);
uniform vec3 chan_troi_nang : source_color = vec3(1.0, 0.56, 0.24);
uniform vec3 chan_troi_xa : source_color = vec3(0.86, 0.55, 0.58);
uniform vec3 mau_duoi : source_color = vec3(0.32, 0.22, 0.24);
uniform vec3 may_sang : source_color = vec3(1.0, 0.62, 0.38);
uniform vec3 may_toi : source_color = vec3(0.36, 0.26, 0.40);
uniform float do_phu_may = 0.5;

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

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * nhieu(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	vec3 nang = vec3(1.0, 0.6, 0.3);
	vec3 huong_mt = normalize(vec3(0.85, 0.16, 0.45));
	if (LIGHT0_ENABLED) {
		nang = LIGHT0_COLOR;
		huong_mt = LIGHT0_DIRECTION;
	}
	float sd = max(dot(d, huong_mt), 0.0);
	// mức "gần phía mặt trời" theo phương ngang
	float phia = dot(normalize(vec2(d.x, d.z) + 1e-4), normalize(vec2(huong_mt.x, huong_mt.z) + 1e-4)) * 0.5 + 0.5;

	vec3 chan = mix(chan_troi_xa, chan_troi_nang, pow(phia, 2.0));
	float hh = clamp(h, 0.0, 1.0);
	vec3 mau = mix(chan, mau_giua, smoothstep(0.0, 0.28, hh));
	mau = mix(mau, mau_dinh, smoothstep(0.18, 0.85, hh));
	// dải vàng rực sát chân trời phía mặt trời
	mau += chan_troi_nang * exp(-hh * 14.0) * pow(phia, 4.0) * 0.6;
	if (h < 0.0) {
		mau = mix(chan, mau_duoi, clamp(-h * 3.0, 0.0, 1.0));
	}

	// mặt trời + quầng
	mau += vec3(1.0, 0.85, 0.6) * smoothstep(0.9993, 0.9997, sd) * 12.0;
	mau += nang * (pow(sd, 400.0) * 2.5 + pow(sd, 40.0) * 0.55 + pow(sd, 6.0) * 0.25);

	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.12) * 1.2;
		float c = fbm(uv * 1.4);
		float m = smoothstep(1.0 - do_phu_may, 1.1 - do_phu_may * 0.5, c) * smoothstep(0.0, 0.2, h);
		float day = fbm(uv * 3.1 + 4.0);
		// mây phía mặt trời sáng cam rực, phía kia hồng tím
		vec3 mm = mix(may_toi, may_sang, clamp(day * 0.9 + pow(phia, 3.0) * 0.6 - 0.15, 0.0, 1.0));
		mm += nang * pow(sd, 8.0) * 0.9 * (1.0 - day * 0.5);
		mau = mix(mau, mm, m * 0.85);
	}
	COLOR = mau;
}
