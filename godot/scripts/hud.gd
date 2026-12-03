# Giao diện: đồng hồ, tốc độ, điểm kiểm tra, thông báo giữa màn hình, menu, tạm dừng.
extends CanvasLayer

var font: Font
var goc: Control
var l_gio: Label
var l_ky_luc: Label
var l_diem: Label
var l_toc_do: Label
var l_kmh: Label
var l_bao: Label
var l_phu: Label
var l_huong_dan: Label
var menu: PanelContainer
var l_menu_ky_luc: Label
var tam_dung: PanelContainer
var _bao_con := 0.0

const HUONG_DAN := "A / D  or  Left / Right   lean into turns\nW / Up / Shift   tuck (crouch to go faster)\nSpace   hand down: straight = HAND BRAKE, while turning = DRIFT\nS / Down   stand up to slow down\nR   back to checkpoint      Esc   pause"


func _ls(co: int, mau: Color = Color.WHITE) -> LabelSettings:
	var s := LabelSettings.new()
	s.font = font
	s.font_size = co
	s.font_color = mau
	s.outline_size = maxi(4, co / 7)
	s.outline_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 2
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_offset = Vector2(2, 2)
	return s


func _nhan(cha: Control, co: int, preset: int, canh: int = HORIZONTAL_ALIGNMENT_CENTER, mau: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.label_settings = _ls(co, mau)
	l.horizontal_alignment = canh
	l.set_anchors_and_offsets_preset(preset)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cha.add_child(l)
	return l


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = preload("res://scripts/the_gioi.gd").tao_font()
	goc = Control.new()
	goc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	goc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(goc)

	l_gio = _nhan(goc, 46, Control.PRESET_CENTER_TOP)
	l_gio.offset_top = 14
	l_gio.offset_left = -200
	l_gio.offset_right = 200
	l_ky_luc = _nhan(goc, 20, Control.PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER, Color(1, 0.9, 0.6))
	l_ky_luc.offset_top = 72
	l_ky_luc.offset_left = -200
	l_ky_luc.offset_right = 200
	l_diem = _nhan(goc, 22, Control.PRESET_TOP_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	l_diem.offset_left = -360
	l_diem.offset_right = -24
	l_diem.offset_top = 20

	l_toc_do = _nhan(goc, 84, Control.PRESET_BOTTOM_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	l_toc_do.offset_left = -300
	l_toc_do.offset_right = -110
	l_toc_do.offset_top = -130
	l_toc_do.offset_bottom = -20
	l_kmh = _nhan(goc, 26, Control.PRESET_BOTTOM_RIGHT, HORIZONTAL_ALIGNMENT_LEFT)
	l_kmh.text = "km/h"
	l_kmh.offset_left = -102
	l_kmh.offset_right = -10
	l_kmh.offset_top = -62
	l_kmh.offset_bottom = -26

	l_bao = _nhan(goc, 64, Control.PRESET_CENTER)
	l_bao.offset_left = -600
	l_bao.offset_right = 600
	l_bao.offset_top = -170
	l_bao.offset_bottom = -90
	l_phu = _nhan(goc, 26, Control.PRESET_CENTER)
	l_phu.offset_left = -600
	l_phu.offset_right = 600
	l_phu.offset_top = -86
	l_phu.offset_bottom = -46

	l_huong_dan = _nhan(goc, 17, Control.PRESET_BOTTOM_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	l_huong_dan.text = HUONG_DAN
	l_huong_dan.offset_left = 22
	l_huong_dan.offset_right = 640
	l_huong_dan.offset_top = -150
	l_huong_dan.offset_bottom = -18

	menu = _bang()
	var v: VBoxContainer = menu.get_child(0)
	_dong(v, "WIND PASS", 84, Color(1.0, 0.92, 0.7))
	_dong(v, "Longboard down the mountain pass", 26, Color(0.9, 0.95, 1.0))
	_dong(v, " ", 12)
	_dong(v, "Press  Enter  to start", 32)
	l_menu_ky_luc = _dong(v, "", 22, Color(1, 0.9, 0.6))
	_dong(v, " ", 8)
	_dong(v, HUONG_DAN, 18, Color(0.92, 0.92, 0.92))

	tam_dung = _bang()
	var v2: VBoxContainer = tam_dung.get_child(0)
	_dong(v2, "PAUSED", 64)
	_dong(v2, "Esc: resume     Enter: restart     Q: quit game", 24)
	tam_dung.visible = false


func _bang() -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.07, 0.10, 0.62)
	st.set_corner_radius_all(18)
	st.content_margin_left = 48
	st.content_margin_right = 48
	st.content_margin_top = 30
	st.content_margin_bottom = 30
	p.add_theme_stylebox_override("panel", st)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	goc.add_child(p)
	return p


func _dong(v: VBoxContainer, chu: String, co: int, mau: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = chu
	l.label_settings = _ls(co, mau)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return l


static func dinh_dang(giay: float) -> String:
	if giay < 0.0:
		return "--:--.--"
	var phut := int(giay / 60.0)
	var con := giay - phut * 60.0
	return "%02d:%05.2f" % [phut, con]


func hien_menu(ky_luc: float) -> void:
	menu.visible = true
	l_menu_ky_luc.text = ("Best time: " + dinh_dang(ky_luc)) if ky_luc > 0.0 else "No best time yet – be the first!"
	l_huong_dan.visible = false
	l_gio.visible = false
	l_ky_luc.visible = false
	l_diem.visible = false


func an_menu() -> void:
	menu.visible = false
	l_huong_dan.visible = true
	l_gio.visible = true
	l_ky_luc.visible = true
	l_diem.visible = true


func bao(chu: String, phu: String = "", giay: float = 1.6) -> void:
	l_bao.text = chu
	l_phu.text = phu
	_bao_con = giay


func cap_nhat(delta: float, thoi_gian: float, ky_luc: float, toc_do: float, da_qua: int, tong: int) -> void:
	l_gio.text = dinh_dang(thoi_gian)
	l_ky_luc.text = ("Best " + dinh_dang(ky_luc)) if ky_luc > 0.0 else ""
	l_diem.text = "Checkpoint %d / %d" % [da_qua, tong]
	l_toc_do.text = str(int(round(toc_do * 3.6)))
	if _bao_con > 0.0:
		_bao_con -= delta
		var a := clampf(_bao_con / 0.4, 0.0, 1.0)
		l_bao.modulate.a = a
		l_phu.modulate.a = a
		if _bao_con <= 0.0:
			l_bao.text = ""
			l_phu.text = ""
