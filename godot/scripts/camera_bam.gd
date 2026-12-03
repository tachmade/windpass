# Camera bám sau lưng, đặt thấp, góc rộng – bắt chước cảnh quay trong video:
#  - Rung kiểu bị gió đánh bằng nhiễu mượt (FastNoiseLite), chủ yếu là lắc nghiêng (roll)
#  - Rung mạnh dần theo tốc độ, mạnh hơn khi lướt qua hàng cây, khi drift, khi ra cỏ
#  - FOV mở rộng khi tăng tốc, camera nghiêng theo hướng cua
extends Camera3D

var muc_tieu                    # nguoi_choi.gd
var nhieu := FastNoiseLite.new()
var t := 0.0
var huong := Vector3.BACK
var giat := 0.0                 # cú giật (bắt đầu drift, đâm rào)
var _dang_truot := false
var _lan_dau := true
var nhin_tren_cao := false
var nhin_ben := false
var do_cao_nhin := 1.0


func _ready() -> void:
	nhieu.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nhieu.frequency = 1.0
	nhieu.fractal_octaves = 2
	near = 0.05
	far = 14000.0
	fov = 70.0


func dat_lai() -> void:
	_lan_dau = true


func _process(delta: float) -> void:
	if muc_tieu == null:
		return
	t += delta
	var v: float = muc_tieu.v
	var sn := clampf(v / 22.0, 0.0, 1.2)
	var sn1 := minf(sn, 1.0)

	var h: Vector3 = muc_tieu.huong_di
	h.y = 0.0
	if muc_tieu.trang_thai == 1 or h.length() < 0.1:
		h = huong
	h = h.normalized()
	if _lan_dau:
		huong = h
	huong = huong.slerp(h, 1.0 - exp(-5.0 * delta)).normalized()

	var goc: Vector3 = muc_tieu.global_position
	var xa := lerpf(3.4, 3.1, sn1)
	var cao := lerpf(1.8, 1.45, sn1)
	var vt := goc - huong * xa + Vector3.UP * cao
	if _lan_dau:
		global_position = vt
		_lan_dau = false
	elif muc_tieu.trang_thai == 1:
		pass        # té / rơi vực: camera đứng lại nhìn theo
	else:
		global_position = global_position.lerp(vt, 1.0 - exp(-30.0 * delta))
	if nhin_ben:           # (gỡ lỗi) nhìn ngang sát người trượt
		global_position = goc + huong.cross(Vector3.UP).normalized() * 2.2 + huong * 0.6 + Vector3.UP * 1.0
		look_at(goc + Vector3.UP * 0.9, Vector3.UP)
		return
	if nhin_tren_cao:      # (gỡ lỗi) nhìn từ trên cao
		global_position = goc - huong * 14.0 * do_cao_nhin + Vector3.UP * 12.0 * do_cao_nhin
		look_at(goc, Vector3.UP)
		return
	if muc_tieu.trang_thai == 1:
		look_at(goc + Vector3.UP * 0.4, Vector3.UP)
	else:
		look_at(goc + huong * 6.0 + Vector3.UP * 0.35, Vector3.UP)

	# FOV mở rộng theo tốc độ
	var truot: float = muc_tieu.truot
	fov = lerpf(fov, 68.0 + 28.0 * pow(sn1, 1.3) + truot * 4.0, 1.0 - exp(-3.0 * delta))

	# Cú giật khi bắt đầu drift hoặc va chạm
	if truot > 0.5 and not _dang_truot:
		giat += 0.7
	_dang_truot = truot > 0.5
	giat = minf(giat + float(muc_tieu.va_cham) * delta * 6.0, 1.5)
	giat = move_toward(giat, 0.0, delta * 2.2)

	# Độ mạnh rung (độ) – tăng theo tốc độ, hàng cây, drift, cỏ
	var cay: float = muc_tieu.duong.mat_do(muc_tieu.s)
	var co: float = muc_tieu.tren_co
	var manh := (0.2 + 2.5 * sn * sn) * (1.0 + 0.8 * cay + 0.8 * truot + 1.2 * co) + giat * 3.5
	manh = minf(manh, 5.5)
	var roll_rung := deg_to_rad(manh) * (nhieu.get_noise_1d(t * 9.0) * 0.8 + nhieu.get_noise_1d(t * 2.1 + 50.0) * 0.5)
	# Nghiêng theo cua
	var roll_cua := -float(muc_tieu.lai) * deg_to_rad(6.0) * sn1
	rotate_object_local(Vector3(0, 0, 1), roll_cua + roll_rung)
	# Xê dịch vị trí nhỏ
	var p_rung := (0.008 + 0.07 * sn * sn) * (1.0 + truot + giat * 2.0 + co)
	global_position += global_basis.x * nhieu.get_noise_1d(t * 7.0 + 100.0) * p_rung
	global_position += global_basis.y * nhieu.get_noise_1d(t * 8.5 + 200.0) * p_rung
