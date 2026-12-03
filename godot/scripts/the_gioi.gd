# Dựng thế giới: sườn núi từ Blender, mặt đường + mép sỏi (dựng tại đây từ tim đường),
# bầu trời, nắng chiều, sương thung lũng, cây/bụi/đá (MultiMesh theo ô), cỏ bụi ven đường, cổng.
extends Node3D

const BAN_DO := preload("res://assets/ban_do.glb")
const CAY := preload("res://assets/cay.glb")
const SH_DUONG := preload("res://shaders/mat_duong.gdshader")
const SH_SOI := preload("res://shaders/soi.gdshader")
const SH_NUI := preload("res://shaders/da_nui.gdshader")
const SH_CAY := preload("res://shaders/cay.gdshader")
const SH_LA := preload("res://shaders/la_cay.gdshader")
const SH_CO := preload("res://shaders/co_bui.gdshader")
const SH_TROI := preload("res://shaders/bau_troi.gdshader")

var mat_troi: DirectionalLight3D
var font: Font


# Bản web: đọc tham số thử nghiệm trên địa chỉ trang, ví dụ ?bong=0&gan=80&scale=0.6
static func tham_so(ten: String, mac_dinh: float) -> float:
	if not OS.has_feature("web"):
		return mac_dinh
	var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s')" % ten)
	if q == null or str(q) == "":
		return mac_dinh
	return float(str(q))


func dung(duong) -> void:
	font = tao_font()
	_moi_truong()
	_ban_do()
	_mat_duong(duong)
	_co_ven_duong(duong)
	_trong_cay(duong)


static func tao_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Segoe UI", "Arial", "Tahoma", "Noto Sans"])
	f.font_weight = 700
	return f


func _moi_truong() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = SH_TROI
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# --- Hoàng hôn: nắng cam thấp, bóng đổ dài, sương ấm phát sáng về phía mặt trời ---
	env.ambient_light_energy = 0.6
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_color = Color(0.55, 0.45, 0.62)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.58, 0.50)
	env.fog_density = 0.0003
	env.fog_sun_scatter = 0.4
	env.fog_aerial_perspective = 0.3
	env.fog_sky_affect = 0.0
	env.ssao_enabled = not WEB
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.4
	if WEB:
		env.glow_enabled = false     # trình duyệt: bỏ hiệu ứng hậu kỳ nặng
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.08
	if tham_so("troi", 1.0) < 0.5:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.9, 0.6, 0.5)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	if tham_so("suong", 1.0) < 0.5:
		env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	mat_troi = DirectionalLight3D.new()
	mat_troi.light_color = Color(1.0, 0.60, 0.32)
	mat_troi.light_energy = 1.9
	mat_troi.shadow_enabled = true
	mat_troi.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	mat_troi.directional_shadow_max_distance = 200.0
	mat_troi.shadow_blur = 1.4
	if WEB:
		mat_troi.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		mat_troi.directional_shadow_max_distance = tham_so("bong_xa", 90.0)
		mat_troi.shadow_enabled = tham_so("bong", 1.0) > 0.5
		get_viewport().scaling_3d_scale = tham_so("scale", 1.0)
	# Mặt trời thấp (~9°) về phía xuôi dốc: chạy xuống là lao vào nắng, cây đổ bóng dài ngang đường
	var huong_sang := -Vector3(0.85, 0.16, 0.45).normalized()
	mat_troi.basis = Basis.looking_at(huong_sang, Vector3.UP)
	add_child(mat_troi)


func _ban_do() -> void:
	var bd := BAN_DO.instantiate()
	add_child(bd)
	var m_nui := ShaderMaterial.new()
	m_nui.shader = SH_NUI
	var m_xa := StandardMaterial3D.new()
	m_xa.albedo_color = Color(0.16, 0.26, 0.14)
	m_xa.roughness = 1.0
	for mi in bd.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if OS.get_cmdline_user_args().has("--in-ban-do"):
			print("[BANDO] ", m.name, " aabb=", m.get_aabb(), " xform=", m.global_transform.origin, " mat=", m.mesh.surface_get_material(0))
		if OS.get_cmdline_user_args().has("--khong-ghi-de"):
			continue
		match String(m.name):
			"DiaHinh":
				m.material_override = m_nui
			"NuiXa":
				m.material_override = m_xa
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------ mặt đường
func _mat_duong(duong) -> void:
	# Mặt cắt ngang (u, độ cao, bề mặt): rãnh trái | nhựa 6 m | lề sỏi phải
	var cat_nhua := [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0]
	var cat_ranh := [[-3.45, -0.07], [-3.0, -0.02]]
	var cat_le := [[3.0, -0.02], [3.45, -0.07]]
	var cat_co := [[-5.4, -0.9], [-4.35, -0.15], [-3.9, -0.11], [-3.4, -0.07], [3.4, -0.07], [3.9, -0.11], [4.35, -0.15], [5.4, -0.9]]
	var st_co := SurfaceTool.new()
	st_co.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_nhua := SurfaceTool.new()
	var st_soi := SurfaceTool.new()
	st_nhua.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_soi.begin(Mesh.PRIMITIVE_TRIANGLES)
	var diem: PackedVector3Array = duong.diem
	var phai: PackedVector3Array = duong.phai
	var quang: PackedFloat32Array = duong.quang
	var n := diem.size()
	for i in n:
		var p := diem[i]
		var r := phai[i]
		for u in cat_nhua:
			st_nhua.set_uv(Vector2((u + 3.0) / 6.0, quang[i]))
			st_nhua.set_normal(Vector3.UP)
			st_nhua.add_vertex(p + r * u + Vector3.UP * 0.02)
		for c in cat_ranh + cat_le:
			st_soi.set_uv(Vector2(c[0], quang[i]))
			st_soi.set_normal(Vector3.UP)
			st_soi.add_vertex(p + r * c[0] + Vector3.UP * c[1])
		for c in cat_co:
			st_co.set_uv(Vector2(c[0], quang[i]))
			st_co.set_normal(Vector3.UP)
			st_co.add_vertex(p + r * c[0] + Vector3.UP * (c[1] + 0.02))
	_noi_luoi(st_nhua, n, cat_nhua.size(), [])
	_noi_luoi(st_soi, n, cat_ranh.size() + cat_le.size(), [cat_ranh.size() - 1])
	_noi_luoi(st_co, n, cat_co.size(), [3])
	st_soi.generate_normals()
	var m_nhua := ShaderMaterial.new()
	m_nhua.shader = SH_DUONG
	var m_soi := ShaderMaterial.new()
	m_soi.shader = SH_SOI
	var m_co := ShaderMaterial.new()
	m_co.shader = SH_NUI
	for cap in [[st_nhua, m_nhua], [st_soi, m_soi], [st_co, m_co]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (cap[0] as SurfaceTool).commit()
		mi.material_override = cap[1]
		add_child(mi)


func _noi_luoi(st: SurfaceTool, hang: int, cot: int, bo_qua: Array) -> void:
	for i in hang - 1:
		for j in cot - 1:
			if j in bo_qua:
				continue
			var a := i * cot + j
			var b := a + cot
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)


# ------------------------------------------------------------ cỏ bụi ven đường
func _bui_co_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 7:
		var a := rng.randf() * TAU
		var dir := Vector3(cos(a), 0, sin(a))
		var vuong := Vector3(-dir.z, 0, dir.x)
		var cao := rng.randf_range(0.22, 0.42)
		var nghieng := dir * rng.randf_range(0.05, 0.16)
		var goc := dir * rng.randf_range(0.0, 0.06)
		var rong := 0.025
		st.set_uv(Vector2(0, 0)); st.add_vertex(goc - vuong * rong)
		st.set_uv(Vector2(1, 0)); st.add_vertex(goc + vuong * rong)
		st.set_uv(Vector2(0.5, 1)); st.add_vertex(goc + nghieng + Vector3.UP * cao)
	st.generate_normals()
	return st.commit()


func _co_ven_duong(duong) -> void:
	var mesh := _bui_co_mesh()
	var mat := ShaderMaterial.new()
	mat.shader = SH_CO
	mesh.surface_set_material(0, mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var ds: Array = []
	var s := 0.0
	while s < duong.dai:
		for _k in 6:
			var u := rng.randf_range(3.5, 4.3) * (1.0 if rng.randf() < 0.5 else -1.0)
			var ss := s + rng.randf_range(0.0, 1.0)
			var p: Vector3 = duong.vi_tri(ss) + duong.ben_phai(ss) * u
			p.y += _do_cao_le(u) - 0.02
			ds.append([p, rng.randf() * TAU, rng.randf_range(0.7, 1.5)])
		s += 1.0
	var o := {}
	for c in ds:
		var p: Vector3 = c[0]
		var k := Vector2i(int(floorf(p.x / 60.0)), int(floorf(p.z / 60.0)))
		if not o.has(k):
			o[k] = []
		o[k].append(c)
	for k in o:
		var arr: Array = o[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			var c: Array = arr[i]
			var b := Basis(Vector3.UP, float(c[1])).scaled(Vector3.ONE * float(c[2]))
			mm.set_instance_transform(i, Transform3D(b, c[0]))
			var t := rng.randf_range(0.8, 1.15)
			mm.set_instance_color(i, Color(t, t * rng.randf_range(0.95, 1.05), t * 0.9))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_end = tham_so("co", 90.0)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


static func _do_cao_le(u: float) -> float:
	if absf(u) > 3.0:
		return -0.06 - 0.06 * clampf((absf(u) - 3.0) / 1.3, 0.0, 1.0)
	return 0.0


# ------------------------------------------------------------ cây, bụi, đá
# Mỗi loại cây: (tên mẫu gần, tên mẫu xa, cao, độ lay, tâm tán, bán kính thân để va chạm, có bóng)
const LOAI_CAY := {
	"Thong": ["Thong", "Thong_Xa", 17.5, 0.35, Vector3(0, -3.6, 0), 0.45],   # y < 0: tán nón
	"CayPhong": ["CayPhong", "CayPhong_Xa", 11.0, 0.3, Vector3(0, 7.4, 0), 0.4],
	"BachDuong": ["BachDuong", "BachDuong_Xa", 12.5, 0.35, Vector3(0, 8.4, 0), 0.25],
	"BuiCay": ["BuiCay", "", 1.3, 0.06, Vector3(0, 0.6, 0), 0.0],
	"Da": ["Da", "", 1.0, 0.0, Vector3.ZERO, 1.0],
}
const ANH_LA := {"La_The_Xanh": "res://assets/la_xanh.png", "La_The_Vang": "res://assets/la_vang.png",
	"La_Kim": "res://assets/la_kim.png"}
var WEB := OS.has_feature("web")     # bản chơi trên trình duyệt: giảm đồ họa cho mượt
var TAM_NHIN_GAN := tham_so("gan", 120.0) if OS.has_feature("web") else 230.0
var _anh_cache := {}
var _cay_va_cham := {}      # ô 8 m -> danh sách Vector3(x, z, bán kính)


func _anh(duong_anh: String) -> Texture2D:
	# Tạo mipmap lúc chạy để lá ở xa không bị nhấp nháy
	if not _anh_cache.has(duong_anh):
		var img: Image = (load(duong_anh) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_anh_cache[duong_anh] = ImageTexture.create_from_image(img)
	return _anh_cache[duong_anh]


func _vat_lieu_mau(m: Material, cao: float, lay: float, tam_tan: Vector3) -> Material:
	var ten := m.resource_name if m else ""
	if ANH_LA.has(ten):
		var ml := ShaderMaterial.new()
		ml.shader = SH_LA
		ml.set_shader_parameter("anh", _anh(ANH_LA[ten]))
		ml.set_shader_parameter("tam_tan", tam_tan)
		ml.set_shader_parameter("cao", cao)
		ml.set_shader_parameter("lay", lay)
		if tam_tan.y < 0.0:
			# quy ước: tâm tán y < 0 nghĩa là tán hình nón (thông), bán kính gốc = -y
			ml.set_shader_parameter("kieu_non", 1.0)
			ml.set_shader_parameter("non_day", -tam_tan.y)
		return ml
	if ten == "Da_Tang":
		var md := ShaderMaterial.new()
		md.shader = SH_NUI
		md.set_shader_parameter("ep_da", 1.0)
		return md
	var mau := Color(0.3, 0.3, 0.3)
	if m is StandardMaterial3D:
		mau = (m as StandardMaterial3D).albedo_color
	var sm := ShaderMaterial.new()
	sm.shader = SH_CAY
	sm.set_shader_parameter("mau", mau)
	sm.set_shader_parameter("cao", cao)
	sm.set_shader_parameter("lay", lay)
	return sm


func _lay_mesh(goc: Node, ten: String, cao: float, lay: float, tam_tan: Vector3) -> Mesh:
	for mi in goc.find_children("*", "MeshInstance3D", true, false):
		if String(mi.name) == ten:
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				mesh.surface_set_material(i, _vat_lieu_mau(mesh.surface_get_material(i), cao, lay, tam_tan))
			return mesh
	push_error("Không thấy mẫu " + ten)
	return null


func _trong_cay(duong) -> void:
	var ds: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cay.json"))
	var mau := CAY.instantiate()
	for loai in LOAI_CAY:
		if not ds.has(loai):
			continue
		var tt: Array = LOAI_CAY[loai]
		var gan := _lay_mesh(mau, tt[0], tt[2], tt[3], tt[4])
		var ton := Color(1, 1, 1)
		var bien := 0.18
		if loai == "Da":
			bien = 0.0
		if tt[1] == "":
			_multimesh(ds[loai], gan, 0.0, 400.0 if loai == "BuiCay" else 1300.0, ton, bien, loai != "BuiCay")
		else:
			var xa := _lay_mesh(mau, tt[1], tt[2], tt[3] * 0.5, tt[4])
			_multimesh(ds[loai], gan, 0.0, TAM_NHIN_GAN, ton, bien, true)
			_multimesh(ds[loai], xa, TAM_NHIN_GAN - 20.0, tham_so("xa", 1100.0) if WEB else 2000.0, ton, bien, not WEB)
		# Va chạm thân cây / đá
		var r_than: float = tt[5]
		if r_than > 0.0:
			for c in ds[loai]:
				var k := Vector2i(int(floorf(float(c[0]) / 8.0)), int(floorf(float(c[2]) / 8.0)))
				if not _cay_va_cham.has(k):
					_cay_va_cham[k] = []
				_cay_va_cham[k].append(Vector3(c[0], c[2], r_than * float(c[4])))
	mau.queue_free()

	# Mật độ vật cản sát đường -> camera rung mạnh hơn khi lướt qua
	var diem: PackedVector3Array = duong.diem
	var md := PackedFloat32Array()
	md.resize(diem.size())
	for i in diem.size():
		var p: Vector3 = diem[i]
		var dem := 0.0
		for q in _quanh(p, 2):
			var d := Vector2(p.x, p.z).distance_to(Vector2(q.x, q.y))
			if d < 16.0:
				dem += 1.0 - d / 16.0
		md[i] = clampf(dem / 3.0, 0.0, 1.0)
	var md2 := PackedFloat32Array()
	md2.resize(md.size())
	for i in md.size():
		var tong := 0.0
		var so := 0
		for j in range(maxi(0, i - 5), mini(md.size(), i + 6)):
			tong += md[j]
			so += 1
		md2[i] = tong / so
	duong.mat_do_cay = md2


func _quanh(p: Vector3, vong: int) -> Array:
	var kq: Array = []
	var k := Vector2i(int(floorf(p.x / 8.0)), int(floorf(p.z / 8.0)))
	for dx in range(-vong, vong + 1):
		for dz in range(-vong, vong + 1):
			var kk := k + Vector2i(dx, dz)
			if _cay_va_cham.has(kk):
				kq.append_array(_cay_va_cham[kk])
	return kq


func va_cham_cay(p: Vector3) -> Vector3:
	# Trả về vectơ đẩy ra nếu đang chạm thân cây / đá, ngược lại Vector3.ZERO
	for q in _quanh(p, 1):
		var d := Vector2(p.x - q.x, p.z - q.y)
		var r: float = q.z + 0.3
		if d.length() < r:
			var day := d.normalized() * (r - d.length() + 0.05)
			return Vector3(day.x, 0.0, day.y)
	return Vector3.ZERO


func _multimesh(ds: Array, mesh: Mesh, tu: float, den: float, mau_goc: Color, bien_thien: float, bong: bool) -> void:
	if mesh == null:
		return
	var o := {}
	for c in ds:
		var k := Vector2i(int(floorf(float(c[0]) / 120.0)), int(floorf(float(c[2]) / 120.0)))
		if not o.has(k):
			o[k] = []
		o[k].append(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in o:
		var arr: Array = o[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			var c: Array = arr[i]
			var b := Basis(Vector3.UP, float(c[3])).scaled(Vector3.ONE * float(c[4]))
			mm.set_instance_transform(i, Transform3D(b, Vector3(c[0], c[1], c[2])))
			var t := rng.randf_range(-bien_thien, bien_thien)
			mm.set_instance_color(i, Color(mau_goc.r * (1.0 + t), mau_goc.g * (1.0 + t * 0.6), mau_goc.b * (1.0 + t * 0.4)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.visibility_range_begin = tu
		mmi.visibility_range_end = den
		# Mờ dần dùng vẽ trong suốt (nặng) -> trên web tắt, chuyển thẳng gần/xa
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED if WEB else GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mmi.visibility_range_end_margin = 20.0 if den < 500.0 else 0.0
		mmi.visibility_range_begin_margin = 20.0 if tu > 0.0 else 0.0
		if not bong:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


# ------------------------------------------------------------ cổng
func tao_cong(duong, s: float, chu: String, mau: Color) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	var p: Vector3 = duong.vi_tri(s)
	var t: Vector3 = duong.huong(s)
	t.y = 0.0
	g.global_transform = Transform3D(Basis.looking_at(t.normalized(), Vector3.UP), p)
	var m_cot := StandardMaterial3D.new()
	m_cot.albedo_color = Color(0.92, 0.92, 0.9)
	var m_bang := StandardMaterial3D.new()
	m_bang.albedo_color = mau
	for x in [-4.2, 4.2]:
		var c := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 5.4, 0.22)
		c.mesh = bm
		c.material_override = m_cot
		c.position = Vector3(x, 2.5, 0)
		g.add_child(c)
	var b := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(8.8, 1.0, 0.12)
	b.mesh = bb
	b.material_override = m_bang
	b.position = Vector3(0, 4.7, 0)
	g.add_child(b)
	for mat_sau in [false, true]:
		var l := Label3D.new()
		l.text = chu
		l.font = font
		l.font_size = 120
		l.pixel_size = 0.0052
		l.outline_size = 16
		l.modulate = Color.WHITE
		l.outline_modulate = Color(0, 0, 0, 0.5)
		l.position = Vector3(0, 4.7, -0.08 if mat_sau else 0.08)
		if mat_sau:
			l.rotation.y = PI
		g.add_child(l)
	return g
