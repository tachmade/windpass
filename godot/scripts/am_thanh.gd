# Âm thanh: gió rít to dần theo tốc độ, bánh xe lăn trên nhựa, tiếng trượt khi chống tay,
# sột soạt khi ra cỏ, và các tiếng ngắn (té, bíp, điểm kiểm tra, về đích).
extends Node

var gio: AudioStreamPlayer
var banh: AudioStreamPlayer
var truot: AudioStreamPlayer
var co: AudioStreamPlayer
var _ngan := {}
# Hệ số trộn tiếng (đạo diễn quay video chỉnh theo khoảng cách máy quay; chơi bình thường = 1)
var he_gio := 1.0
var he_xe := 1.0          # bánh xe, cỏ, va chạm
var he_truot := 1.0       # phanh tay / drift
var he_bao := 1.0         # bíp, điểm kiểm tra, về đích


func _tao(ten: String, lap: bool) -> AudioStreamPlayer:
	var st: AudioStreamWAV = load("res://assets/am_thanh/%s.wav" % ten)
	if lap:
		st = st.duplicate()
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = st
	add_child(p)
	return p


func _ready() -> void:
	gio = _tao("gio", true)
	banh = _tao("banh_xe", true)
	truot = _tao("truot", true)
	co = _tao("co", true)
	for p in [gio, banh, truot, co]:
		p.volume_db = -80.0
		p.play()
	for ten in ["va_cham", "bip", "bip_di", "diem_kiem_tra", "ve_dich"]:
		_ngan[ten] = _tao(ten, false)


func phat(ten: String) -> void:
	if _ngan.has(ten):
		var p: AudioStreamPlayer = _ngan[ten]
		var k := he_xe if ten == "va_cham" else he_bao
		if k <= 0.001:
			return
		p.volume_db = _db(k)
		p.play()


func _db(x: float) -> float:
	return linear_to_db(maxf(x, 0.0001))


func cap_nhat(nguoi, tam_dung: bool) -> void:
	if tam_dung:
		for p in [gio, banh, truot, co]:
			p.volume_db = -80.0
		return
	var v: float = nguoi.v
	var sn := clampf(v / 22.0, 0.0, 1.3)
	var cay: float = nguoi.duong.mat_do(nguoi.s)
	var tr: float = nguoi.truot
	var tc: float = nguoi.tren_co
	var dang_chay: float = 1.0 if nguoi.trang_thai == 0 else 0.3
	gio.volume_db = _db((0.04 + 0.95 * sn * sn) * (1.0 + 0.35 * cay) * he_gio)
	gio.pitch_scale = 0.75 + 0.55 * sn
	banh.volume_db = _db(clampf(v / 6.0, 0.0, 1.0) * (0.65 - 0.5 * tr) * (1.0 - tc) * dang_chay * he_xe)
	banh.pitch_scale = 0.6 + 0.75 * sn
	truot.volume_db = _db(tr * clampf(v / 5.0, 0.0, 1.0) * 0.9 * dang_chay * he_truot)
	truot.pitch_scale = 0.85 + 0.35 * sn
	co.volume_db = _db(tc * clampf(v / 4.0, 0.0, 1.0) * 0.8 * he_xe)
