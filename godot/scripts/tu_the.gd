# Trộn các tư thế làm trong Blender (mỗi Action = 1 tư thế tĩnh) theo thao tác.
# Ví dụ: đang tuck 70% + ôm cua phải 40% -> xương được nội suy mượt giữa các tư thế.
extends RefCounted

const THU_TU := ["Tuck", "DungThang", "CarveTrai", "CarvePhai", "ChongTay", "Te"]

var skel: Skeleton3D
var tu_the := {}          # tên -> {"rot": Array[Quaternion], "pos": Array[Vector3]}
var so_xuong := 0
var _rot: Array = []
var _pos: Array = []


static func tim_nut(goc: Node, lop: String) -> Node:
	if goc.is_class(lop):
		return goc
	for c in goc.get_children():
		var r := tim_nut(c, lop)
		if r:
			return r
	return null


func khoi_tao(goc: Node) -> bool:
	skel = tim_nut(goc, "Skeleton3D") as Skeleton3D
	var ap := tim_nut(goc, "AnimationPlayer") as AnimationPlayer
	if skel == null or ap == null:
		push_error("Không thấy Skeleton3D / AnimationPlayer trong nhân vật")
		return false
	so_xuong = skel.get_bone_count()
	for ten in ap.get_animation_list():
		var anim := ap.get_animation(ten)
		var rot: Array = []
		var pos: Array = []
		for b in so_xuong:
			var nghi := skel.get_bone_rest(b)
			rot.append(nghi.basis.get_rotation_quaternion())
			pos.append(nghi.origin)
		for t in anim.get_track_count():
			var duong := anim.track_get_path(t)
			var b := skel.find_bone(duong.get_concatenated_subnames())
			if b < 0:
				continue
			match anim.track_get_type(t):
				Animation.TYPE_ROTATION_3D:
					rot[b] = anim.rotation_track_interpolate(t, 0.0)
				Animation.TYPE_POSITION_3D:
					pos[b] = anim.position_track_interpolate(t, 0.0)
		var ten_ngan := String(ten).get_file()
		tu_the[ten_ngan] = {"rot": rot, "pos": pos}
	ap.stop()
	if not tu_the.has("BinhThuong"):
		push_error("Thiếu tư thế BinhThuong")
		return false
	return true


func ap_dung(trong_so: Dictionary) -> void:
	var goc: Dictionary = tu_the["BinhThuong"]
	_rot = (goc["rot"] as Array).duplicate()
	_pos = (goc["pos"] as Array).duplicate()
	for ten in THU_TU:
		var a: float = trong_so.get(ten, 0.0)
		if a <= 0.001 or not tu_the.has(ten):
			continue
		var p: Dictionary = tu_the[ten]
		var pr: Array = p["rot"]
		var pp: Array = p["pos"]
		for b in so_xuong:
			_rot[b] = (_rot[b] as Quaternion).slerp(pr[b], a)
			_pos[b] = (_pos[b] as Vector3).lerp(pp[b], a)
	for b in so_xuong:
		skel.set_bone_pose_rotation(b, _rot[b])
		skel.set_bone_pose_position(b, _pos[b])


func vi_tri_xuong(ten: String) -> Vector3:
	var b := skel.find_bone(ten)
	if b < 0:
		return skel.global_position
	return skel.global_transform * skel.get_bone_global_pose(b).origin
