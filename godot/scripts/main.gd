# Điều phối cả game: menu -> đếm ngược -> đua (giờ, điểm kiểm tra, té & hồi sinh) -> về đích.
# Tham số chạy thử (sau dấu --):  --tu-dong   --chup=duong/anh  --chup-luc=5,20   --thoat-sau=giay
extends Node3D

const Duong = preload("res://scripts/duong.gd")
const TheGioi = preload("res://scripts/the_gioi.gd")
const NguoiChoi = preload("res://scripts/nguoi_choi.gd")
const CameraBam = preload("res://scripts/camera_bam.gd")
const Hud = preload("res://scripts/hud.gd")
const AmThanh = preload("res://scripts/am_thanh.gd")
const DaoDien = preload("res://scripts/dao_dien.gd")
const SH_TOC_DO = preload("res://shaders/hieu_ung_toc_do.gdshader")

enum { MENU, DEM_NGUOC, DUA, VE_DICH, TAM_DUNG }
const FILE_KY_LUC := "user://ky_luc.cfg"
const KHOA_KY_LUC := "suon_45_v4"     # đổi tên khi đổi đường -> kỷ lục tính lại

var trang_thai := MENU
var duong
var the_gioi
var nguoi
var cam
var hud
var am
var fx: ShaderMaterial
var _rect_fx: ColorRect
var _fx_bat := true

var thoi_gian := 0.0
var dem := 0.0
var diem_kt: Array = []
var da_qua := 0
var s_hoi_sinh := 0.0
var S_XUAT_PHAT := 0.0
var ky_luc := -1.0
var so_lan_te := 0
var _t := 0.0
var _t_sau_dich := 0.0
var quay := false          # đang quay video (--quay): đạo diễn điều khiển

# chạy thử
var tu_dong := false
var chup := ""
var chup_luc: Array = []
var thoat_sau := -1.0
var ep_truot_luc := -1.0
var ep_dam_luc := -1.0
var ep_vach_luc := -1.0
var ep_thoi_gian := 4.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tao_phim()
	_doc_tham_so()

	duong = Duong.new()
	duong.nap("res://assets/duong_tam.json")

	the_gioi = TheGioi.new()
	the_gioi.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(the_gioi)
	the_gioi.dung(duong)
	S_XUAT_PHAT = duong.s_xuat_phat
	s_hoi_sinh = S_XUAT_PHAT
	var chang: float = duong.s_dich - duong.s_xuat_phat
	diem_kt = []
	for i in range(1, 7):
		diem_kt.append(S_XUAT_PHAT + chang * i / 7.0)
	the_gioi.tao_cong(duong, S_XUAT_PHAT + 14.0, "START", Color(0.15, 0.45, 0.85))
	for i in diem_kt.size():
		the_gioi.tao_cong(duong, diem_kt[i], "CHECKPOINT %d" % (i + 1), Color(0.95, 0.5, 0.1))
	the_gioi.tao_cong(duong, duong.s_dich, "FINISH", Color(0.85, 0.12, 0.12))

	nguoi = NguoiChoi.new()
	nguoi.duong = duong
	nguoi.the_gioi = the_gioi
	nguoi.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(nguoi)
	nguoi.te_nga.connect(_khi_te)

	cam = CameraBam.new()
	cam.muc_tieu = nguoi
	cam.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(cam)
	cam.current = true
	cam.nhin_ben = "--cam-ben" in OS.get_cmdline_user_args()
	cam.nhin_tren_cao = "--cam-tren" in OS.get_cmdline_user_args() or "--cam-xa" in OS.get_cmdline_user_args()
	if "--cam-xa" in OS.get_cmdline_user_args():
		cam.do_cao_nhin = 12.0

	var lop := CanvasLayer.new()
	lop.layer = 1
	add_child(lop)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx = ShaderMaterial.new()
	fx.shader = SH_TOC_DO
	rect.material = fx
	lop.add_child(rect)
	_rect_fx = rect
	_fx_bat = TheGioi.tham_so("fx", 1.0) > 0.5

	hud = Hud.new()
	add_child(hud)
	am = AmThanh.new()
	add_child(am)

	_nap_ky_luc()
	nguoi.hoi_sinh(S_XUAT_PHAT)
	if "--quay" in OS.get_cmdline_user_args():
		var dd = DaoDien.new()
		dd.main = self
		add_child(dd)
	elif tu_dong:
		nguoi.tu_lai = true
		_bat_dau()
		dem = 0.5
	else:
		_ve_menu()


# ------------------------------------------------------------------ phím
func _them(ten: String, phim: Array, nut_tay_cam: Array = [], truc: int = -1, huong_truc: float = 0.0) -> void:
	if not InputMap.has_action(ten):
		InputMap.add_action(ten, 0.2)
	for k in phim:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(ten, e)
	for b in nut_tay_cam:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(ten, j)
	if truc >= 0:
		var m := InputEventJoypadMotion.new()
		m.axis = truc
		m.axis_value = huong_truc
		InputMap.action_add_event(ten, m)


func _tao_phim() -> void:
	_them("trai", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_them("phai", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_them("tuck", [KEY_W, KEY_UP, KEY_SHIFT], [], JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_them("truot", [KEY_SPACE], [JOY_BUTTON_A])
	_them("phanh", [KEY_S, KEY_DOWN], [], JOY_AXIS_TRIGGER_LEFT, 1.0)
	_them("ve_diem", [KEY_R], [JOY_BUTTON_Y])
	_them("xac_nhan", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START])
	_them("tam_dung", [KEY_ESCAPE], [JOY_BUTTON_BACK])
	_them("thoat", [KEY_Q])


func _doc_tham_so() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--tu-dong":
			tu_dong = true
		elif a.begins_with("--chup="):
			chup = a.substr(7)
		elif a.begins_with("--chup-luc="):
			for x in a.substr(11).split(","):
				chup_luc.append(float(x))
		elif a.begins_with("--thoat-sau="):
			thoat_sau = float(a.substr(12))
		elif a.begins_with("--ep-truot="):
			ep_truot_luc = float(a.substr(11))
		elif a.begins_with("--ep-dam="):
			ep_dam_luc = float(a.substr(9))
		elif a.begins_with("--ep-vach="):
			ep_vach_luc = float(a.substr(10))
		elif a.begins_with("--ep-trong="):
			ep_thoi_gian = float(a.substr(11))


# ------------------------------------------------------------------ kỷ lục
func _nap_ky_luc() -> void:
	var cf := ConfigFile.new()
	if cf.load(FILE_KY_LUC) == OK:
		ky_luc = float(cf.get_value("ky_luc", KHOA_KY_LUC, -1.0))


func _luu_ky_luc() -> void:
	var cf := ConfigFile.new()
	cf.load(FILE_KY_LUC)      # giữ kỷ lục của các phiên bản đường cũ
	cf.set_value("ky_luc", KHOA_KY_LUC, ky_luc)
	cf.save(FILE_KY_LUC)


# ------------------------------------------------------------------ luồng game
func _ve_menu() -> void:
	trang_thai = MENU
	get_tree().paused = false
	hud.tam_dung.visible = false
	nguoi.hoi_sinh(S_XUAT_PHAT)
	nguoi.dieu_khien = false
	nguoi.tu_phanh = false
	nguoi.giu_yen = true
	cam.dat_lai()
	hud.hien_menu(ky_luc)
	hud.bao("")


func _bat_dau() -> void:
	trang_thai = DEM_NGUOC
	get_tree().paused = false
	hud.tam_dung.visible = false
	hud.an_menu()
	thoi_gian = 0.0
	da_qua = 0
	so_lan_te = 0
	s_hoi_sinh = S_XUAT_PHAT
	nguoi.hoi_sinh(S_XUAT_PHAT)
	nguoi.dieu_khien = false
	nguoi.tu_phanh = false
	nguoi.giu_yen = true
	cam.dat_lai()
	dem = 3.0
	hud.bao("3", "", 1.0)
	am.phat("bip")


const LOI_TE := {
	"nga_dat": "Slammed into the ground!",
	"mat_thang_bang": "Lost balance on the slope!",
	"dam_cay": "Crashed into a tree!",
	"lac": "Went off course!",
}


func _khi_te(kieu: String) -> void:
	so_lan_te += 1
	am.phat("va_cham")
	if quay:
		return
	hud.bao(LOI_TE.get(kieu, "Wipeout!"), "Back to the last checkpoint…", 2.0)
	print("[TE] %s tại s=%.0f m, u=%.1f, t=%.1f s" % [kieu, nguoi.s, nguoi.u, thoi_gian])
	await get_tree().create_timer(2.2, false).timeout
	if trang_thai == DUA:
		nguoi.hoi_sinh(s_hoi_sinh, 3.0)
		cam.dat_lai()


func _ve_dich() -> void:
	trang_thai = VE_DICH
	nguoi.tu_phanh = true
	am.phat("ve_dich")
	var moi := ky_luc < 0.0 or thoi_gian < ky_luc
	if moi and not tu_dong and not quay:
		ky_luc = thoi_gian
		_luu_ky_luc()
	hud.bao("FINISH!  " + hud.dinh_dang(thoi_gian),
		("NEW BEST TIME!   " if moi else "Best: " + hud.dinh_dang(ky_luc) + "   ") + "Enter: play again · Esc: menu", 999.0)
	print("[DICH] thoi gian %.2f s, so lan te %d" % [thoi_gian, so_lan_te])


func _process(delta: float) -> void:
	_t += delta
	match trang_thai:
		MENU:
			if Input.is_action_just_pressed("xac_nhan") or Input.is_action_just_pressed("truot"):
				_bat_dau()
			elif Input.is_action_just_pressed("thoat"):
				get_tree().quit()
		DEM_NGUOC:
			var truoc := ceili(dem)
			dem -= delta
			var sau := ceili(dem)
			if dem <= 0.0:
				trang_thai = DUA
				nguoi.dieu_khien = true
				nguoi.giu_yen = false
				hud.bao("GO!", "", 0.8)
				am.phat("bip_di")
			elif sau != truoc:
				hud.bao(str(sau), "", 1.0)
				am.phat("bip")
		DUA:
			thoi_gian += delta
			while da_qua < diem_kt.size() and nguoi.s >= float(diem_kt[da_qua]) and nguoi.trang_thai == 0:
				da_qua += 1
				s_hoi_sinh = float(diem_kt[da_qua - 1]) + 2.0
				am.phat("diem_kiem_tra")
				hud.bao("Checkpoint %d / %d" % [da_qua, diem_kt.size()], hud.dinh_dang(thoi_gian), 1.6)
				print("[KT %d] t=%.1f s, v=%.0f km/h" % [da_qua, thoi_gian, nguoi.v * 3.6])
			if nguoi.s >= duong.s_dich:
				_ve_dich()
			elif Input.is_action_just_pressed("ve_diem") and nguoi.trang_thai == 0:
				nguoi.hoi_sinh(s_hoi_sinh, 0.0)
				cam.dat_lai()
			elif Input.is_action_just_pressed("tam_dung"):
				trang_thai = TAM_DUNG
				get_tree().paused = true
				hud.tam_dung.visible = true
		VE_DICH:
			if Input.is_action_just_pressed("xac_nhan"):
				_bat_dau()
			elif Input.is_action_just_pressed("tam_dung"):
				_ve_menu()
		TAM_DUNG:
			if Input.is_action_just_pressed("tam_dung"):
				trang_thai = DUA
				get_tree().paused = false
				hud.tam_dung.visible = false
			elif Input.is_action_just_pressed("xac_nhan"):
				_bat_dau()
			elif Input.is_action_just_pressed("thoat"):
				get_tree().quit()

	var tam_dung := trang_thai == TAM_DUNG
	hud.cap_nhat(delta, thoi_gian, ky_luc, nguoi.v, da_qua, diem_kt.size())
	if trang_thai == DUA and thoi_gian > 9.0:
		hud.l_huong_dan.visible = false
	am.cap_nhat(nguoi, tam_dung)

	# Hiệu ứng tốc độ (nhòe rìa + vệt gió)
	var v: float = nguoi.v
	var cay: float = duong.mat_do(nguoi.s)
	var nhoe := smoothstep(7.0, 24.0, v) * (1.0 + 0.4 * cay + 0.3 * float(nguoi.truot))
	fx.set_shader_parameter("do_nhoe", nhoe)
	fx.set_shader_parameter("vet_gio", smoothstep(11.0, 24.0, v))
	# Đứng yên / đi chậm thì không cần hiệu ứng (đỡ phải chép cả màn hình mỗi khung)
	_rect_fx.visible = v > 7.0 and _fx_bat
	fx.set_shader_parameter("thoi_gian", _t)

	_chay_thu()


func _chay_thu() -> void:
	if not chup.is_empty() and trang_thai == MENU and _t > 3.0:
		set_process(false)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(chup + "_menu.png")
		get_tree().quit()
		return
	if tu_dong and trang_thai == DUA:
		nguoi.ep_truot = ep_truot_luc > 0.0 and thoi_gian > ep_truot_luc and thoi_gian < ep_truot_luc + 2.5
		var dam := ep_dam_luc > 0.0 and thoi_gian > ep_dam_luc and thoi_gian < ep_dam_luc + ep_thoi_gian
		var vach := ep_vach_luc > 0.0 and thoi_gian > ep_vach_luc and thoi_gian < ep_vach_luc + ep_thoi_gian
		nguoi.ep_lai = 0.0
		if nguoi.trang_thai == 0:
			if dam:
				nguoi.ep_lai = 1.0
			elif vach:
				nguoi.ep_lai = -1.0
	if tu_dong and trang_thai == VE_DICH and chup_luc.is_empty():
		# chờ người trượt phanh dừng hẳn sau vạch đích rồi mới thoát
		_t_sau_dich += get_process_delta_time()
		if nguoi.v < 0.2 or _t_sau_dich > 20.0:
			print("[DUNG] sau %.1f s, cách vạch đích %.0f m, lệch tim đường %.1f m, té=%d, đường còn %.0f m" % [_t_sau_dich, nguoi.s - duong.s_dich, nguoi.u, nguoi.trang_thai, duong.dai - nguoi.s])
			get_tree().quit()
	if not chup.is_empty() and not chup_luc.is_empty() and trang_thai == DUA:
		if thoi_gian >= float(chup_luc[0]):
			var luc := float(chup_luc.pop_front())
			await RenderingServer.frame_post_draw
			var anh := get_viewport().get_texture().get_image()
			var duong_anh := "%s_%03d.png" % [chup, int(luc)]
			anh.save_png(duong_anh)
			print("[CHUP] ", duong_anh)
			if chup_luc.is_empty():
				get_tree().quit()
	if thoat_sau > 0.0 and thoi_gian >= thoat_sau:
		print("[THOAT] t=%.1f s=%.0f/%.0f v=%.0f km/h u=%.2f psi=%.2f tt=%d bay=%s" % [thoi_gian, nguoi.s, duong.dai, nguoi.v * 3.6, nguoi.u, nguoi.psi, nguoi.trang_thai, nguoi.tren_khong])
		get_tree().quit()
