# Đạo diễn quay video giới thiệu (chạy với tham số --quay).
# Tự lái + dàn dựng từng cảnh: dịch chuyển người trượt, đổi góc máy, quay chậm, chữ lên hình.
# Quay ra file:  godot --path . --write-movie quay.avi --fixed-fps 30 --resolution 1080x1080 -- --quay
extends Node

var main                        # main.gd
const KHOI_DONG := 3.0          # chạy trước 3 s cho Godot dịch shader xong (bị cắt bỏ khi ghép video)
var t := -KHOI_DONG             # thời gian VIDEO (không bị quay chậm làm chậm theo)
var canh := -1
var may: Camera3D               # máy quay điện ảnh (các cảnh không dùng camera bám)
var _vt_may := Vector3.ZERO
var _nhin := Vector3.ZERO
var _co_dinh := Vector3.ZERO
var _t_canh := 0.0              # thời gian VIDEO từ đầu cảnh
var _tg_canh := 0.0             # thời gian GAME từ đầu cảnh
var _da_te := false
var _bay_tu := -1.0

var lop: CanvasLayer
var l_chu: Label
var l_tieu_de: Label
var l_phu: Label
var man_den: ColorRect

# (bắt đầu, tên cảnh) – thời gian tính theo giây video
const CANH := [
	[-KHOI_DONG, "thap"],      # máy đặt sát mặt đường, người lao qua
	[4.6, "drone"],     # flycam hạ từ trên cao xuống bám theo
	[10.0, "bam"],      # góc nhìn khi chơi
	[15.0, "truoc"],    # máy đi trước, nhìn ngược lại kính mũ
	[20.0, "ben"],      # máy chạy ngang, áo bay, nắng ngược
	[25.5, "drift"],    # cua tay áo, drift tóe lửa, quay chậm
	[32.0, "bay"],      # lao khỏi mép dốc, bay, đập đất
	[38.5, "dich"],     # về đích
	[43.0, "vong"],     # máy quay vòng quanh, chữ kết
]
const HET := 48.0

const S_DAU := 150.0
const S_KHUC_CUA := 478.0
const S_CUA := 518.0
const S_BAY := 1188.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# khung hình vuông cho LinkedIn
	var co := 1080
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--co="):
			co = int(a.substr(5))
	get_window().size = Vector2i(co, co)
	get_window().always_on_top = true      # cửa sổ bị che/thu nhỏ thì Godot ngừng vẽ -> video đứng hình
	may = Camera3D.new()
	may.near = 0.05
	may.far = 14000.0
	main.add_child(may)
	_tao_chu()
	main.hud.visible = false
	main.quay = true
	main.trang_thai = 2          # DUA
	main.nguoi.tu_lai = true
	main.nguoi.dieu_khien = true
	main.nguoi.giu_yen = false


func _tao_chu() -> void:
	lop = CanvasLayer.new()
	lop.layer = 20
	add_child(lop)
	var font: Font = preload("res://scripts/the_gioi.gd").tao_font()
	l_chu = _nhan(font, 40, 0.72)
	l_tieu_de = _nhan(font, 76, 0.16)
	l_phu = _nhan(font, 26, 0.26)
	man_den = ColorRect.new()
	man_den.color = Color(0, 0, 0, 0)
	man_den.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	man_den.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lop.add_child(man_den)


func _nhan(font: Font, co: int, y: float) -> Label:
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = font
	ls.font_size = co
	ls.font_color = Color(1, 0.97, 0.9)
	ls.outline_size = maxi(4, co / 8)
	ls.outline_color = Color(0, 0, 0, 0.75)
	ls.shadow_size = 6
	ls.shadow_color = Color(0, 0, 0, 0.45)
	ls.shadow_offset = Vector2(0, 3)
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_top = -80
	l.offset_bottom = 80
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	lop.add_child(l)
	return l


# hiện chữ trong khoảng [a, b] (giây video), mờ dần vào/ra
func _chu(l: Label, noi_dung: String, a: float, b: float) -> void:
	if t >= a and t <= b + 0.4:
		l.text = noi_dung
		l.modulate.a = clampf((t - a) / 0.35, 0.0, 1.0) * clampf((b + 0.4 - t) / 0.4, 0.0, 1.0)


# ------------------------------------------------------------ dàn dựng
func _dich_chuyen(s: float, v0: float) -> void:
	var n = main.nguoi
	n.hoi_sinh(s, v0)
	n.tu_lai = true
	n.dieu_khien = true
	n.giu_yen = false
	n.tu_phanh = false
	n.ep_lai = 0.0
	n.ep_truot = false
	main.trang_thai = 2
	main.da_qua = 0
	for d in main.diem_kt:
		if s > float(d):
			main.da_qua += 1
	main.s_hoi_sinh = s
	main.cam.dat_lai()
	_da_te = false
	_bay_tu = -1.0


func _bat_dau_canh(ten: String) -> void:
	_t_canh = 0.0
	_tg_canh = 0.0
	Engine.time_scale = 1.0
	var n = main.nguoi
	match ten:
		"thap":
			_dich_chuyen(S_DAU - 36.0, 13.0)     # (đi trước 3 s khởi động)
			var sc := S_DAU + 30.0
			_co_dinh = main.duong.vi_tri(sc) + main.duong.ben_phai(sc) * 1.7 + Vector3.UP * 0.22
			may.fov = 50.0
			may.current = true
			_nhin = n.global_position + Vector3.UP * 0.6
		"drone":
			may.fov = 58.0
			may.current = true
			_vt_may = n.global_position - n.huong_di * 30.0 + Vector3.UP * 30.0
		"bam":
			main.cam.dat_lai()
			main.cam.current = true
		"truoc", "ben":
			may.fov = 56.0
			may.current = true
			_vt_may = _muc_tieu_may(ten)
			_nhin = n.global_position + Vector3.UP * 0.9
		"drift":
			_dich_chuyen(S_KHUC_CUA, 15.5)
			var k: float = main.duong.do_cong(S_CUA)
			var ngoai: Vector3 = main.duong.ben_phai(S_CUA) * (1.0 if k > 0.0 else -1.0)
			_co_dinh = _tren_dat(main.duong.vi_tri(S_CUA) + ngoai * 6.5, 1.5)
			may.fov = 52.0
			may.current = true
			_nhin = n.global_position + Vector3.UP * 0.6
		"bay":
			_dich_chuyen(S_BAY, 14.0)
			may.fov = 60.0
			may.current = true
			_vt_may = _muc_tieu_may("bay")
			_nhin = n.global_position + Vector3.UP * 0.8
		"dich":
			_dich_chuyen(main.duong.s_dich - 72.0, 15.0)
			main.cam.current = true
		"vong":
			may.fov = 50.0
			may.current = true
			_nhin = n.global_position + Vector3.UP * 0.9


func _muc_tieu_may(ten: String) -> Vector3:
	var n = main.nguoi
	var g: Vector3 = n.global_position
	var h: Vector3 = main.duong.huong(n.s)          # theo hướng ĐƯỜNG (mượt hơn hướng ván khi vào cua)
	h.y = 0.0
	h = h.normalized()
	var p := h.cross(Vector3.UP).normalized()       # bên phải người trượt
	match ten:
		"truoc":
			return _tren_dat(g + h * 4.6 + p * 0.9 + Vector3.UP * 1.45, 0.8)
		"ben":
			return _tren_dat(g + p * 2.8 - h * 0.4 + Vector3.UP * 0.85, 0.5)
		"bay":
			return _tren_dat(g - h * 7.5 + p * 3.0 + Vector3.UP * 3.2, 1.5)
	return g


# Trộn tiếng theo khoảng cách máy quay -> người trượt:
#  gần (<2,5 m) nghe rõ ván lăn; lướt qua thì to dần rồi nhỏ dần; xa (>12 m) im lặng.
#  Phanh tay / drift được đẩy to hơn để làm điểm nhấn. Gió chỉ nhẹ khi máy bám sau lưng.
var _gan_muot := 0.0


func _tron_tieng(ten: String) -> void:
	var am = main.am
	var cam_hien: Camera3D = get_viewport().get_camera_3d()
	var d: float = cam_hien.global_position.distance_to(main.nguoi.global_position + Vector3.UP * 0.5)
	var gan := clampf(1.0 - (d - 2.5) / 9.5, 0.0, 1.0)      # nghe được trong ~12 m
	gan = gan * gan * (3.0 - 2.0 * gan)
	_gan_muot = lerpf(_gan_muot, gan, 0.25)          # tránh nhảy tiếng khi đổi cảnh
	var bam_sau := ten == "bam" or ten == "dich"
	var tat := 1.0 - man_den.color.a                # tắt dần cùng màn đen cuối
	if ten == "bay":
		tat = 0.0                                   # cảnh máy xa lao khỏi mép dốc: im lặng
	am.he_xe = _gan_muot * tat
	am.he_truot = 1.8 * pow(_gan_muot, 0.7) * tat      # phanh tay: to gấp ~2 khi ở gần, xa thì tắt
	am.he_gio = (0.3 if bam_sau else 0.12 * _gan_muot) * tat
	am.he_bao = 0.0


# đẩy máy quay lên trên mặt đất (không bao giờ lọt dưới sườn núi)
func _tren_dat(p: Vector3, cach: float) -> Vector3:
	var d: float = main.duong.do_cao_dat(p.x, p.z)
	var su: Vector2 = main.duong.toa_do(p, main.duong.tim_gan(p, main.nguoi.chi_so, 60))
	if absf(su.y) < 4.5:
		d = maxf(d, main.duong.vi_tri(su.x).y)
	p.y = maxf(p.y, d + cach)
	return p


func _process(delta: float) -> void:
	var dt_video := delta / maxf(Engine.time_scale, 0.01)
	t += dt_video
	_t_canh += dt_video
	_tg_canh += delta
	while canh + 1 < CANH.size() and t >= float(CANH[canh + 1][0]):
		canh += 1
		_bat_dau_canh(CANH[canh][1])
	if canh < 0:
		return
	var ten: String = CANH[canh][1]
	var n = main.nguoi
	var g: Vector3 = n.global_position
	var mem := 1.0 - exp(-6.0 * dt_video)
	var nhoe := 1.0                                # hiệu ứng tốc độ chỉ hợp với camera bám
	for l in [l_chu, l_tieu_de, l_phu]:
		l.modulate.a = 0.0

	match ten:
		"thap":
			nhoe = 0.0
			may.global_position = _co_dinh
			_nhin = _nhin.lerp(g + Vector3.UP * 0.6, 1.0 - exp(-10.0 * dt_video))
			may.look_at(_nhin, Vector3.UP)
		"drone":
			nhoe = 0.0
			var k := smoothstep(0.0, 5.4, _t_canh)
			var h: Vector3 = n.huong_di
			h.y = 0.0
			h = h.normalized()
			var cao := lerpf(30.0, 2.3, k)
			var sau := lerpf(30.0, 5.0, k)
			var muc := g - h * sau + Vector3.UP * cao
			_vt_may = _vt_may.lerp(muc, 1.0 - exp(-3.0 * dt_video))
			may.global_position = _vt_may
			may.look_at(g + h * lerpf(10.0, 3.0, k) + Vector3.UP * 0.6, Vector3.UP)
		"truoc", "ben":
			nhoe = 0.25
			# bám đúng vị trí (làm mượt kiểu lerp sẽ trễ ~2,5 m -> người lao sát vào máy)
			_vt_may = _muc_tieu_may(ten)
			may.global_position = _vt_may
			_nhin = _nhin.lerp(g + Vector3.UP * 0.9 + (n.huong_di * 1.2 if ten == "ben" else Vector3.ZERO), mem)
			may.look_at(_nhin, Vector3.UP)
		"drift":
			nhoe = 0.0
			may.global_position = _co_dinh
			_nhin = _nhin.lerp(g + Vector3.UP * 0.6, 1.0 - exp(-8.0 * dt_video))
			may.look_at(_nhin, Vector3.UP)
			# quay chậm đoạn tóe lửa giữa cua
			var cham: bool = n.truot > 0.5 and _t_canh > 1.0
			Engine.time_scale = move_toward(Engine.time_scale, 0.45 if cham else 1.0, dt_video * 2.0)
		"bay":
			nhoe = 0.0
			# đánh lái ra mép dốc
			n.ep_lai = 1.0 if (_tg_canh > 0.5 and _tg_canh < 1.5 and n.trang_thai == 0) else 0.0
			if n.tren_khong and _bay_tu < 0.0:
				_bay_tu = t
			if n.trang_thai == 1 and not _da_te:
				_da_te = true
			if not _da_te:
				_vt_may = _vt_may.lerp(_muc_tieu_may("bay"), 1.0 - exp(-4.0 * dt_video))
			may.global_position = _vt_may
			_nhin = _nhin.lerp(g + Vector3.UP * 0.8, 1.0 - exp(-7.0 * dt_video))
			may.look_at(_nhin, Vector3.UP)
			Engine.time_scale = move_toward(Engine.time_scale, 0.5 if (n.tren_khong or (_da_te and t - _bay_tu < 5.0)) else 1.0, dt_video * 3.0)
			if _bay_tu > 0.0:
				_chu(l_chu, "Real physics.", _bay_tu + 0.2, _bay_tu + 2.0)
				if _da_te:
					_chu(l_chu, "Gravity always wins.", _bay_tu + 2.6, CANH[canh + 1][0] - 0.3)
		"vong":
			nhoe = 0.0
			var goc_quay := _t_canh * 0.32 + 0.9
			var tam := g + Vector3.UP * 0.9
			var r := lerpf(5.5, 4.0, smoothstep(0.0, 4.0, _t_canh))
			may.global_position = _tren_dat(tam + Vector3(cos(goc_quay), 0.0, sin(goc_quay)) * r + Vector3.UP * 0.4, 0.6)
			may.look_at(g + Vector3.UP * 1.55, Vector3.UP)      # người ở nửa dưới khung, chữ ở trên

	# chữ lên hình
	_chu(l_chu, "I've never built a game.", 0.5, 4.2)
	_chu(l_chu, "So I made one — with AI.", 5.3, 9.6)
	_chu(l_tieu_de, "WIND PASS", 43.8, HET)
	_chu(l_phu, "Built with Blender · Godot · Claude", 44.6, HET)
	man_den.color.a = clampf((t - (HET - 1.2)) / 1.0, 0.0, 1.0)

	_tron_tieng(ten)
	main.fx.set_shader_parameter("do_nhoe", main.fx.get_shader_parameter("do_nhoe") * nhoe)
	main.fx.set_shader_parameter("vet_gio", main.fx.get_shader_parameter("vet_gio") * nhoe)

	if t >= HET:
		Engine.time_scale = 1.0
		print("[QUAY] xong, %.1f s video" % t)
		get_tree().quit()
