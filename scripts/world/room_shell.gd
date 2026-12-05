extends Node3D
## 户型白盒壳体（米制）。
## 外轮廓：7.828m × 11.45m，层高 3.0m；地面 Y=0。
## 墙体、承重柱、地面为基础结构，不缩放；后续可整体导出到 Blender 细化。
## 门窗只作为洞口/框处理：门洞 2.1m × 0.9m；窗台 0.9m、窗高 1.2m。

const OUTER_W := 7.828
const OUTER_D := 11.45
const WALL_H := 3.0
const EXT := 0.24
const INT := 0.12
const DOOR_H := 2.10
const DOOR_W := 0.90
const SILL_H := 0.90
const WINDOW_H := 1.20

const LIVING_FLOOR_ALBEDO := preload("res://assets/textures/wood/living_oak_ambientcg.png")
const LIVING_FLOOR_NORMAL := preload("res://assets/textures/pbr/WoodFloor051/normal.jpg")
const LIVING_FLOOR_ROUGH := preload("res://assets/textures/pbr/WoodFloor051/rough.jpg")
const LIVING_FLOOR_AO := preload("res://assets/textures/pbr/WoodFloor051/ao.jpg")

const WALL_ALBEDO := preload("res://assets/textures/pbr/PaintedPlaster004/albedo_warm_offwhite.png")
const WALL_NORMAL := preload("res://assets/textures/pbr/PaintedPlaster004/normal.jpg")
const WALL_ROUGH := preload("res://assets/textures/pbr/PaintedPlaster004/roughness.png")
const WALL_AO := preload("res://assets/textures/pbr/PaintedPlaster004/ao.png")

const DUSK_HDR := preload("res://assets/hdri/dusk_retrospect_2k.hdr")

var _arch: Node3D
var _openings: Node3D
var _structure: Node3D
var _lights: Node3D
var _materials: Dictionary = {}
var _env: Environment
var _sun: DirectionalLight3D


func _ready() -> void:
	_make_materials()
	_arch = _make_group("Architecture")
	_openings = _make_group("Openings")
	_structure = _make_group("Structure")
	_lights = _make_group("Lighting")
	_build_floor()
	_build_living_floor_surface()
	_build_ceiling()
	_build_walls()
	_build_columns()
	_build_lighting()
	GameSettings.setting_changed.connect(_on_setting_changed)
	_apply_shadow_settings()
	Music.stop(2.0)


func _on_setting_changed(key: String, _value: Variant) -> void:
	if key == "shadow_quality" or key == "ssao_strength" or key == "quality":
		_apply_shadow_settings()


func _make_group(group_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = group_name
	add_child(node)
	return node


func _make_materials() -> void:
	_materials["wall"] = _make_wall_material()
	_materials["structure"] = _mat(Color(0.62, 0.59, 0.53), 0.92)
	_materials["wood"] = _mat(Color(0.55, 0.43, 0.31), 0.88)
	_materials["wood_light"] = _mat(Color(0.66, 0.56, 0.44), 0.9)
	_materials["tile"] = _mat(Color(0.72, 0.71, 0.66), 0.82)
	_materials["hall"] = _mat(Color(0.62, 0.60, 0.54), 0.9)
	_materials["ceiling"] = _mat(Color(0.92, 0.90, 0.85), 0.98)
	_materials["frame"] = _mat(Color(0.25, 0.19, 0.15), 0.7)
	_materials["glass"] = _glass()


func _make_wall_material() -> StandardMaterial3D:
	# 普通家装乳胶漆：暖米白、极弱肌理、哑光。使用 triplanar 避免墙体 UV 拉伸。
	var wall := StandardMaterial3D.new()
	wall.albedo_texture = WALL_ALBEDO
	wall.albedo_color = Color(1.0, 1.0, 1.0)
	wall.normal_enabled = true
	wall.normal_texture = WALL_NORMAL
	wall.normal_scale = 0.36
	wall.roughness_texture = WALL_ROUGH
	wall.roughness = 0.9
	wall.ao_enabled = true
	wall.ao_texture = WALL_AO
	wall.metallic = 0.0
	wall.uv1_triplanar = true
	wall.uv1_scale = Vector3(0.55, 0.55, 0.55)
	wall.uv1_triplanar_sharpness = 4.0
	wall.texture_repeat = true
	wall.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return wall


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.72, 0.82, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.15
	return m


func _material(key: String) -> Material:
	return _materials[key] as Material


# ---------------- 地面 / 天花 ----------------

func _build_floor() -> void:
	# L 形楼板：北侧左侧退台 600mm
	_add_box(_arch, "Floor_Base_Upper",
		Vector3((0.60 + OUTER_W) * 0.5, -0.06, 3.72 * 0.5),
		Vector3(OUTER_W - 0.60, 0.12, 3.72), _material("tile"), true)
	_add_box(_arch, "Floor_Base_Lower",
		Vector3(OUTER_W * 0.5, -0.06, (3.72 + OUTER_D) * 0.5),
		Vector3(OUTER_W, 0.12, OUTER_D - 3.72), _material("tile"), true)

	_floor_rect("Floor_Bedroom2", 0.84, 3.34, 0.24, 3.60, "wood")
	_floor_rect("Floor_Bathroom", 0.24, 2.10, 3.72, 5.94, "tile")
	_floor_rect("Floor_Hall", 2.22, 3.70, 3.72, 6.06, "hall")
	_floor_rect("Floor_Master", 0.24, 3.46, 6.06, 10.85, "wood")
	_floor_rect("Floor_Living", 3.70, OUTER_W - EXT, 0.24, 11.21, "wood_light")


func _floor_rect(node_name: String, x1: float, x2: float, z1: float, z2: float, key: String) -> void:
	_add_box(_arch, node_name,
		Vector3((x1 + x2) * 0.5, 0.012, (z1 + z2) * 0.5),
		Vector3(x2 - x1, 0.024, z2 - z1), _material(key), false)


func _build_living_floor_surface() -> void:
	# 客餐厅木地板：使用 ambientCG 的 WoodFloor051（CC0）。
	# 旋转 90° 让长板沿进深方向；UV 平铺后单板宽约 0.09m。
	var oak := StandardMaterial3D.new()
	oak.albedo_texture = LIVING_FLOOR_ALBEDO
	oak.albedo_color = Color(1.0, 1.0, 1.0)
	oak.normal_enabled = true
	oak.normal_texture = LIVING_FLOOR_NORMAL
	oak.normal_scale = 0.85
	oak.roughness_texture = LIVING_FLOOR_ROUGH
	oak.roughness = 1.0
	oak.ao_enabled = true
	oak.ao_texture = LIVING_FLOOR_AO
	oak.metallic = 0.0
	oak.uv1_scale = Vector3(2.0, 2.7, 1.0)
	oak.texture_repeat = true
	oak.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mesh := PlaneMesh.new()
	mesh.size = Vector2(11.21 - 0.24, OUTER_W - EXT - 3.70)
	var surface := MeshInstance3D.new()
	surface.name = "Floor_Living_Oak"
	surface.mesh = mesh
	surface.material_override = oak
	surface.position = Vector3((3.70 + (OUTER_W - EXT)) * 0.5, 0.0245, (0.24 + 11.21) * 0.5)
	surface.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_arch.add_child(surface)


func _build_ceiling() -> void:
	_add_box(_arch, "Ceiling_Upper",
		Vector3((0.60 + OUTER_W) * 0.5, WALL_H + 0.05, 3.72 * 0.5),
		Vector3(OUTER_W - 0.60, 0.10, 3.72), _material("ceiling"), false)
	_add_box(_arch, "Ceiling_Lower",
		Vector3(OUTER_W * 0.5, WALL_H + 0.05, (3.72 + OUTER_D) * 0.5),
		Vector3(OUTER_W, 0.10, OUTER_D - 3.72), _material("ceiling"), false)


# ---------------- 墙体 ----------------

func _build_walls() -> void:
	# 外墙
	_wall_h(EXT * 0.5, 0.60, OUTER_W, EXT, [
		_window(1.30, 2.80),
		_window(4.30, 5.50),
		_window(5.90, 6.90),
	], "Wall_North")

	_wall_h(OUTER_D - EXT * 0.5, 0.0, OUTER_W, EXT, [
		_window(0.80, 2.80),
		_window(4.50, 6.90),
	], "Wall_South")

	_wall_v(OUTER_W - EXT * 0.5, 0.0, OUTER_D, EXT, [
		_door(5.40, 6.30),
	], "Wall_East")

	# 西侧 600 退台
	_wall_v(0.60 + EXT * 0.5, 0.0, 3.72, EXT, [], "Wall_West_Upper")
	_wall_v(EXT * 0.5, 3.72, OUTER_D, EXT, [], "Wall_West_Lower")
	_wall_h(3.66, 0.0, 0.84, INT, [], "Wall_West_Step_Return")

	# 次卧南墙（门洞 0.9m）
	_wall_h(3.66, 0.84, 3.70, INT, [
		_door(2.58, 3.48),
	], "Wall_Bedroom2_South")

	# 次卧与客餐厅之间的墙
	_wall_v(3.40, 0.24, 3.72, INT, [], "Wall_Bedroom2_East")

	# 卫生间东墙（门洞 0.9m）
	_wall_v(2.16, 3.72, 5.94, INT, [
		_door(4.30, 5.20),
	], "Wall_Bathroom_East")

	# 卫生间南墙 / 主卧北墙
	_wall_h(6.00, 0.24, 3.70, INT, [], "Wall_Bathroom_South")

	# 主卧东墙（门洞 0.9m）
	_wall_v(3.58, 6.06, 10.85, 0.24, [
		_door(6.45, 7.35),
	], "Wall_Master_East")

	# 主卧南墙（窗）
	_wall_h(10.91, 0.0, 3.70, EXT, [
		_window(0.80, 2.80),
	], "Wall_Master_South")

	# 主卧南侧与客餐厅南侧之间的短墙收口
	_wall_v(3.58, 10.85, 11.21, 0.24, [], "Wall_Master_Living_Return")

	# 窗框 / 玻璃
	_add_window_h(EXT * 0.5, 1.30, 2.80, "Window_North_Bedroom2")
	_add_window_h(EXT * 0.5, 4.30, 5.50, "Window_North_Living_A")
	_add_window_h(EXT * 0.5, 5.90, 6.90, "Window_North_Living_B")
	_add_window_h(OUTER_D - EXT * 0.5, 0.80, 2.80, "Window_South_Master")
	_add_window_h(OUTER_D - EXT * 0.5, 4.50, 6.90, "Window_South_Living")
	_add_window_h(10.91, 0.80, 2.80, "Window_South_Master_Bay")

	# 门框
	_add_door_frame_h(3.66, 2.58, 3.48, "DoorFrame_Bedroom2")
	_add_door_frame_v(2.16, 4.30, 5.20, "DoorFrame_Bathroom")
	_add_door_frame_v(3.58, 6.45, 7.35, "DoorFrame_Master")
	_add_door_frame_v(OUTER_W - EXT * 0.5, 5.40, 6.30, "DoorFrame_Entry")


func _window(start: float, end: float) -> Dictionary:
	return {"start": start, "end": end, "bottom": SILL_H, "top": SILL_H + WINDOW_H}


func _door(start: float, end: float) -> Dictionary:
	return {"start": start, "end": end, "bottom": 0.0, "top": DOOR_H}


func _wall_h(z: float, x1: float, x2: float, thickness: float, openings: Array, label: String) -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["start"]) < float(b["start"]))
	var cursor := x1
	var index := 1
	for op: Dictionary in sorted:
		var a := float(op["start"])
		var b := float(op["end"])
		var bottom := float(op.get("bottom", 0.0))
		var top := float(op.get("top", DOOR_H))
		if a > cursor:
			_add_wall_box("%s_%02d" % [label, index], (cursor + a) * 0.5, z, a - cursor, thickness, 0.0, WALL_H)
			index += 1
		if bottom > 0.0:
			_add_wall_box("%s_Sill_%02d" % [label, index], (a + b) * 0.5, z, b - a, thickness, 0.0, bottom)
			index += 1
		if top < WALL_H:
			_add_wall_box("%s_Lintel_%02d" % [label, index], (a + b) * 0.5, z, b - a, thickness, top, WALL_H)
			index += 1
		cursor = b
	if cursor < x2:
		_add_wall_box("%s_%02d" % [label, index], (cursor + x2) * 0.5, z, x2 - cursor, thickness, 0.0, WALL_H)


func _wall_v(x: float, z1: float, z2: float, thickness: float, openings: Array, label: String) -> void:
	var sorted := openings.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["start"]) < float(b["start"]))
	var cursor := z1
	var index := 1
	for op: Dictionary in sorted:
		var a := float(op["start"])
		var b := float(op["end"])
		var bottom := float(op.get("bottom", 0.0))
		var top := float(op.get("top", DOOR_H))
		if a > cursor:
			_add_wall_box_z("%s_%02d" % [label, index], x, (cursor + a) * 0.5, thickness, a - cursor, 0.0, WALL_H)
			index += 1
		if bottom > 0.0:
			_add_wall_box_z("%s_Sill_%02d" % [label, index], x, (a + b) * 0.5, thickness, b - a, 0.0, bottom)
			index += 1
		if top < WALL_H:
			_add_wall_box_z("%s_Lintel_%02d" % [label, index], x, (a + b) * 0.5, thickness, b - a, top, WALL_H)
			index += 1
		cursor = b
	if cursor < z2:
		_add_wall_box_z("%s_%02d" % [label, index], x, (cursor + z2) * 0.5, thickness, z2 - cursor, 0.0, WALL_H)


func _add_wall_box(node_name: String, x: float, z: float, length: float, thickness: float, y0: float, y1: float) -> void:
	if length <= 0.001 or y1 <= y0:
		return
	_add_box(_arch, node_name, Vector3(x, (y0 + y1) * 0.5, z),
		Vector3(length, y1 - y0, thickness), _material("wall"), true)


func _add_wall_box_z(node_name: String, x: float, z: float, thickness: float, length: float, y0: float, y1: float) -> void:
	if length <= 0.001 or y1 <= y0:
		return
	_add_box(_arch, node_name, Vector3(x, (y0 + y1) * 0.5, z),
		Vector3(thickness, y1 - y0, length), _material("wall"), true)


# ---------------- 门窗构件 ----------------

func _add_window_h(z: float, x1: float, x2: float, label: String) -> void:
	var w := x2 - x1
	var h := WINDOW_H
	var cy := SILL_H + h * 0.5
	var cx := (x1 + x2) * 0.5
	_add_box(_openings, label + "_Glass", Vector3(cx, cy, z),
		Vector3(w, h, 0.025), _material("glass"), false)

	# 窗框只做薄边，贴着墙体，不抢比例
	var f := _material("frame")
	_add_box(_openings, label + "_Frame_Top", Vector3(cx, SILL_H + h - 0.03, z),
		Vector3(w + 0.08, 0.06, 0.08), f, true)
	_add_box(_openings, label + "_Frame_Bottom", Vector3(cx, SILL_H + 0.03, z),
		Vector3(w + 0.08, 0.06, 0.08), f, true)
	_add_box(_openings, label + "_Frame_Left", Vector3(x1 + 0.03, cy, z),
		Vector3(0.06, h, 0.08), f, true)
	_add_box(_openings, label + "_Frame_Right", Vector3(x2 - 0.03, cy, z),
		Vector3(0.06, h, 0.08), f, true)
	_add_box(_openings, label + "_Frame_Center", Vector3(cx, cy, z),
		Vector3(0.05, h, 0.08), f, true)


func _add_door_frame_h(z: float, x1: float, x2: float, label: String) -> void:
	var f := _material("frame")
	# 边框略微压进墙体与地面，避免与墙面/楼板共面闪烁。
	_add_box(_openings, label + "_Frame_Left", Vector3(x1 + 0.035, DOOR_H * 0.5 + 0.015, z),
		Vector3(0.08, DOOR_H - 0.03, 0.07), f, true)
	_add_box(_openings, label + "_Frame_Right", Vector3(x2 - 0.035, DOOR_H * 0.5 + 0.015, z),
		Vector3(0.08, DOOR_H - 0.03, 0.07), f, true)
	_add_box(_openings, label + "_Frame_Top", Vector3((x1 + x2) * 0.5, DOOR_H - 0.04, z),
		Vector3(x2 - x1, 0.08, 0.07), f, true)


func _add_door_frame_v(x: float, z1: float, z2: float, label: String) -> void:
	var f := _material("frame")
	_add_box(_openings, label + "_Frame_Left", Vector3(x, DOOR_H * 0.5 + 0.015, z1 + 0.035),
		Vector3(0.07, DOOR_H - 0.03, 0.08), f, true)
	_add_box(_openings, label + "_Frame_Right", Vector3(x, DOOR_H * 0.5 + 0.015, z2 - 0.035),
		Vector3(0.07, DOOR_H - 0.03, 0.08), f, true)
	_add_box(_openings, label + "_Frame_Top", Vector3(x, DOOR_H - 0.04, (z1 + z2) * 0.5),
		Vector3(0.07, 0.08, z2 - z1), f, true)


# ---------------- 承重柱 ----------------

func _build_columns() -> void:
	# 平面图黑色块对应的结构柱，统一 240mm 见方；只做结构占位，不做装饰
	_add_column("Column_NW", 0.72, 0.12)
	_add_column("Column_N_Center", 3.58, 0.12)
	_add_column("Column_NE", OUTER_W - 0.12, 0.12)
	_add_column("Column_W_Step", 0.12, 3.66)
	_add_column("Column_SW", 0.12, OUTER_D - 0.12)
	_add_column("Column_S_Center", 3.58, OUTER_D - 0.12)
	_add_column("Column_SE", OUTER_W - 0.12, OUTER_D - 0.12)
	_add_column("Column_Center_South", 3.58, 6.00)


func _add_column(node_name: String, x: float, z: float) -> void:
	# 立柱略小于墙厚，避免与墙面共面产生 z-fighting。
	_add_box(_structure, node_name, Vector3(x, WALL_H * 0.5, z),
		Vector3(0.22, WALL_H, 0.22), _material("structure"), true)


# ---------------- 灯光 ----------------

func _build_lighting() -> void:
	_env = Environment.new()
	var env := _env

	# 固定黄昏：程序化天空同时负责背景、环境光和反射，不再使用室内补光。
	var sky_mat := PanoramaSkyMaterial.new()
	sky_mat.panorama = DUSK_HDR
	sky_mat.energy_multiplier = 0.65
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_1024
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3.ZERO
	env.background_energy_multiplier = 0.70
	# 无窗墙面只吃偏冷的环境填充；暖色只由经过窗洞的太阳光产生。
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_sky_contribution = 0.0
	env.ambient_light_color = Color(0.40, 0.46, 0.54)
	env.ambient_light_energy = 1.25
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	# 轻空气透视：远处楼体偏淡蓝灰、对比度变低，近处保持清晰。
	env.fog_enabled = true
	env.fog_light_color = Color(0.47, 0.52, 0.60)
	env.fog_light_energy = 0.55
	env.fog_density = 0.008
	env.fog_aerial_perspective = 0.15
	env.fog_sun_scatter = 0.18
	env.fog_sky_affect = 0.0
	# 体积雾只在楼梯间的 FogVolume 里生效；全局密度保持为零。
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.001
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 32.0
	env.volumetric_fog_detail_spread = 1.6
	env.volumetric_fog_ambient_inject = 0.12
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.volumetric_fog_temporal_reprojection_amount = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_strength = 0.90
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.0

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_lights.add_child(world_env)

	# 低角度夕阳从南侧窗进入；阴影方向与天空中的太阳位置一致。
	var sun_dir := Vector3(-0.24, 0.14, 0.962).normalized()
	_sun = DirectionalLight3D.new()
	_sun.name = "Sun"
	_sun.light_color = Color(1.0, 0.80, 0.62)
	_sun.light_energy = 4.80
	_sun.shadow_enabled = true
	_lights.add_child(_sun)
	_sun.look_at(-sun_dir, Vector3.UP)


func _apply_shadow_settings() -> void:
	if _sun != null:
		var q := clampi(GameSettings.shadow_quality, 0, 3)
		_sun.shadow_enabled = q > 0
		_sun.shadow_opacity = 1.0
		# 两级级联兼顾近处接触和远处柔化，避免高分辨率多级阴影占用过大。
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance = 45.0
		_sun.directional_shadow_split_1 = 0.14
		_sun.directional_shadow_blend_splits = true
		_sun.light_angular_distance = 0.18
		match q:
			0:
				_sun.shadow_blur = 0.25
				_sun.shadow_bias = 0.08
				_sun.shadow_normal_bias = 2.4
			1:
				_sun.shadow_blur = 0.40
				_sun.shadow_bias = 0.035
				_sun.shadow_normal_bias = 1.1
			2:
				_sun.shadow_blur = 0.60
				_sun.shadow_bias = 0.035
				_sun.shadow_normal_bias = 0.85
			_:
				_sun.shadow_blur = 0.80
				_sun.shadow_bias = 0.025
				_sun.shadow_normal_bias = 0.65

	# 不再有 Omni；阴影统一来自低角度太阳。
	for child in _lights.get_children():
		if child is OmniLight3D:
			var omni := child as OmniLight3D
			omni.shadow_enabled = GameSettings.shadow_quality > 0
			omni.shadow_blur = 1.2 if GameSettings.shadow_quality >= 2 else 0.7
			omni.shadow_bias = 0.05
			omni.shadow_normal_bias = 1.2

	if _env != null:
		var q := clampi(GameSettings.shadow_quality, 0, 3)
		var strength := clampf(GameSettings.ssao_strength / 100.0, 0.0, 1.0)
		_env.ssao_enabled = strength > 0.0
		# 更小半径 + 更高对比，强化墙角、踏步接缝和门框底部的接触暗部。
		_env.ssao_intensity = clampf(2.0 + strength * 3.0, 2.0, 4.0)
		_env.ssao_radius = 0.62 + 0.08 * q
		_env.ssao_power = 1.65
		_env.ssao_detail = 0.60
		_env.ssao_horizon = 0.04
		_env.ssao_sharpness = 0.98
		_env.ssao_light_affect = 0.38


func _add_omni(node_name: String, pos: Vector3, energy: float) -> void:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_energy = energy
	light.light_color = Color(1.0, 0.88, 0.72)
	light.omni_range = 5.0
	light.shadow_enabled = true
	light.shadow_blur = 1.2
	light.shadow_bias = 0.05
	light.shadow_normal_bias = 1.2
	_lights.add_child(light)


# ---------------- 通用几何 ----------------

func _add_box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, material: Material, solid: bool) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = center
	parent.add_child(mesh_instance)

	if solid:
		var body := StaticBody3D.new()
		body.name = node_name + "_Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = center
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		parent.add_child(body)
	return mesh_instance
