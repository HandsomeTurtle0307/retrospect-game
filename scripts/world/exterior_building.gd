extends Node3D
## 本住宅楼外立面 + 小区地坪。
## 室内由 room_shell.gd 负责；这里只建窗外可见部分，坐标与室内窗口严格对齐。

const UNIT_W := 7.828
const DEPTH := 11.45
const STAIR_W := 2.60
const BUILD_W := UNIT_W * 2.0 + STAIR_W
const FLOOR_H := 3.0
const FLOORS := 7
const GROUND_Y := -12.0
const USER_LEVEL := 4

const PLASTER_ALBEDO := preload("res://assets/textures/pbr/Plaster003/albedo.jpg")
const PLASTER_NORMAL := preload("res://assets/textures/pbr/Plaster003/normal.jpg")
const PLASTER_ROUGH := preload("res://assets/textures/pbr/Plaster003/rough.jpg")
const TILE_ALBEDO := preload("res://assets/textures/pbr/Tiles141/albedo.jpg")
const TILE_NORMAL := preload("res://assets/textures/pbr/Tiles141/normal.jpg")
const TILE_ROUGH := preload("res://assets/textures/pbr/Tiles141/rough.jpg")
const METAL_ALBEDO := preload("res://assets/textures/pbr/Metal049A/albedo.jpg")
const METAL_NORMAL := preload("res://assets/textures/pbr/Metal049A/normal.jpg")
const METAL_ROUGH := preload("res://assets/textures/pbr/Metal049A/rough.jpg")
const WOOD_ALBEDO := preload("res://assets/textures/pbr/Wood098/albedo.jpg")
const WOOD_NORMAL := preload("res://assets/textures/pbr/Wood098/normal.jpg")
const WOOD_ROUGH := preload("res://assets/textures/pbr/Wood098/rough.jpg")
const STAIR_GLASS_ALBEDO := preload("res://assets/textures/stair/glass_dust_albedo.png")
const STAIR_GLASS_NORMAL := preload("res://assets/textures/stair/glass_dust_normal.png")
const STAIR_GLASS_ROUGH := preload("res://assets/textures/stair/glass_dust_roughness.png")

var _exterior: Node3D
var _collision: StaticBody3D
var _wall: StandardMaterial3D
var _concrete: StandardMaterial3D
var _tile: StandardMaterial3D
var _ashpalt: StandardMaterial3D
var _grass: StandardMaterial3D
var _metal: StandardMaterial3D
var _frame: StandardMaterial3D
var _glass: StandardMaterial3D
var _ac: StandardMaterial3D
var _stair_frame: StandardMaterial3D
var _stair_glass: StandardMaterial3D
var _rail_wood: StandardMaterial3D
var _stain: StandardMaterial3D


func _ready() -> void:
	_make_materials()
	_exterior = Node3D.new()
	_exterior.name = "Building_Exterior"
	add_child(_exterior)
	_collision = StaticBody3D.new()
	_collision.name = "Building_Exterior_Collision"
	_collision.collision_layer = 1
	_collision.collision_mask = 0
	add_child(_collision)
	_build_ground()
	_build_building()
	_build_stair_well_v2()
	_build_building_collision()


func _make_materials() -> void:
	_wall = _pbr_material(PLASTER_ALBEDO, PLASTER_NORMAL, PLASTER_ROUGH,
		Color(0.70, 0.68, 0.62), 0.40, 0.90, true, 0.34)
	_concrete = _pbr_material(PLASTER_ALBEDO, PLASTER_NORMAL, PLASTER_ROUGH,
		Color(0.52, 0.51, 0.48), 0.30, 0.94, true, 0.42)
	_tile = _pbr_material(TILE_ALBEDO, TILE_NORMAL, TILE_ROUGH,
		Color(0.82, 0.81, 0.76), 0.22, 0.92, true, 0.55)
	_ashpalt = _pbr_material(PLASTER_ALBEDO, PLASTER_NORMAL, PLASTER_ROUGH,
		Color(0.26, 0.27, 0.27), 0.24, 0.96, true, 0.30)
	_grass = _plain_material(Color(0.22, 0.29, 0.15), 0.98, 0.0)
	_metal = _plain_material(Color(0.35, 0.36, 0.35), 0.52, 0.35)
	_frame = _plain_material(Color(0.16, 0.15, 0.13), 0.58, 0.0)
	_ac = _plain_material(Color(0.66, 0.66, 0.62), 0.62, 0.10)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.28, 0.36, 0.40, 0.62)
	_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glass.roughness = 0.18
	_glass.metallic = 0.15

	_stair_frame = _pbr_material(METAL_ALBEDO, METAL_NORMAL, METAL_ROUGH,
		Color(0.30, 0.32, 0.31), 0.25, 0.62, true, 0.55)
	_stair_frame.metallic = 0.42
	_rail_wood = _pbr_material(WOOD_ALBEDO, WOOD_NORMAL, WOOD_ROUGH,
		Color(0.55, 0.40, 0.27), 0.32, 0.78, true, 1.10)
	_rail_wood.metallic = 0.0
	_stair_glass = StandardMaterial3D.new()
	_stair_glass.albedo_texture = STAIR_GLASS_ALBEDO
	_stair_glass.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	_stair_glass.normal_enabled = true
	_stair_glass.normal_texture = STAIR_GLASS_NORMAL
	_stair_glass.normal_scale = 0.10
	_stair_glass.roughness_texture = STAIR_GLASS_ROUGH
	_stair_glass.roughness = 0.42
	_stair_glass.metallic = 0.0
	_stair_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stair_glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_stain = StandardMaterial3D.new()
	_stain.albedo_color = Color(0.16, 0.14, 0.11, 0.10)
	_stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stain.roughness = 1.0
	_stain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _pbr_material(albedo: Texture2D, normal: Texture2D, rough: Texture2D,
		tint: Color, normal_scale: float, roughness: float,
		triplanar: bool, uv_scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = albedo
	mat.albedo_color = tint
	mat.normal_enabled = true
	mat.normal_texture = normal
	mat.normal_scale = normal_scale
	mat.roughness_texture = rough
	mat.roughness = roughness
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.uv1_triplanar = triplanar
	mat.texture_repeat = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


func _plain_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat


# ---------------- 小区地坪 ----------------

func _build_ground() -> void:
	var ground := PlaneMesh.new()
	ground.size = Vector2(74.0, 58.0)
	var mi := MeshInstance3D.new()
	mi.name = "Ground_Concrete"
	mi.mesh = ground
	mi.material_override = _concrete
	mi.position = Vector3(BUILD_W * 0.5, GROUND_Y, 3.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_exterior.add_child(mi)
	_add_collision_box("Ground_Collision", Vector3(BUILD_W * 0.5, GROUND_Y - 0.15, 3.0),
		Vector3(74.0, 0.30, 58.0))

	# 楼前人行道 + 路缘
	_add_box("Sidewalk_North", Vector3(BUILD_W * 0.5, GROUND_Y + 0.05, -2.9),
		Vector3(BUILD_W + 10.0, 0.10, 3.4), _tile)
	_add_box("Curb_North", Vector3(BUILD_W * 0.5, GROUND_Y + 0.12, -4.72),
		Vector3(BUILD_W + 10.0, 0.24, 0.25), _concrete)
	_add_box("Sidewalk_South", Vector3(BUILD_W * 0.5, GROUND_Y + 0.05, 14.25),
		Vector3(BUILD_W + 10.0, 0.10, 3.0), _tile)
	_add_box("Curb_South", Vector3(BUILD_W * 0.5, GROUND_Y + 0.12, 15.9),
		Vector3(BUILD_W + 10.0, 0.24, 0.25), _concrete)

	# 楼侧道路
	_add_box("Road", Vector3(BUILD_W * 0.5, GROUND_Y + 0.035, -9.5),
		Vector3(BUILD_W + 18.0, 0.07, 9.6), _ashpalt)

	# 两片简单草坪 + 花坛
	_add_box("Lawn_West", Vector3(-6.8, GROUND_Y + 0.035, 3.5),
		Vector3(7.0, 0.07, 14.0), _grass)
	_add_box("Lawn_East", Vector3(BUILD_W + 8.0, GROUND_Y + 0.035, 5.8),
		Vector3(7.5, 0.07, 12.0), _grass)
	_add_planter(Vector3(-2.0, GROUND_Y, 1.0), Vector2(2.7, 2.0))
	_add_planter(Vector3(BUILD_W + 3.8, GROUND_Y, 8.4), Vector2(3.0, 2.2))
	_add_planter(Vector3(-2.0, GROUND_Y, 9.0), Vector2(2.4, 1.8))

	# 几棵低矮灌木，保持普通小区感
	for p in [Vector3(-6.6, GROUND_Y + 0.8, -0.8), Vector3(-7.8, GROUND_Y + 0.8, 5.8),
			Vector3(BUILD_W + 7.8, GROUND_Y + 0.8, 2.0), Vector3(BUILD_W + 9.0, GROUND_Y + 0.8, 10.8)]:
		_add_shrub(p, 0.75)
	# 楼侧排水管
	for x in [-0.14, BUILD_W + 0.14]:
		_add_box("DrainPipe", Vector3(x, GROUND_Y + 6.0, 0.22),
			Vector3(0.09, 12.0, 0.09), _metal)


func _add_planter(center: Vector3, size: Vector2) -> void:
	var h := 0.32
	_add_box("Planter", Vector3(center.x, GROUND_Y + h * 0.5, center.z),
		Vector3(size.x, h, size.y), _concrete)
	_add_box("PlanterSoil", Vector3(center.x, GROUND_Y + h - 0.02, center.z),
		Vector3(size.x - 0.25, 0.06, size.y - 0.25), _grass)
	for dx in [-size.x * 0.25, size.x * 0.25]:
		_add_shrub(Vector3(center.x + dx, GROUND_Y + h + 0.40, center.z), 0.42)


func _add_shrub(pos: Vector3, scale: float) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = scale
	mesh.height = scale * 1.8
	mesh.radial_segments = 8
	mesh.rings = 4
	var mi := MeshInstance3D.new()
	mi.name = "Shrub"
	mi.mesh = mesh
	mi.material_override = _grass
	mi.position = pos
	mi.scale = Vector3(1.0, 0.8, 1.0)
	_exterior.add_child(mi)


# ---------------- 楼体 ----------------

func _build_building() -> void:
	for f in FLOORS:
		var y := GROUND_Y + f * FLOOR_H
		_build_floor_band(y)
		_build_side_walls(y)
		_build_unit_facade(0.0, y, f, false, "User")
		_build_unit_facade(UNIT_W + STAIR_W, y, f, true, "Neighbor")
		_build_stair_facade_v2(y, f)
	_build_roof()


func _build_floor_band(y: float) -> void:
	# 楼板外沿 / 腰线；不影响室内。
	_add_box("FloorBand_Front", Vector3(BUILD_W * 0.5, y - 0.05, -0.10),
		Vector3(BUILD_W + 0.20, 0.18, 0.18), _concrete)
	_add_box("FloorBand_Back", Vector3(BUILD_W * 0.5, y - 0.05, DEPTH + 0.10),
		Vector3(BUILD_W + 0.20, 0.18, 0.18), _concrete)


func _build_side_walls(y: float) -> void:
	_add_box("Side_West", Vector3(-0.06, y + FLOOR_H * 0.5, DEPTH * 0.5),
		Vector3(0.12, FLOOR_H, DEPTH), _wall)
	_add_box("Side_East", Vector3(BUILD_W + 0.06, y + FLOOR_H * 0.5, DEPTH * 0.5),
		Vector3(0.12, FLOOR_H, DEPTH), _wall)


func _build_unit_facade(origin_x: float, y: float, floor_index: int,
		mirrored: bool, tag: String) -> void:
	var north := _user_north()
	var south := _user_south()
	if mirrored:
		north = _mirror_ops(north, UNIT_W)
		south = _mirror_ops(south, UNIT_W)

	var is_user_current := tag == "User" and floor_index == USER_LEVEL
	_facade_plane(origin_x, -0.06, UNIT_W, north, y, -1.0,
		not is_user_current, "%s_North" % tag, floor_index)
	_facade_plane(origin_x, DEPTH + 0.06, UNIT_W, south, y, 1.0,
		not is_user_current, "%s_South" % tag, floor_index)

	# 阳台：用户当前层不挡窗，其他层和邻居加；南向只做少量。
	if not (tag == "User" and floor_index == USER_LEVEL):
		_add_balcony(origin_x + 5.55, -0.06, y, 2.85, -1.0, "%s_North_Balcony" % tag)
	if tag == "Neighbor" or (tag == "User" and floor_index in [2, 3, 5, 6]):
		_add_balcony(origin_x + 5.55, DEPTH + 0.06, y, 2.70, 1.0, "%s_South_Balcony" % tag)

	# 空调外机：每层少量，放在窗间墙，不压窗。
	if floor_index in [1, 3, 5, 6] or tag == "Neighbor":
		var ac_x := origin_x + 3.55
		_add_ac(ac_x, y + 0.40, -0.06, -1.0)
		if tag == "Neighbor":
			_add_ac(ac_x, y + 0.40, DEPTH + 0.06, 1.0)

	# 少量防盗网：用户次卧和邻居部分窗户。
	if not is_user_current:
		_add_grille(origin_x + 2.05, y + 0.90, 1.50, -0.16, -1.0)
	if tag == "Neighbor":
		_add_grille(origin_x + 5.55, y + 0.90, 1.20, DEPTH + 0.16, 1.0)


func _user_north() -> Array:
	return [
		{"x": 1.30, "w": 1.50, "sill": 0.90, "h": 1.20},
		{"x": 4.30, "w": 1.20, "sill": 0.90, "h": 1.20},
		{"x": 5.90, "w": 1.00, "sill": 0.90, "h": 1.20},
	]


func _user_south() -> Array:
	return [
		{"x": 0.80, "w": 2.00, "sill": 0.90, "h": 1.20},
		{"x": 4.50, "w": 2.40, "sill": 0.90, "h": 1.20},
	]


func _mirror_ops(ops: Array, width: float) -> Array:
	var out := []
	for op in ops:
		out.append({
			"x": width - (float(op["x"]) + float(op["w"])),
			"w": op["w"],
			"sill": op["sill"],
			"h": op["h"],
		})
	return out


func _build_stair_facade_v2(y: float, floor_index: int) -> void:
	# 楼梯间公共窗：每层一扇竖向长条窗，3 列 × 4 行分格，厚铁框 + 水泥窗台。
	var x1 := UNIT_W + 0.58
	var x2 := UNIT_W + 2.02
	var w := x2 - x1
	var sill := 0.68
	var top := 2.72
	var h := top - sill
	var cx := (x1 + x2) * 0.5

	for face in [-1.0, 1.0]:
		# 底层北立面改为单元门入口，不再保留底层公共窗。
		if floor_index == 0 and face < 0.0:
			continue
		var z: float = -0.06 if face < 0.0 else DEPTH + 0.06
		_add_box("StairWin_Bottom_%d_%d" % [floor_index, int(face)],
			Vector3(UNIT_W + STAIR_W * 0.5, y + sill * 0.5, z),
			Vector3(STAIR_W, sill, 0.12), _wall)
		_add_box("StairWin_Top_%d_%d" % [floor_index, int(face)],
			Vector3(UNIT_W + STAIR_W * 0.5, y + (top + FLOOR_H) * 0.5, z),
			Vector3(STAIR_W, FLOOR_H - top, 0.12), _wall)
		_add_box("StairWin_PierL_%d_%d" % [floor_index, int(face)],
			Vector3((UNIT_W + x1) * 0.5, y + (sill + top) * 0.5, z),
			Vector3(x1 - UNIT_W, h, 0.12), _wall)
		_add_box("StairWin_PierR_%d_%d" % [floor_index, int(face)],
			Vector3((x2 + UNIT_W + STAIR_W) * 0.5, y + (sill + top) * 0.5, z),
			Vector3(UNIT_W + STAIR_W - x2, h, 0.12), _wall)

		var fz: float = z + face * 0.035
		# 厚外框
		_add_box("StairWin_FrameTop_%d_%d" % [floor_index, int(face)],
			Vector3(cx, y + top - 0.045, fz), Vector3(w + 0.14, 0.09, 0.17), _stair_frame)
		_add_box("StairWin_FrameBottom_%d_%d" % [floor_index, int(face)],
			Vector3(cx, y + sill + 0.045, fz), Vector3(w + 0.14, 0.09, 0.17), _stair_frame)
		_add_box("StairWin_FrameL_%d_%d" % [floor_index, int(face)],
			Vector3(x1 + 0.045, y + sill + h * 0.5, fz), Vector3(0.09, h, 0.17), _stair_frame)
		_add_box("StairWin_FrameR_%d_%d" % [floor_index, int(face)],
			Vector3(x2 - 0.045, y + sill + h * 0.5, fz), Vector3(0.09, h, 0.17), _stair_frame)

		# 竖向长条分格：3 列 × 4 行
		for i in [1, 2]:
			var mx := x1 + w * float(i) / 3.0
			_add_box("StairWin_Mullion_%d_%d_%d" % [floor_index, int(face), i],
				Vector3(mx, y + sill + h * 0.5, fz), Vector3(0.038, h - 0.10, 0.13), _stair_frame)
		for j in [1, 2, 3]:
			var my := y + sill + h * float(j) / 4.0
			_add_box("StairWin_Transom_%d_%d_%d" % [floor_index, int(face), j],
				Vector3(cx, my, fz), Vector3(w - 0.10, 0.036, 0.12), _stair_frame)

		# 半通透老化玻璃，不投影硬阴影
		_add_box("StairWin_Glass_%d_%d" % [floor_index, int(face)],
			Vector3(cx, y + sill + h * 0.5, z + face * 0.01),
			Vector3(w - 0.12, h - 0.12, 0.02), _stair_glass, false)

		# 水泥窗台、窗楣；内挑窗台在楼梯间内侧可见。
		_add_box("StairWin_Sill_%d_%d" % [floor_index, int(face)],
			Vector3(cx, y + sill - 0.055, z + face * 0.105),
			Vector3(w + 0.28, 0.11, 0.30), _concrete)
		_add_box("StairWin_InnerSill_%d_%d" % [floor_index, int(face)],
			Vector3(cx, y + sill - 0.045, z - face * 0.10),
			Vector3(w + 0.22, 0.09, 0.22), _concrete)
		_add_box("StairWin_Lintel_%d_%d" % [floor_index, int(face)],
			Vector3(cx, y + top + 0.055, z + face * 0.035),
			Vector3(w + 0.24, 0.11, 0.18), _concrete)

		# 轻微水渍/风化，不形成大面积脏斑；贴在楼梯间内侧墙面。
		for k in 3:
			_add_box("StairWin_Stain_%d_%d_%d" % [floor_index, int(face), k],
				Vector3(cx + (float(k) - 1.0) * 0.44, y + sill - 0.30, z - face * 0.055),
				Vector3(0.055, 0.34, 0.012), _stain, false)

	if floor_index == 0:
		_build_stair_entrance_v2(y)
		_add_box("Stair_Step", Vector3(UNIT_W + STAIR_W * 0.5, GROUND_Y + 0.10, -0.65),
			Vector3(1.70, 0.20, 0.90), _concrete)
		_add_box("Stair_Canopy", Vector3(UNIT_W + STAIR_W * 0.5, GROUND_Y + 2.35, -0.55),
			Vector3(1.65, 0.10, 0.90), _concrete)


func _build_stair_entrance_v2(y: float) -> void:
	# 底层北立面：中间留 1.10m 门洞，门扇由 Room/InteriorDoors 负责交互。
	var x1 := UNIT_W + STAIR_W * 0.5 - 0.55
	var x2 := UNIT_W + STAIR_W * 0.5 + 0.55
	var door_h := 2.20
	var z := -0.06
	_add_box("StairEntrance_WallLeft", Vector3((UNIT_W + x1) * 0.5, y + FLOOR_H * 0.5, z),
		Vector3(x1 - UNIT_W, FLOOR_H, 0.12), _wall)
	_add_box("StairEntrance_WallRight", Vector3((x2 + UNIT_W + STAIR_W) * 0.5, y + FLOOR_H * 0.5, z),
		Vector3(UNIT_W + STAIR_W - x2, FLOOR_H, 0.12), _wall)
	_add_box("StairEntrance_Header", Vector3((x1 + x2) * 0.5, y + (door_h + FLOOR_H) * 0.5, z),
		Vector3(x2 - x1, FLOOR_H - door_h, 0.12), _wall)

	# 深色门框，和楼梯间铁窗框保持一致。
	var fz := -0.13
	var frame_w := 0.09
	_add_box("StairEntrance_FrameL", Vector3(x1 + frame_w * 0.5 - 0.005, y + 1.115, fz),
		Vector3(frame_w, 2.17, 0.15), _stair_frame)
	_add_box("StairEntrance_FrameR", Vector3(x2 - frame_w * 0.5 + 0.005, y + 1.115, fz),
		Vector3(frame_w, 2.17, 0.15), _stair_frame)
	_add_box("StairEntrance_FrameTop", Vector3((x1 + x2) * 0.5, y + door_h - frame_w * 0.5, fz),
		Vector3(x2 - x1, frame_w, 0.15), _stair_frame)
	_add_box("StairEntrance_Threshold", Vector3((x1 + x2) * 0.5, y + 0.025, fz),
		Vector3(x2 - x1, 0.05, 0.22), _concrete, false)


func _build_stair_facade(y: float, floor_index: int) -> void:
	var ops := [
		{"x": 0.30, "w": 0.46, "sill": 1.05, "h": 1.00},
		{"x": 1.07, "w": 0.46, "sill": 0.95, "h": 1.45},
		{"x": 1.84, "w": 0.46, "sill": 1.05, "h": 1.00},
	]
	_facade_plane(UNIT_W, -0.06, STAIR_W, ops, y, -1.0, false,
		"Stair_North", floor_index)
	_facade_plane(UNIT_W, DEPTH + 0.06, STAIR_W, ops, y, 1.0, false,
		"Stair_South", floor_index)

	if floor_index == 0:
		_add_box("Stair_Entrance", Vector3(UNIT_W + STAIR_W * 0.5, GROUND_Y + 1.05, -0.13),
			Vector3(0.95, 2.10, 0.08), _frame)
		_add_box("Stair_Step", Vector3(UNIT_W + STAIR_W * 0.5, GROUND_Y + 0.10, -0.65),
			Vector3(1.70, 0.20, 0.90), _concrete)
		_add_box("Stair_Canopy", Vector3(UNIT_W + STAIR_W * 0.5, GROUND_Y + 2.35, -0.55),
			Vector3(1.65, 0.10, 0.90), _concrete)


func _build_stair_well_v2() -> void:
	# 楼梯间重做：南侧双跑、北侧门厅；侧墙只在入户门位置开 1m 门洞。
	var top := GROUND_Y + FLOORS * FLOOR_H
	_add_box("StairWell_Back", Vector3(UNIT_W + STAIR_W * 0.5, (GROUND_Y + top) * 0.5, 11.30),
		Vector3(STAIR_W - 0.30, top - GROUND_Y, 0.16), _wall)
	_add_collision_box("StairWell_BackCol", Vector3(UNIT_W + STAIR_W * 0.5, (GROUND_Y + top) * 0.5, 11.30),
		Vector3(STAIR_W - 0.30, top - GROUND_Y, 0.16))
	_add_box("StairWell_Roof", Vector3(UNIT_W + STAIR_W * 0.5, top + 0.02, 5.85),
		Vector3(STAIR_W, 0.12, 5.0), _concrete)

	for f in FLOORS:
		var y := GROUND_Y + f * FLOOR_H
		_build_stair_side_walls(y)
		_add_box("StairLobby_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y - 0.07, 3.50),
			Vector3(STAIR_W, 0.12, 6.60), _concrete, false)
		_add_collision_box("StairLobbyCol_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y - 0.07, 3.50),
			Vector3(STAIR_W, 0.12, 6.60))

		_add_box("StairHalfLanding_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y + 1.48, 10.30),
			Vector3(STAIR_W - 0.18, 0.14, 1.40), _concrete)
		_add_collision_box("StairHalfCol_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y + 1.48, 10.30),
			Vector3(STAIR_W - 0.18, 0.14, 1.40))

		# 双跑全部在门厅南侧，门前 z≈4.8–6.8 保持净空。
		_step_flight(f, y, UNIT_W + 0.72, 6.80, 9.60, 1.50, 1)
		_step_flight(f, y + 1.50, UNIT_W + 1.88, 9.60, 6.80, 1.50, 2)
		_build_stair_rails(f, y)

	# 只在楼梯间内部放低密度体积雾，让窗光形成淡淡的光柱。
	_build_stair_volumetric_fog()


func _build_stair_volumetric_fog() -> void:
	var top := GROUND_Y + FLOORS * FLOOR_H
	var fog := FogVolume.new()
	fog.name = "Stair_VolumetricFog"
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	fog.size = Vector3(STAIR_W - 0.04, top - GROUND_Y, 11.20)
	fog.position = Vector3(UNIT_W + STAIR_W * 0.5, (GROUND_Y + top) * 0.5, 5.70)
	var mat := FogMaterial.new()
	mat.density = 0.018
	mat.albedo = Color(0.54, 0.56, 0.60)
	mat.emission = Color(0.0, 0.0, 0.0)
	mat.height_falloff = 0.0
	fog.material = mat
	_exterior.add_child(fog)


func _build_stair_side_walls(y: float) -> void:
	# 侧墙上下连续，只在每层入户门 z=5.35–6.35 开 1m 门洞，并补门楣。
	for x in [UNIT_W + 0.08, UNIT_W + STAIR_W - 0.08]:
		_add_box("StairWall_A_%d_%d" % [int(x * 100), int(y * 100)],
			Vector3(x, y + FLOOR_H * 0.5, 2.675), Vector3(0.16, FLOOR_H, 5.35), _wall)
		_add_box("StairWall_B_%d_%d" % [int(x * 100), int(y * 100)],
			Vector3(x, y + FLOOR_H * 0.5, 8.825), Vector3(0.16, FLOOR_H, 4.95), _wall)
		_add_box("StairWall_Header_%d_%d" % [int(x * 100), int(y * 100)],
			Vector3(x, y + 2.55, 5.85), Vector3(0.16, 0.90, 1.00), _wall)
		_add_collision_box("StairWall_A_Col_%d_%d" % [int(x * 100), int(y * 100)],
			Vector3(x, y + FLOOR_H * 0.5, 2.675), Vector3(0.16, FLOOR_H, 5.35))
		_add_collision_box("StairWall_B_Col_%d_%d" % [int(x * 100), int(y * 100)],
			Vector3(x, y + FLOOR_H * 0.5, 8.825), Vector3(0.16, FLOOR_H, 4.95))
		_add_collision_box("StairWall_Header_Col_%d_%d" % [int(x * 100), int(y * 100)],
			Vector3(x, y + 2.55, 5.85), Vector3(0.16, 0.90, 1.00))


func _build_building_collision() -> void:
	# 外立面只加简化外壳碰撞，避免玩家穿过外墙或窗洞跌落。
	var top := GROUND_Y + FLOORS * FLOOR_H
	var cy := (GROUND_Y + top) * 0.5
	var h := top - GROUND_Y
	# 北立面在底层单元门处断开，门洞由可交互门扇负责阻挡。
	var ent_x1 := UNIT_W + STAIR_W * 0.5 - 0.55
	var ent_x2 := UNIT_W + STAIR_W * 0.5 + 0.55
	var ent_y := GROUND_Y + 2.20
	_add_collision_box("ExteriorWall_North_West",
		Vector3((ent_x1 - 0.10) * 0.5, cy, -0.10),
		Vector3(ent_x1 + 0.10, h, 0.20))
	_add_collision_box("ExteriorWall_North_East",
		Vector3((ent_x2 + BUILD_W + 0.10) * 0.5, cy, -0.10),
		Vector3(BUILD_W + 0.10 - ent_x2, h, 0.20))
	_add_collision_box("ExteriorWall_North_Header",
		Vector3((ent_x1 + ent_x2) * 0.5, (ent_y + top) * 0.5, -0.10),
		Vector3(ent_x2 - ent_x1, top - ent_y, 0.20))
	_add_collision_box("ExteriorWall_South", Vector3(BUILD_W * 0.5, cy, DEPTH + 0.10),
		Vector3(BUILD_W + 0.20, h, 0.20))
	_add_collision_box("ExteriorWall_West", Vector3(-0.10, cy, DEPTH * 0.5),
		Vector3(0.20, h, DEPTH))
	_add_collision_box("ExteriorWall_East", Vector3(BUILD_W + 0.10, cy, DEPTH * 0.5),
		Vector3(0.20, h, DEPTH))


func _build_stair_well() -> void:
	# 老式单元楼双跑楼梯：入户门 -> 楼层平台 -> 左跑 -> 半平台 -> 右跑 -> 上层。
	var top := GROUND_Y + FLOORS * FLOOR_H
	var mid_y := (GROUND_Y + top) * 0.5
	var height := top - GROUND_Y + 0.4
	for seg in [[0.20, 4.80], [6.90, 11.30]]:
		var z0: float = seg[0]
		var z1: float = seg[1]
		var cz := (z0 + z1) * 0.5
		var dz := z1 - z0
		_add_box("StairWell_Wall_W_%d" % int(z0 * 10.0), Vector3(UNIT_W + 0.10, mid_y, cz),
			Vector3(0.16, height, dz), _wall)
		_add_box("StairWell_Wall_E_%d" % int(z0 * 10.0), Vector3(UNIT_W + STAIR_W - 0.10, mid_y, cz),
			Vector3(0.16, height, dz), _wall)
		_add_collision_box("StairWall_W_%d" % int(z0 * 10.0), Vector3(UNIT_W + 0.10, mid_y, cz),
			Vector3(0.16, height, dz))
		_add_collision_box("StairWall_E_%d" % int(z0 * 10.0), Vector3(UNIT_W + STAIR_W - 0.10, mid_y, cz),
			Vector3(0.16, height, dz))
	_add_box("StairWell_Wall_Back", Vector3(UNIT_W + STAIR_W * 0.5, mid_y, 11.30),
		Vector3(STAIR_W - 0.30, height, 0.16), _wall)
	_add_collision_box("StairWell_Wall_Back", Vector3(UNIT_W + STAIR_W * 0.5, mid_y, 11.30),
		Vector3(STAIR_W - 0.30, height, 0.16))
	_add_box("StairWell_Roof", Vector3(UNIT_W + STAIR_W * 0.5, top + 0.02, 5.85),
		Vector3(STAIR_W, 0.12, 5.0), _concrete)

	for f in FLOORS:
		var y := GROUND_Y + f * FLOOR_H

		# 入户门后的楼层平台：门正前方留出完整通道，楼梯退到北侧。
		_add_box("StairLobby_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y - 0.07, 6.80),
			Vector3(STAIR_W, 0.12, 4.00), _concrete)
		_add_collision_box("StairLobbyCol_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y - 0.07, 6.80),
			Vector3(STAIR_W, 0.12, 4.00))

		_add_box("StairFloorLanding_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y - 0.02, 10.00),
			Vector3(STAIR_W - 0.18, 0.14, 2.40), _concrete)
		_add_collision_box("StairFloorCol_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y - 0.02, 10.00),
			Vector3(STAIR_W - 0.18, 0.14, 2.40))

		if f == 0:
			_add_box("StairGroundLobby",
				Vector3(UNIT_W + STAIR_W * 0.5, y - 0.06, 2.45),
				Vector3(STAIR_W - 0.18, 0.12, 4.70), _concrete)
			_add_collision_box("StairGroundLobbyCol",
				Vector3(UNIT_W + STAIR_W * 0.5, y - 0.06, 2.45),
				Vector3(STAIR_W - 0.18, 0.12, 4.70))

		# 半平台：位于楼梯间北端，左右两跑在中间转向。
		_add_box("StairHalfLanding_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y + 1.50 - 0.02, 1.30),
			Vector3(STAIR_W - 0.18, 0.14, 1.40), _concrete)
		_add_collision_box("StairHalfCol_%d" % f,
			Vector3(UNIT_W + STAIR_W * 0.5, y + 1.50 - 0.02, 1.30),
			Vector3(STAIR_W - 0.18, 0.14, 1.40))

		# 左跑从楼层平台向北上行，右跑从半平台折返；踏步全部退出门前通道。
		_step_flight(f, y, UNIT_W + 0.72, 4.80, 2.00, 1.50, 1)
		_step_flight(f, y + 1.50, UNIT_W + 1.88, 2.00, 4.80, 1.50, 2)

		_build_stair_rails(f, y)


func _step_flight(f: int, base_y: float, x: float, z_start: float, z_end: float,
		mid_rise: float, flight: int) -> void:
	var steps := 10
	var run := absf(z_end - z_start) / float(steps)
	var rise := mid_rise / float(steps)
	var dir := signf(z_end - z_start)
	for i in steps:
		var sz := z_start + dir * (i + 0.5) * run
		var sy := base_y + (i + 0.5) * rise
		_add_box("StairStep_%d_%d_%d" % [f, flight, i],
			Vector3(x, sy, sz), Vector3(1.08, rise + 0.015, run + 0.015), _concrete)

	# 视觉上的梯段由踏步箱体组成；实际行走碰撞用连续斜坡，避免被踏步卡住。
	var horizontal := absf(z_end - z_start)
	var slope := atan2(mid_rise, horizontal)
	var ramp_rot := slope if dir < 0.0 else -slope
	var rail_len := sqrt(horizontal * horizontal + mid_rise * mid_rise)
	_add_collision_ramp("StairRampCol_%d_%d" % [f, flight],
		Vector3(x, base_y + mid_rise * 0.5 + 0.04, (z_start + z_end) * 0.5),
		Vector3(1.08, 0.08, rail_len), ramp_rot)


func _build_stair_rails(f: int, y: float) -> void:
	# 每侧墙只跟对应的梯段：西墙随第一跑，东墙随第二跑。
	_add_flight_rail(UNIT_W + 0.20, 6.80, 9.60, y, 1.50)
	_add_flight_rail(UNIT_W + 2.40, 9.60, 6.80, y + 1.50, 1.50)
	_add_box_rot("StairHalfRail_%d_%d" % [f, int((UNIT_W + 0.20) * 100)],
		Vector3(UNIT_W + 0.20, y + 2.43, 10.30), Vector3(0.035, 0.035, 1.35), _rail_wood, Vector3.ZERO)
	_add_box_rot("StairHalfRail_%d_%d" % [f, int((UNIT_W + 2.40) * 100)],
		Vector3(UNIT_W + 2.40, y + 2.43, 10.30), Vector3(0.035, 0.035, 1.35), _rail_wood, Vector3.ZERO)


func _add_flight_rail(x: float, z0: float, z1: float, y0: float, rise: float) -> void:
	var run := absf(z1 - z0)
	var rail_len := sqrt(run * run + rise * rise)
	var angle := rad_to_deg(atan2(rise, run))
	var sign_x := 1.0 if z1 < z0 else -1.0
	_add_box_rot("StairFlightRail_%d_%d_%d" % [x, int(z0 * 100), int(z1 * 100)],
		Vector3(x, y0 + rise * 0.5 + 0.95, (z0 + z1) * 0.5),
		Vector3(0.035, 0.035, rail_len), _rail_wood, Vector3(angle * sign_x, 0, 0))
	# 短支架把扶手固定到墙面，不再从踏步中间落柱。
	for i in 3:
		var t := (float(i) + 0.5) / 3.0
		var z := lerpf(z0, z1, t)
		var ry := y0 + rise * t + 0.95
		_add_box("StairRailBracket_%d_%d_%d_%d" % [int(x * 100), int(z0 * 100), int(z1 * 100), i],
			Vector3(x, ry, z), Vector3(0.10, 0.035, 0.035), _metal)


func _build_roof() -> void:
	var top := GROUND_Y + FLOORS * FLOOR_H
	_add_box("Roof_Slab", Vector3(BUILD_W * 0.5, top + 0.12, DEPTH * 0.5),
		Vector3(BUILD_W + 0.40, 0.24, DEPTH + 0.40), _concrete)
	_add_box("Roof_Parapet_Front", Vector3(BUILD_W * 0.5, top + 0.55, -0.16),
		Vector3(BUILD_W + 0.40, 0.90, 0.18), _wall)
	_add_box("Roof_Parapet_Back", Vector3(BUILD_W * 0.5, top + 0.55, DEPTH + 0.16),
		Vector3(BUILD_W + 0.40, 0.90, 0.18), _wall)
	_add_box("Roof_Parapet_West", Vector3(-0.16, top + 0.55, DEPTH * 0.5),
		Vector3(0.18, 0.90, DEPTH + 0.40), _wall)
	_add_box("Roof_Parapet_East", Vector3(BUILD_W + 0.16, top + 0.55, DEPTH * 0.5),
		Vector3(0.18, 0.90, DEPTH + 0.40), _wall)
	_add_box("Roof_Stair_Bulkhead", Vector3(UNIT_W + STAIR_W * 0.5, top + 1.05, DEPTH * 0.55),
		Vector3(2.20, 1.60, 3.00), _wall)


# ---------------- 立面部件 ----------------

func _facade_plane(origin_x: float, z: float, width: float, openings: Array,
		level_y: float, outward: float, add_glass: bool, tag: String, floor_index: int) -> void:
	# 窗下墙、窗上墙
	_add_box(tag + "_Bottom", Vector3(origin_x + width * 0.5, level_y + 0.45, z),
		Vector3(width, 0.90, 0.12), _wall)
	_add_box(tag + "_Top", Vector3(origin_x + width * 0.5, level_y + 2.55, z),
		Vector3(width, 0.90, 0.12), _wall)

	var ops := openings.duplicate()
	ops.sort_custom(func(a, b): return float(a["x"]) < float(b["x"]))
	var cursor := 0.0
	var idx := 0
	for op in ops:
		var ox := float(op["x"])
		var ow := float(op["w"])
		var sill := float(op["sill"])
		var h := float(op["h"])
		if ox > cursor:
			_add_box("%s_Pier_%d" % [tag, idx],
				Vector3(origin_x + (cursor + ox) * 0.5, level_y + sill + h * 0.5, z),
				Vector3(ox - cursor, h, 0.12), _wall)
		_add_window(op, origin_x, z, level_y, outward, add_glass, tag, floor_index)
		cursor = maxf(cursor, ox + ow)
		idx += 1
	if cursor < width:
		_add_box("%s_Pier_End" % tag,
			Vector3(origin_x + (cursor + width) * 0.5, level_y + 1.50, z),
			Vector3(width - cursor, 1.20, 0.12), _wall)


func _add_window(op: Dictionary, origin_x: float, z: float, level_y: float,
		outward: float, add_glass: bool, tag: String, floor_index: int) -> void:
	var x := origin_x + float(op["x"])
	var w := float(op["w"])
	var sill := level_y + float(op["sill"])
	var h := float(op["h"])
	var top := sill + h
	var fz := z + outward * 0.04

	# 深色外窗框
	_add_box("%s_Win_Top" % tag, Vector3(x + w * 0.5, top - 0.03, fz),
		Vector3(w + 0.10, 0.06, 0.14), _frame)
	_add_box("%s_Win_Bottom" % tag, Vector3(x + w * 0.5, sill + 0.03, fz),
		Vector3(w + 0.10, 0.06, 0.14), _frame)
	_add_box("%s_Win_Left" % tag, Vector3(x + 0.03, sill + h * 0.5, fz),
		Vector3(0.06, h, 0.14), _frame)
	_add_box("%s_Win_Right" % tag, Vector3(x + w - 0.03, sill + h * 0.5, fz),
		Vector3(0.06, h, 0.14), _frame)
	_add_box("%s_Win_Center" % tag, Vector3(x + w * 0.5, sill + h * 0.5, fz),
		Vector3(0.035, h, 0.12), _frame)

	# 外挑窗台
	_add_box("%s_Win_Sill" % tag, Vector3(x + w * 0.5, sill - 0.05, z + outward * 0.10),
		Vector3(w + 0.20, 0.10, 0.26), _concrete)

	if add_glass:
		_add_box("%s_Win_Glass" % tag, Vector3(x + w * 0.5, sill + h * 0.5, z + outward * 0.01),
			Vector3(w - 0.08, h - 0.08, 0.025), _glass, false)


func _add_grille(center_x: float, sill_y: float, width: float, z: float, _outward: float) -> void:
	for i in 4:
		var gx := center_x - width * 0.5 + (width / 3.0) * i
		_add_box("SecurityBar_V", Vector3(gx, sill_y + 0.62, z),
			Vector3(0.025, 1.20, 0.025), _metal)
	for j in 3:
		_add_box("SecurityBar_H", Vector3(center_x, sill_y + 0.20 + j * 0.40, z),
			Vector3(width, 0.022, 0.022), _metal)


func _add_balcony(center_x: float, z: float, level_y: float, width: float,
		outward: float, tag: String) -> void:
	var bz := z + outward * 0.62
	_add_box(tag + "_Slab", Vector3(center_x, level_y + 0.06, bz),
		Vector3(width, 0.14, 1.18), _concrete)
	# 阳台栏板
	_add_box(tag + "_Rail_Top", Vector3(center_x, level_y + 1.02, bz + outward * 0.52),
		Vector3(width, 0.06, 0.06), _metal)
	for i in 6:
		var px := center_x - width * 0.5 + (width / 5.0) * i
		_add_box(tag + "_RailPost", Vector3(px, level_y + 0.55, bz + outward * 0.52),
			Vector3(0.035, 0.95, 0.035), _metal)
	_add_box(tag + "_Rail_Mid", Vector3(center_x, level_y + 0.55, bz + outward * 0.52),
		Vector3(width, 0.03, 0.03), _metal)
	# 阳台侧墙
	_add_box(tag + "_Side_W", Vector3(center_x - width * 0.5, level_y + 0.55, bz),
		Vector3(0.10, 1.10, 1.05), _concrete)
	_add_box(tag + "_Side_E", Vector3(center_x + width * 0.5, level_y + 0.55, bz),
		Vector3(0.10, 1.10, 1.05), _concrete)


func _add_ac(x: float, y: float, z: float, outward: float) -> void:
	var az := z + outward * 0.22
	_add_box("AC_Unit", Vector3(x, y, az), Vector3(0.78, 0.52, 0.34), _ac)
	_add_box("AC_Bracket_L", Vector3(x - 0.28, y - 0.28, az + outward * 0.10),
		Vector3(0.04, 0.22, 0.42), _metal)
	_add_box("AC_Bracket_R", Vector3(x + 0.28, y - 0.28, az + outward * 0.10),
		Vector3(0.04, 0.22, 0.42), _metal)
	_add_box("AC_Pipe", Vector3(x + 0.42, y - 0.08, z + outward * 0.06),
		Vector3(0.035, 1.0, 0.035), _metal)


# ---------------- 通用几何 ----------------

func _add_box(node_name: String, center: Vector3, size: Vector3, material: Material, cast: bool = true) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_exterior.add_child(mi)


func _add_box_rot(node_name: String, center: Vector3, size: Vector3, material: Material,
		rotation_degrees_value: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = center
	mi.rotation_degrees = rotation_degrees_value
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_exterior.add_child(mi)


func _add_collision_box(node_name: String, center: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.name = node_name
	collider.shape = shape
	collider.position = center
	_collision.add_child(collider)


func _add_collision_ramp(node_name: String, center: Vector3, size: Vector3, rot_x: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.name = node_name
	collider.shape = shape
	collider.position = center
	collider.rotation.x = rot_x
	_collision.add_child(collider)
