# Đường đèo: đọc tim đường (mỗi ~2 m) từ duong_tam.json do Blender xuất ra.
# Mọi vị trí trên đường được mô tả bằng (s, u):
#   s = quãng đường đã đi dọc tim đường (mét), u = lệch ngang (mét, + là bên phải).
extends RefCounted

var diem := PackedVector3Array()
var tiep := PackedVector3Array()      # hướng đi tại mỗi điểm
var phai := PackedVector3Array()      # hướng sang phải tại mỗi điểm
var quang := PackedFloat32Array()     # quãng đường cộng dồn
var cong := PackedFloat32Array()      # độ cong (+ = cua trái), đơn vị 1/m
var mat_do_cay := PackedFloat32Array()  # 0..1: hàng cây sát đường dày cỡ nào
var dai := 0.0
var nua_be_rong := 3.0
var mep_nen := 4.3         # hết nền đường (nhựa + lề cỏ)
var ben_doc_ds := PackedInt32Array()   # +1 phải là dốc xuống, -1 trái, 0 cua tay áo
var s_xuat_phat := 40.0
var s_dich := 1790.0
# Bản đồ độ cao mặt đất (do Blender xuất): lưới đều, bước 'cao_buoc' mét
var cao := PackedFloat32Array()
var cao_x0 := 0.0
var cao_z0 := 0.0
var cao_buoc := 2.5
var cao_nx := 0
var cao_nz := 0


func nap(duong_dan: String) -> bool:
	var txt := FileAccess.get_file_as_string(duong_dan)
	if txt.is_empty():
		push_error("Không đọc được " + duong_dan)
		return false
	var d: Dictionary = JSON.parse_string(txt)
	for p in d["diem"]:
		diem.append(Vector3(p[0], p[1], p[2]))
	var n := diem.size()
	nua_be_rong = float(d.get("nua_be_rong_duong", 3.0))
	mep_nen = float(d.get("mep_nen", 4.3))
	for v in d.get("ben_doc", []):
		ben_doc_ds.append(int(v))
	if ben_doc_ds.size() < n:
		ben_doc_ds.resize(n)
	s_xuat_phat = float(d.get("s_xuat_phat", 40.0))
	s_dich = float(d.get("s_dich", 1790.0))

	quang.resize(n)
	quang[0] = 0.0
	for i in range(1, n):
		quang[i] = quang[i - 1] + diem[i].distance_to(diem[i - 1])
	dai = quang[n - 1]

	tiep.resize(n)
	phai.resize(n)
	for i in n:
		var t := (diem[mini(i + 1, n - 1)] - diem[maxi(i - 1, 0)]).normalized()
		tiep[i] = t
		phai[i] = t.cross(Vector3.UP).normalized()

	cong.resize(n)
	for i in n:
		var i0 := maxi(i - 3, 0)
		var i1 := mini(i + 3, n - 1)
		var a := Vector2(tiep[i0].x, tiep[i0].z)
		var b := Vector2(tiep[i1].x, tiep[i1].z)
		var ds := maxf(quang[i1] - quang[i0], 0.01)
		cong[i] = -a.angle_to(b) / ds
	mat_do_cay.resize(n)
	var lc: Dictionary = d.get("luoi_cao", {})
	if not lc.is_empty():
		cao_x0 = float(lc["x0"])
		cao_z0 = float(lc["z0"])
		cao_buoc = float(lc["buoc"])
		cao_nx = int(lc["nx"])
		cao_nz = int(lc["nz"])
		cao = FileAccess.get_file_as_bytes(duong_dan.get_base_dir().path_join("do_cao.bin")).to_float32_array()
	return true


# ------------------------------------------------------------ mặt đất
func do_cao_dat(x: float, z: float) -> float:
	if cao.is_empty():
		return -1000.0
	var fx := clampf((x - cao_x0) / cao_buoc, 0.0, cao_nx - 1.001)
	var fz := clampf((z - cao_z0) / cao_buoc, 0.0, cao_nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var a := cao[iz * cao_nx + ix]
	var b := cao[iz * cao_nx + ix + 1]
	var c := cao[(iz + 1) * cao_nx + ix]
	var e := cao[(iz + 1) * cao_nx + ix + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, e, tx), tz)


func phap_tuyen_dat(x: float, z: float) -> Vector3:
	var b := cao_buoc
	var dx := (do_cao_dat(x + b, z) - do_cao_dat(x - b, z)) / (2.0 * b)
	var dz := (do_cao_dat(x, z + b) - do_cao_dat(x, z - b)) / (2.0 * b)
	return Vector3(-dx, 1.0, -dz).normalized()


func trong_ban_do(x: float, z: float) -> bool:
	return x > cao_x0 and z > cao_z0 and x < cao_x0 + (cao_nx - 1) * cao_buoc and z < cao_z0 + (cao_nz - 1) * cao_buoc


# ------------------------------------------------------------ vị trí so với đường
func tim_gan(p: Vector3, goi_y: int, rong: int = 40) -> int:
	# Tìm điểm tim đường gần nhất quanh chỉ số gợi ý (đi liên tục, không nhảy sang khúc khác)
	var best := clampi(goi_y, 0, diem.size() - 1)
	var bd := INF
	for i in range(maxi(0, goi_y - rong), mini(diem.size(), goi_y + rong + 1)):
		var q := diem[i]
		var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z)
		if d < bd:
			bd = d
			best = i
	return best


func toa_do(p: Vector3, i: int) -> Vector2:
	# (s, u) của điểm p so với đường, dựa trên điểm tim gần nhất i
	var q := diem[i]
	var t := Vector3(tiep[i].x, 0.0, tiep[i].z).normalized()
	var d := Vector3(p.x - q.x, 0.0, p.z - q.z)
	return Vector2(quang[i] + d.dot(t), d.dot(phai[i]))


func _chi_so(s: float) -> int:
	s = clampf(s, 0.0, dai)
	var lo := 0
	var hi := quang.size() - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if quang[mid] <= s:
			lo = mid
		else:
			hi = mid
	return lo


func _ti_le(i: int, s: float) -> float:
	var l := quang[i + 1] - quang[i]
	return clampf((s - quang[i]) / maxf(l, 0.001), 0.0, 1.0)


func vi_tri(s: float) -> Vector3:
	var i := _chi_so(s)
	return diem[i].lerp(diem[i + 1], _ti_le(i, s))


func huong(s: float) -> Vector3:
	var i := _chi_so(s)
	return tiep[i].lerp(tiep[i + 1], _ti_le(i, s)).normalized()


func ben_phai(s: float) -> Vector3:
	var i := _chi_so(s)
	return phai[i].lerp(phai[i + 1], _ti_le(i, s)).normalized()


func do_cong(s: float) -> float:
	var i := _chi_so(s)
	return lerpf(cong[i], cong[i + 1], _ti_le(i, s))


func do_doc(s: float) -> float:
	# > 0 là đang xuống dốc
	var i := _chi_so(s)
	var l := maxf(quang[i + 1] - quang[i], 0.001)
	return (diem[i].y - diem[i + 1].y) / l


func ben_doc(s: float) -> int:
	return ben_doc_ds[_chi_so(s)]


func mat_do(s: float) -> float:
	var i := _chi_so(s)
	return lerpf(mat_do_cay[i], mat_do_cay[i + 1], _ti_le(i, s))


func diem_gan_nhat(p: Vector3) -> int:
	var best := 0
	var bd := INF
	for i in diem.size():
		var d := diem[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best
