# Người trượt: chạy TỰ DO trên mặt đất thật (mặt nhựa + bản đồ độ cao sườn núi).
#  - Trên đường: bám nhựa tốt. Ra cỏ: bị cản mạnh (chậm lại), khó rẽ.
#  - Mặt đất tụt nhanh hơn rơi tự do (mép dốc) -> BAY theo quỹ đạo, chạm đất mạnh mới ngã.
#  - Đứng trên chỗ quá dốc (> ~34°) một lúc -> mất thăng bằng. Đâm cây/đá khi nhanh -> ngã.
# Vị trí so với đường (s: đã đi bao xa, u: lệch ngang) chỉ dùng cho điểm kiểm tra, camera, tự lái.
extends Node3D

signal te_nga(kieu: String)

const TuThe = preload("res://scripts/tu_the.gd")
const MO_HINH := preload("res://assets/nhan_vat.glb")
const SH_AO := preload("res://shaders/ao_bay.gdshader")

# --- Thông số cảm giác lái (chỉnh ở đây) ---
const TRONG_LUC := 9.81
const MA_SAT_LAN := 0.10        # m/s² cản lăn trên nhựa
const CAN_GIO := 0.0024
const CAN_GIO_TUCK := 0.0015
const CAN_GIO_DUNG := 0.0052
const CAN_CO := 0.55            # cản lăn trên cỏ (m/s²)
const CAN_CO_THEO_TOC := 0.20   # cản thêm trên cỏ theo tốc độ
const BAM_DUONG := 7.0
const BAM_TUCK := 4.2
const BAM_DRIFT := 11.0
const GIAM_PHANH_TAY := 6.5
const GIAM_DRIFT := 3.0
const NGA_CHAM_DAT := 6.5       # m/s: đập xuống đất nhanh hơn mức này (vuông góc mặt đất) là ngã
const DOC_MAT_THANG_BANG := 0.83   # cos(~34°): dốc hơn thế là đứng không vững
const TOC_DO_DAM_CAY := 5.0
const XA_DUONG_TOI_DA := 45.0

var duong                       # duong.gd
var the_gioi                    # the_gioi.gd (để biết cây ở đâu)
var dieu_khien := false
var tu_lai := false
var tu_phanh := false
var giu_yen := false
var ep_truot := false
var ep_lai := 0.0

# Trạng thái vật lý (toạ độ thế giới)
var vi_tri := Vector3.ZERO      # điểm chạm đất dưới ván
var huong := Vector3.FORWARD    # hướng ván (nằm ngang)
var v := 0.0                    # tốc độ dọc hướng ván
var vy := 0.0                   # vận tốc đứng
var tren_khong := false
var thoi_gian_bay := 0.0
var phap := Vector3.UP          # pháp tuyến mặt đất dưới chân
var chi_so := 0
var s := 0.0
var u := 0.0
var psi := 0.0                  # góc lệch hướng ván so với đường (+ trái)
var trang_thai := 0             # 0 đang trượt, 1 đang té
var kieu_te := ""

# Giá trị làm mượt (camera / âm thanh / tư thế)
var lai := 0.0
var tuck := 0.0
var dung := 0.0
var truot := 0.0
var huong_truot := 1.0
var tren_co := 0.0
var va_cham := 0.0
var huong_di := Vector3.FORWARD
var te_t := 0.0
var _mat_tb := 0.0

var _nghieng := 0.0
var _xoay_van := 0.0
var _quay_te := Vector3.ZERO
var _nut_nghieng: Node3D
var _nut_xoay: Node3D
var _mo_hinh: Node3D
var _vl_ao: ShaderMaterial
var _gio := Vector3.ZERO
var _tu_the
var _tia_lua: GPUParticles3D
var _bui: GPUParticles3D


func _ready() -> void:
	_nut_nghieng = Node3D.new()
	add_child(_nut_nghieng)
	_nut_xoay = Node3D.new()
	_nut_nghieng.add_child(_nut_xoay)
	_mo_hinh = MO_HINH.instantiate()
	_nut_xoay.add_child(_mo_hinh)
	_gan_ao_bay()
	_tu_the = TuThe.new()
	if not _tu_the.khoi_tao(_mo_hinh):
		_tu_the = null
	_tia_lua = _tao_hat(Color(1.0, 0.65, 0.2), 0.05, 90, 0.45, 2.0, 4.5, true)
	_bui = _tao_hat(Color(0.62, 0.60, 0.56, 0.28), 0.45, 30, 1.0, 0.2, 0.8, false)


func _gan_ao_bay() -> void:
	# Thay vật liệu áo phông bằng shader vải bay theo gió (độ bay lưu ở UV.x từ Blender)
	for mi in _mo_hinh.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var vl := m.mesh.surface_get_material(i)
			if vl and vl.resource_name == "Ao_Trang":
				_vl_ao = ShaderMaterial.new()
				_vl_ao.shader = SH_AO
				if vl is BaseMaterial3D:
					var c := (vl as BaseMaterial3D).albedo_color
					_vl_ao.set_shader_parameter("mau", Vector3(c.r, c.g, c.b))
				m.set_surface_override_material(i, _vl_ao)
				if OS.get_cmdline_user_args().has("--tu-dong"):
					print("[AO] gắn shader áo bay vào ", m.name, " mặt ", i)


func _tao_hat(mau: Color, co: float, so: int, song: float, v0: float, v1: float, phat_sang: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = so
	p.lifetime = song
	p.local_coords = false
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = v0
	pm.initial_velocity_max = v1
	pm.gravity = Vector3(0, -9.8 if phat_sang else 0.4, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	var g := Gradient.new()
	g.set_color(0, mau)
	g.set_color(1, Color(mau.r, mau.g, mau.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(co, co)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	var tron := GradientTexture2D.new()
	tron.fill = GradientTexture2D.FILL_RADIAL
	tron.fill_from = Vector2(0.5, 0.5)
	tron.fill_to = Vector2(0.5, 0.0)
	var gt2 := Gradient.new()
	gt2.set_color(0, Color(1, 1, 1, 1))
	gt2.set_color(1, Color(1, 1, 1, 0))
	tron.gradient = gt2
	m.albedo_texture = tron
	if phat_sang:
		m.albedo_color = Color(2.5, 1.6, 0.6)
	q.material = m
	p.draw_pass_1 = q
	get_parent().add_child.call_deferred(p)
	return p


# ------------------------------------------------------------ hồi sinh
func hoi_sinh(s0: float, v0: float = 0.0) -> void:
	chi_so = duong._chi_so(s0)
	vi_tri = duong.vi_tri(s0) + Vector3.UP * 0.02
	var t: Vector3 = duong.huong(s0)
	huong = Vector3(t.x, 0.0, t.z).normalized()
	v = v0
	vy = 0.0
	tren_khong = false
	thoi_gian_bay = 0.0
	trang_thai = 0
	kieu_te = ""
	truot = 0.0
	tuck = 0.0
	dung = 0.0
	lai = 0.0
	tren_co = 0.0
	_mat_tb = 0.0
	_nghieng = 0.0
	_xoay_van = 0.0
	te_t = 0.0
	phap = Vector3.UP
	_nut_nghieng.rotation = Vector3.ZERO
	_nut_xoay.rotation = Vector3.ZERO
	_nut_xoay.position = Vector3.ZERO
	_cap_nhat_vi_tri_duong()
	_dat_bien_doi()


# ------------------------------------------------------------ mặt đất
const LE_NEN := 4.3            # nền đường: nhựa 3 m + lề cỏ phẳng tới 4,3 m mỗi bên
const CHUYEN := 2.5            # bề rộng dải chuyển từ lề sang sườn núi
const VY_LEN_TOI_DA := 0.55    # vận tốc đi lên do đất nâng tối đa = 0,55 * tốc độ (dốc ~29°)


func _lech(p: Vector3) -> Vector2:
	var i: int = duong.tim_gan(p, chi_so, 12)
	return duong.toa_do(p, i)


func _tren_nhua(p: Vector3) -> bool:
	return absf(_lech(p).y) <= duong.nua_be_rong + 0.05


func _cao_mat(p: Vector3) -> float:
	# Nhựa: độ cao tim đường. Lề (tới 4,3 m): phẳng, hơi thấp dần. Ngoài nữa: bản đồ độ cao.
	# Từ 4,3 m tới 4,3 + CHUYEN m: chuyển dần từ lề sang đất (không có bậc -> không bị hất lên).
	var su := _lech(p)
	var au := absf(su.y)
	var y: float = duong.vi_tri(su.x).y
	var le := y + 0.02 - 0.14 * clampf((au - duong.nua_be_rong) / 1.3, 0.0, 1.0)
	if au <= LE_NEN:
		return le
	var dat: float = duong.do_cao_dat(p.x, p.z)
	if au >= LE_NEN + CHUYEN:
		return dat
	var t := (au - LE_NEN) / CHUYEN
	t = t * t * (3.0 - 2.0 * t)
	if dat > le:
		return lerpf(le, dat, t)          # phía dốc lên: dốc dần lên như bờ cỏ
	return dat if t > 0.5 else le         # phía dốc xuống: giữ mép thật để còn bay qua được


func _phap_mat(p: Vector3) -> Vector3:
	var au := absf(_lech(p).y)
	if au <= LE_NEN:
		return Vector3.UP
	if au < LE_NEN + CHUYEN:
		# pháp tuyến theo chính mặt đã làm mượt
		var e := 0.5
		var hx := _cao_mat(p + Vector3(e, 0, 0)) - _cao_mat(p - Vector3(e, 0, 0))
		var hz := _cao_mat(p + Vector3(0, 0, e)) - _cao_mat(p - Vector3(0, 0, e))
		return Vector3(-hx, 2.0 * e, -hz).normalized()
	return duong.phap_tuyen_dat(p.x, p.z)


func _cap_nhat_vi_tri_duong() -> void:
	chi_so = duong.tim_gan(vi_tri, chi_so)
	var su: Vector2 = duong.toa_do(vi_tri, chi_so)
	s = clampf(su.x, 0.0, duong.dai)
	u = su.y
	var t: Vector3 = duong.huong(s)
	var th := Vector3(t.x, 0.0, t.z).normalized()
	psi = atan2(th.cross(huong).y, th.dot(huong))


# ------------------------------------------------------------ vòng lặp
func _process(delta: float) -> void:
	if duong == null:
		return
	var buoc := int(ceil(delta / (1.0 / 60.0)))
	var dt := delta / float(buoc)
	for _i in buoc:
		if trang_thai == 1:
			_cap_nhat_te(dt)
		elif not giu_yen:
			_cap_nhat(dt)
	va_cham = move_toward(va_cham, 0.0, delta * 3.0)
	_dat_bien_doi()
	_cap_nhat_hinh(delta)


func _doc_dieu_khien() -> Array:
	var vao_lai := 0.0
	var vao_tuck := false
	var vao_truot := false
	var vao_phanh := false
	if dieu_khien:
		if tu_lai:
			var r := _tu_lai()
			vao_lai = r[0]
			vao_tuck = r[1]
			vao_truot = r[2]
		else:
			vao_lai = Input.get_axis("trai", "phai")
			vao_tuck = Input.is_action_pressed("tuck")
			vao_truot = Input.is_action_pressed("truot")
			vao_phanh = Input.is_action_pressed("phanh")
	if ep_truot:
		vao_truot = true
		vao_lai = 0.0
	if ep_lai != 0.0:
		vao_lai = ep_lai
		vao_truot = false
		vao_tuck = true
	if tu_phanh:
		vao_lai = _tu_lai()[0]
		vao_truot = v > 5.0
		vao_phanh = true
		vao_tuck = false            # đã về đích: không đẩy chân lấy đà nữa, phanh tới khi dừng
	return [vao_lai, vao_tuck, vao_truot, vao_phanh]


func _cap_nhat(dt: float) -> void:
	var vao: Array = _doc_dieu_khien()
	var vao_lai: float = vao[0]
	var vao_tuck: bool = vao[1]
	var vao_truot: bool = vao[2]
	var vao_phanh: bool = vao[3]
	lai = move_toward(lai, vao_lai, dt * (5.0 if absf(vao_lai) > absf(lai) else 7.0))
	tuck = move_toward(tuck, 1.0 if (vao_tuck and not vao_truot) else 0.0, dt * 3.0)
	dung = move_toward(dung, 1.0 if (vao_phanh and not vao_truot) else 0.0, dt * 3.0)
	if vao_truot and truot < 0.05:
		huong_truot = -1.0 if lai > 0.15 else 1.0
	truot = move_toward(truot, 1.0 if (vao_truot and not tren_khong) else 0.0, dt * (5.0 if vao_truot else 3.0))

	if tren_khong:
		_cap_nhat_bay(dt)
		return

	var nhua := _tren_nhua(vi_tri)
	tren_co = move_toward(tren_co, 0.0 if nhua else 1.0, dt * 6.0)

	# --- Tốc độ: trọng lực theo độ dốc dưới ván, cản gió, cản lăn, phanh ---
	var h_truoc := _cao_mat(vi_tri + huong * 0.7)
	var h_sau := _cao_mat(vi_tri - huong * 0.7)
	var doc := (h_sau - h_truoc) / 1.4
	var can := lerpf(CAN_GIO, CAN_GIO_TUCK, tuck)
	can = lerpf(can, CAN_GIO_DUNG, dung)
	var a: float = TRONG_LUC * doc / sqrt(1.0 + doc * doc) - MA_SAT_LAN - can * v * v
	var phanh_thang := truot * (1.0 - minf(absf(lai) * 1.5, 1.0))
	var drift := truot - phanh_thang
	a -= phanh_thang * GIAM_PHANH_TAY + drift * GIAM_DRIFT + dung * 0.6
	a -= tren_co * (CAN_CO + CAN_CO_THEO_TOC * v)
	if vao_tuck and v < 4.0 and not vao_truot:
		a += (1.3 if nhua else 1.1) * (1.0 - v / 4.0)     # đẩy chân lấy đà (cả trên cỏ)
	v = maxf(v + a * dt, 0.0)

	# --- Rẽ ---
	var bam := lerpf(BAM_DUONG, BAM_TUCK, tuck)
	bam = lerpf(bam, BAM_DRIFT, drift)
	bam *= lerpf(1.0, 0.5, tren_co)
	var w_max := minf(1.9, bam / maxf(v, 1.5))
	var w := -lai * w_max
	if v < 1.0 and absf(psi) > 1.0 and absf(lai) < 0.2:
		w = -signf(psi) * 1.5                 # gần như đứng yên mà quay lệch -> tự xoay ván lại
	huong = huong.rotated(Vector3.UP, w * dt).normalized()

	# --- Di chuyển + bám đất hoặc bay ---
	var moi := vi_tri + huong * v * dt
	if not nhua and phap.y < 0.97:
		# trên sườn cỏ dốc: bị trôi dần xuống theo chiều dốc (leo bờ dốc thì trượt ngược về đường)
		moi += Vector3(phap.x, 0.0, phap.z) * 7.0 * dt
	var h_moi := _cao_mat(moi)
	var roi_tu_do := vi_tri.y + vy * dt - 0.5 * TRONG_LUC * dt * dt
	if h_moi < roi_tu_do - 0.06 and v > 3.0:
		tren_khong = true
		thoi_gian_bay = 0.0
		if tu_lai:
			print("[BAY] s=%.0f u=%.1f v=%.0f km/h vy=%.1f dh=%.2f" % [s, u, v * 3.6, vy, h_moi - vi_tri.y])
		vi_tri = Vector3(moi.x, vi_tri.y + vy * dt, moi.z)
		vy -= TRONG_LUC * dt
	else:
		# Đất nâng lên đột ngột (ô lưới độ cao) không được hất người bay lên trời
		vy = clampf((h_moi - vi_tri.y) / dt, -30.0, minf(30.0, v * VY_LEN_TOI_DA))
		vi_tri = Vector3(moi.x, h_moi, moi.z)
	phap = _phap_mat(vi_tri)
	_cap_nhat_vi_tri_duong()
	_kiem_tra_va_cham(dt, nhua)


func _cap_nhat_bay(dt: float) -> void:
	thoi_gian_bay += dt
	tren_co = move_toward(tren_co, 0.0, dt * 3.0)
	vy -= TRONG_LUC * dt
	v *= 1.0 - 0.03 * dt
	huong = huong.rotated(Vector3.UP, -lai * 0.08 * dt).normalized()
	vi_tri += huong * v * dt + Vector3.UP * vy * dt
	phap = Vector3.UP
	_cap_nhat_vi_tri_duong()
	var mat := _cao_mat(vi_tri)
	if vi_tri.y <= mat:
		var n := _phap_mat(vi_tri)
		var van_toc := huong * v + Vector3.UP * vy
		var dap := -van_toc.dot(n)
		if tu_lai:
			print("[CHAM DAT] sau %.2f s, dap %.1f m/s, u=%.1f" % [thoi_gian_bay, dap, u])
		vi_tri.y = mat
		tren_khong = false
		if dap > NGA_CHAM_DAT:
			_bat_dau_te("nga_dat")
			return
		var tiep_tuyen := van_toc - n * van_toc.dot(n)
		v = Vector3(tiep_tuyen.x, 0.0, tiep_tuyen.z).length() * 0.9
		vy = 0.0
		va_cham = minf(1.0, va_cham + dap * 0.12)
	elif thoi_gian_bay > 6.0 or not duong.trong_ban_do(vi_tri.x, vi_tri.z):
		_bat_dau_te("lac")


func _kiem_tra_va_cham(dt: float, nhua: bool) -> void:
	if tu_phanh:
		return
	# Quá dốc dưới chân -> mất thăng bằng
	# (chỉ tính khi đang lao XUỐNG chỗ dốc; leo lên bờ dốc thì chỉ bị trôi ngược lại)
	var xuong_doc := Vector3(phap.x, 0.0, phap.z).normalized().dot(huong) > 0.2
	if not nhua and phap.y < DOC_MAT_THANG_BANG and (xuong_doc or v < 1.0):
		_mat_tb += dt
	else:
		_mat_tb = maxf(0.0, _mat_tb - dt * 2.0)
	if _mat_tb > (0.5 if v > 2.5 else 1.5):
		_bat_dau_te("mat_thang_bang")
		return
	# Cây, đá
	if not nhua and the_gioi != null:
		var day: Vector3 = the_gioi.va_cham_cay(vi_tri)
		if day != Vector3.ZERO:
			if v > TOC_DO_DAM_CAY:
				_bat_dau_te("dam_cay")
				return
			vi_tri += day
			v *= 0.3
			va_cham = 0.6
	# Đi lạc quá xa đường
	if absf(u) > XA_DUONG_TOI_DA or not duong.trong_ban_do(vi_tri.x, vi_tri.z):
		_bat_dau_te("lac")


func _bat_dau_te(kieu: String) -> void:
	trang_thai = 1
	kieu_te = kieu
	te_t = 0.0
	truot = 0.0
	tren_khong = false
	_quay_te = Vector3(randf_range(3, 6), randf_range(-4, 4), randf_range(4, 7) * (1 if randf() < 0.5 else -1))
	va_cham = 1.0
	te_nga.emit(kieu)


func _cap_nhat_te(dt: float) -> void:
	te_t += dt
	v = maxf(v - 8.0 * dt, 0.0)
	vi_tri += huong * v * dt
	vi_tri.y = _cao_mat(vi_tri)
	var cham := clampf(v / 10.0, 0.0, 1.0)
	_nut_xoay.rotation += _quay_te * dt * maxf(cham, 0.15 if te_t < 0.8 else 0.0)
	_nut_xoay.position.y = maxf(0.0, 0.5 * sin(minf(te_t * 4.0, PI)))


# ------------------------------------------------------------ tự lái (chạy thử / về đích)
func _tu_lai() -> Array:
	var k_max := 0.0
	for d in [6.0, 12.0, 18.0, 26.0, 36.0, 48.0, 62.0]:
		k_max = maxf(k_max, absf(duong.do_cong(s + d)))
	var k_toi: float = duong.do_cong(s + 3.0 + v * 0.2)
	var v_muc := clampf(sqrt(5.2 / maxf(k_max, 0.0001)), 6.0, 24.0)
	var psi_muc := clampf(u * 0.15, -0.35, 0.35)
	var bam := lerpf(BAM_DUONG, BAM_TUCK, tuck)
	var w_max := minf(1.9, bam / maxf(v, 1.5))
	var w_can := k_toi * v + 3.0 * (psi_muc - psi)
	var l := clampf(-w_can / maxf(w_max, 0.01), -1.0, 1.0)
	return [l, v < v_muc - 2.0, v > v_muc + 1.5]


# ------------------------------------------------------------ hiển thị
func _dat_bien_doi() -> void:
	huong_di = huong
	var len_ := phap if not tren_khong else Vector3.UP
	var truoc := (huong - len_ * huong.dot(len_)).normalized()
	global_transform = Transform3D(Basis.looking_at(truoc, len_), vi_tri)


func _cap_nhat_hinh(delta: float) -> void:
	if _vl_ao:
		# gió tương đối = ngược chiều chuyển động (làm mượt để áo không giật)
		var muc_gio := -(huong * v + Vector3.UP * (vy if tren_khong else 0.0))
		_gio = _gio.lerp(muc_gio, 1.0 - exp(-4.0 * delta))
		_vl_ao.set_shader_parameter("gio", _gio)
	if trang_thai == 0:
		var muc_nghieng := lai * deg_to_rad(24.0) * clampf(v / 10.0, 0.0, 1.0) * (1.0 - truot * 0.7)
		_nghieng = lerpf(_nghieng, muc_nghieng, 1.0 - exp(-8.0 * delta))
		_nut_nghieng.rotation = Vector3(0, 0, -_nghieng)
		var muc_xoay := truot * huong_truot * deg_to_rad(80.0) - lai * truot * deg_to_rad(12.0)
		_xoay_van = lerpf(_xoay_van, muc_xoay, 1.0 - exp(-9.0 * delta))
		_nut_xoay.rotation = Vector3(0, _xoay_van, 0)

	if _tu_the:
		var tt := 1.0 - truot
		var nhanh := clampf(v / 6.0, 0.0, 1.0)
		var te := clampf(te_t * 3.0, 0.0, 1.0) if trang_thai == 1 else 0.0
		var bay := 0.6 if tren_khong else 0.0
		_tu_the.ap_dung({
			"Tuck": maxf(tuck * tt, bay),
			"DungThang": dung * tt,
			"CarvePhai": maxf(lai, 0.0) * tt * nhanh * (1.0 - tuck * 0.5),
			"CarveTrai": maxf(-lai, 0.0) * tt * nhanh * (1.0 - tuck * 0.5),
			"ChongTay": truot * (1.0 - te),
			"Te": te,
		})

	var phat := truot > 0.6 and v > 3.0 and trang_thai == 0 and not tren_khong and tren_co < 0.5
	if _tia_lua and _tu_the:
		var tay: Vector3 = _tu_the.vi_tri_xuong("hand.L")
		tay.y = vi_tri.y + 0.03
		_tia_lua.global_position = tay
		_bui.global_position = tay
		_tia_lua.emitting = phat
		_bui.emitting = phat
		_tia_lua.amount_ratio = clampf(v / 15.0, 0.2, 1.0)
