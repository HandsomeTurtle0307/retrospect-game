extends Node3D
## 家：两室两厅一厨一卫 + 家政间 + 储藏间。设计基准 10.8 × 8.4 m（约 95㎡），
## PLAN_SCALE_X 2.45 × PLAN_SCALE_Z 2.5：地块 26.5 × 21.0 m；宽敞感 = PLAN_SCALE/OBJ_SCALE = 1.63 倍。
## 感知尺寸：门 1.2m 宽（入户 1.3）、门高 2.2、层高 3.3、窗台 0.9/顶 2.35（实际值 = 感知值 × OBJ_SCALE）。
##
## 尺寸参考真实 89~95㎡ 两居的户型图（房天下、网易样板间等公开资料）：
##   客厅开间 3.6~4.0m，主卧 3.6×4.0m，次卧 3.6×3.3m，
##   厨房 3.4×3.2m（U 型），卫生间 2.4×2.3m（干湿可分离），走廊净宽 1.1m，
##   门洞 0.9~1.0m，层高 2.8m，窗台 0.9m、窗顶 2.35m。
##
## 本轮**只建结构**：地面 / 天花 / 墙 / 门洞与门扇 / 窗洞与窗框 / 踢脚线。
## 不放任何家具 —— 先把"房子本身"做对。
##
## 三处容易做错的地方，这次都按规则生成：
##   1. 墙段被开洞切开，踢脚线只跟着实墙走，绝不横穿门口；
##   2. 门套四边包住洞口；门扇挂在合页枢轴上转 90°，比"贴一块板"可信；
##   3. 窗 = 窗台墙 + 窗楣 + 玻璃 + 窗框，不是通到顶的白洞。

const WALL_H := 5.4
const WALL_T := 0.18
const DOOR_H := 3.3
const OPEN_HEAD := 3.75  # 通口顶高：比门高，减少"大梁"感
const WIN_SILL := 1.35
const WIN_HEAD := 3.525
const SKIRT_H := 0.135
const SKIRT_OUT := 0.039
const EPS := 0.001

# 平面扩张系数：房间/墙/走廊整体放大，但门窗宽度与层高保持真实尺寸不变。
# 1.3 → 地块 10.8×8.4 变为 14.0×10.9（建面约 95 → 153㎡）。改这一个数即可整体缩放。
const PLAN_SCALE_X := 2.45  # 平面扩感系数：房子相对人/家具的放大倍率（观感第一）
const PLAN_SCALE_Z := 2.5
# 物件基准缩放（家具/门高/层高/眼高）：固定 1.5，不随平面走——
# PLAN_SCALE / OBJ_SCALE 的比值就是"房间相对人的宽敞倍率"
const OBJ_SCALE := 1.5

# 地块：x 0~10.8（东西），z 0~8.4（南北），z=8.4 是入户门所在的南墙
const ROOMS := [
	{"name": "second", "rect": Rect2(0.0, 0.0, 3.6, 3.1)},
	{"name": "bath", "rect": Rect2(3.6, 1.0, 3.8, 2.1)},  # 卫生间（家政间已并入）
	{"name": "shaft", "rect": Rect2(3.6, 0.0, 3.8, 1.0)},
	{"name": "corridor", "rect": Rect2(0.0, 3.1, 7.4, 1.6)},
	{"name": "master", "rect": Rect2(0.0, 4.7, 3.6, 3.7)},
	{"name": "living", "rect": Rect2(3.6, 4.7, 3.8, 3.7)},
	{"name": "dining", "rect": Rect2(7.4, 5.4, 3.4, 3.0)},
	{"name": "entry", "rect": Rect2(8.5, 8.4, 2.9, 1.3)},   # 门斗式玄关（外凸）
	{"name": "kitchen", "rect": Rect2(7.4, 2.2, 3.4, 3.2)},
	{"name": "storage", "rect": Rect2(7.4, 0.0, 3.4, 2.2)},
]

# openings：at 是从 from 端算起的区间（米）；swing 决定门往哪一侧开
const WALLS := [
	# ---- 外墙 ----
	{"from": Vector2(0, 0), "to": Vector2(10.8, 0), "openings": [
		{"type": "window", "at": [1.7, 3.5]},
		{"type": "window", "at": [8.2, 9.8]}]},
	{"from": Vector2(0, 8.4), "to": Vector2(10.8, 8.4), "openings": [
		{"type": "open", "at": [9.4, 10.7]}]},  # 通往玄关的门斗通道
	{"from": Vector2(0, 0), "to": Vector2(0, 8.4), "openings": [
		{"type": "window", "at": [6.0, 7.6]}]},
	{"from": Vector2(10.8, 0), "to": Vector2(10.8, 8.4), "openings": [
		{"type": "window", "at": [4.0, 5.6]},
		{"type": "window", "at": [6.4, 8.0]}]},

	# ---- 北侧：次卧 / 卫生间隔墙（家政间已并入卫生间）----
	{"from": Vector2(3.6, 0), "to": Vector2(3.6, 3.1), "openings": []},
	{"from": Vector2(0, 3.1), "to": Vector2(7.4, 3.1), "openings": [
		{"type": "door", "at": [0.75, 1.95], "swing": -1, "hinge": -1},  # 次卧门（铰链东端，门扇平靠东墙）
		{"type": "door", "at": [4.2, 5.4], "swing": -1, "hinge": -1}]},  # 卫生间门（铰链东端）

	# ---- 中部：走廊与客厅之间的大开口 ----
	{"from": Vector2(3.6, 4.7), "to": Vector2(7.4, 4.7), "openings": [
		{"type": "open", "at": [1.1, 3.1]}]},

	# ---- 主卧北墙（门开向主卧）----
	{"from": Vector2(0, 4.7), "to": Vector2(3.6, 4.7), "openings": [
		{"type": "door", "at": [2.25, 3.45], "swing": 1}]},  # 主卧门

	# ---- 主卧与客厅的隔墙（实墙）----
	{"from": Vector2(3.6, 4.7), "to": Vector2(3.6, 8.4), "openings": []},

	# ---- 东排房间（储藏/厨房）的西墙 ----
	{"from": Vector2(7.4, 0), "to": Vector2(7.4, 4.7), "openings": []},

	# ---- 客厅与餐厅之间：宽通口，客餐厅一体 ----
	{"from": Vector2(7.4, 4.7), "to": Vector2(7.4, 8.4), "openings": [
		{"type": "open", "at": [1.4, 3.6]}]},

	# ---- 餐厅与厨房 ----
	{"from": Vector2(7.4, 5.4), "to": Vector2(10.8, 5.4), "openings": [
		{"type": "door", "at": [0.35, 1.55], "swing": -1, "hinge": -1}]},
	{"from": Vector2(7.4, 2.2), "to": Vector2(10.8, 2.2), "openings": [
		{"type": "door", "at": [1.4, 2.6], "swing": 1}]},            # 储藏间门（从厨房进）

	# ---- 门斗玄关（南墙外凸小盒）----
	{"from": Vector2(8.5, 8.4), "to": Vector2(8.5, 9.7), "openings": []},
	{"from": Vector2(10.8, 8.4), "to": Vector2(11.4, 8.4), "openings": []},  # 封东北角（玄关超出地块的部分）
	{"from": Vector2(11.4, 8.4), "to": Vector2(11.4, 9.7), "openings": []},
	{"from": Vector2(8.5, 9.7), "to": Vector2(11.4, 9.7), "openings": [
		{"type": "door", "at": [1.3, 2.6], "swing": -1, "closed": true}]},  # 入户门（关闭：门外是世界未做的虚空）
]

var _mat_wall: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_tile: StandardMaterial3D
var _mat_kitchen_tile: StandardMaterial3D
var _mat_wood: StandardMaterial3D
var _mat_white: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_fabric: StandardMaterial3D
var _mat_screen: StandardMaterial3D
var _mat_cardboard: StandardMaterial3D
var _mat_porcelain: StandardMaterial3D
var _mat_curtain: StandardMaterial3D
var _mat_plastic: StandardMaterial3D
var _mat_detergent: StandardMaterial3D
var _mat_plastic_old: StandardMaterial3D
var _mat_shower_glass: StandardMaterial3D
var _mat_lamp: StandardMaterial3D
var _mat_ceil: StandardMaterial3D
var _bed2_holder: Node3D
var _bed1_holder: Node3D
var _ext_facades: Array[StandardMaterial3D] = []
var _ext_glass_dark: StandardMaterial3D
var _ext_lit: Array[StandardMaterial3D] = []
var _ext_cloth: Array[StandardMaterial3D] = []
var _ext_frame_mat: StandardMaterial3D


func _ready() -> void:
	Music.stop()  # 进入游玩场景：菜单音乐淡出
	_make_materials()
	_build_floors()
	_build_walls()
	_build_lights()
	_build_furniture()
	_build_curtain_placements()
	_build_wainscot()
	_build_exterior()
	_build_clutter()


# ---------------- 材质 ----------------

func _make_materials() -> void:
	_mat_wall = _pbr2("Plaster003", Color(0.91, 0.86, 0.78), 0.3, 0.08)
	_mat_wall.roughness = 0.85  # 亚光乳胶漆
	_mat_floor = _pbr2("WoodFloor051", Color(0.80, 0.74, 0.68), 0.55, 0.7)
	_mat_floor.roughness = 0.72
	_mat_tile = _pbr2("Tiles141", Color(1.0, 0.99, 0.96), 0.7, 0.6)
	_mat_tile.roughness = 0.72
	_mat_kitchen_tile = _pbr2("Tiles138", Color(0.98, 0.96, 0.92), 0.6, 0.6)
	_mat_kitchen_tile.roughness = 0.75
	_mat_ceil = _pbr2("Plaster003", Color(0.94, 0.93, 0.91), 0.15, 0.12)

	# 外部居民区材质（每栋楼 = 不同 facade 纹理 × 独立色调）
	for i in range(1, 5):
		var fm := _pbr2("exterior/facade_%d" % i, Color(1, 1, 1), 0.25, 0.35)
		# 极弱天光自发光：背光楼面的风化纹理仍可读（不改变实体模型/光照方向）
		fm.emission_enabled = true
		fm.emission = Color(0.32, 0.3, 0.27)
		fm.emission_energy_multiplier = 0.35
		_ext_facades.append(fm)
	_ext_glass_dark = _solid(Color(0.10, 0.12, 0.15), 0.2)
	_ext_glass_dark.metallic = 0.3
	_ext_lit = [
		_solid(Color(1.0, 0.8, 0.52), 0.9),
		_solid(Color(0.85, 0.88, 1.0), 0.9),
		_solid(Color(1.0, 0.9, 0.7), 0.9),
	]
	for m in _ext_lit:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = [1.7, 1.2, 0.8][ _ext_lit.find(m) ]
	_ext_cloth = [
		_solid(Color(0.52, 0.58, 0.66), 0.95),
		_solid(Color(0.66, 0.5, 0.48), 0.95),
		_solid(Color(0.78, 0.76, 0.72), 0.95),
	]
	_ext_frame_mat = _solid(Color(0.62, 0.6, 0.56), 0.85)

	_mat_fabric = _pbr2("Fabric087", Color(0.9, 0.88, 0.84), 2.0, 0.6)
	_mat_fabric.roughness = 0.95
	_mat_screen = _solid(Color(0.07, 0.075, 0.08), 0.15)
	_mat_cardboard = _pbr2("Cardboard002", Color(0.95, 0.92, 0.88), 1.2, 0.5)
	# 家具木（旧木柜/门/桌）：中棕带木节
	_mat_wood = _pbr2("Wood098", Color(0.92, 0.9, 0.87), 0.5, 0.55)
	_mat_wood.roughness = 0.8
	# 瓷器（洁具）：细微水渍擦痕
	_mat_porcelain = _pbr("porcelain", Color(0.97, 0.97, 0.96), 0.8, 0.05)
	_mat_porcelain.roughness = 0.16
	_mat_porcelain.metallic_specular = 0.6
	# 白色织物（床垫/枕头/毛巾/座圈）：米白细织纹
	_mat_white = _pbr2("Fabric081C", Color(0.93, 0.92, 0.90), 3.0, 0.25)
	_mat_white.roughness = 0.95
	# 窗帘：米白布
	_mat_curtain = _pbr2("Fabric081C", Color(0.96, 0.92, 0.84), 2.2, 0.35)
	_mat_curtain.roughness = 0.95
	_mat_plastic = _solid(Color(0.87, 0.87, 0.85, 0.72), 0.55)
	_mat_plastic.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_detergent = _solid(Color(0.45, 0.6, 0.56, 0.85), 0.5)
	_mat_detergent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_plastic_old = _pbr2("porcelain", Color(0.88, 0.84, 0.72), 1.5, 0.05)
	_mat_plastic_old.roughness = 0.55
	_mat_porcelain = _solid(Color(0.93, 0.93, 0.92), 0.25)
	_mat_shower_glass = _solid(Color(0.85, 0.88, 0.92, 0.22), 0.08)
	_mat_shower_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_shower_glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_wood = _textured("wood_grain", Color(0.84, 0.81, 0.76), 0.55, 2.6, 0.22)
	_mat_white = _textured("linen", Color(0.97, 0.96, 0.93), 0.9, 3.0, 0.12)
	_mat_metal = _pbr2("Metal049A", Color(0.8, 0.8, 0.82), 1.0, 0.6)
	if ResourceLoader.exists("res://assets/textures/pbr/Metal049A/metal.jpg"):
		_mat_metal.metallic_texture = load("res://assets/textures/pbr/Metal049A/metal.jpg")
		_mat_metal.metallic = 1.0
		_mat_metal.roughness = 0.8

	_mat_lamp = _solid(Color(0.96, 0.93, 0.87), 0.9)
	_mat_lamp.emission_enabled = true
	_mat_lamp.emission = Color(1.0, 0.88, 0.70)
	_mat_lamp.emission_energy_multiplier = 1.2

	# 窗玻璃：统一透明材质，轻微反射，不做发光白洞
	_mat_glass = _solid(Color(0.80, 0.85, 0.90, 0.15), 0.08)
	_mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass.metallic = 0.08
	_mat_glass.metallic_specular = 0.5
	_mat_glass.cull_mode = BaseMaterial3D.CULL_DISABLED


func _pbr2(folder: String, tint: Color, uv_scale: float, normal_scale: float = 0.6) -> StandardMaterial3D:
	# ambientCG 2K-JPG 布局：assets/textures/pbr/<folder>/{albedo,normal,rough}.jpg
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	var base := "res://assets/textures/pbr/%s/" % folder
	var albedo_path := base + "albedo.jpg"
	if not ResourceLoader.exists(albedo_path):
		push_warning("missing pbr set: " + base)
		return mat
	mat.albedo_texture = load(albedo_path)
	var normal_path := base + "normal.jpg"
	if ResourceLoader.exists(normal_path):
		mat.normal_enabled = true
		mat.normal_texture = load(normal_path)
		mat.normal_scale = normal_scale
	var rough_path := base + "rough.jpg"
	if ResourceLoader.exists(rough_path):
		mat.roughness_texture = load(rough_path)
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	var ao_path := base + "ao.jpg"
	if ResourceLoader.exists(ao_path):
		mat.ao_enabled = true
		mat.ao_texture = load(ao_path)
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
		mat.ao_light_affect = 0.25
	return mat


func _has_pbr(folder: String) -> bool:
	return ResourceLoader.exists("res://assets/textures/polyhaven/%s/diff_graded.jpg" % folder)


func _pbr(folder: String, tint: Color, uv_scale: float, normal_scale: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	if not _has_pbr(folder):
		return mat

	var base := "res://assets/textures/polyhaven/%s/" % folder
	mat.albedo_texture = load(base + "diff_graded.jpg")
	var nor: Texture2D = load(base + "nor.jpg")
	if nor != null:
		mat.normal_enabled = true
		mat.normal_texture = nor
		mat.normal_scale = normal_scale
	var rough: Texture2D = load(base + "rough.jpg")
	if rough != null:
		mat.roughness_texture = rough
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	return mat


func _textured(base_name: String, tint: Color, roughness: float,
		uv_scale: float, normal_strength: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = roughness
	var albedo: Texture2D = load("res://assets/textures/%s_albedo.png" % base_name)
	if albedo != null:
		mat.albedo_texture = albedo
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	var normal_path := "res://assets/textures/%s_normal.png" % base_name
	var normal_tex: Texture2D = load(normal_path) if ResourceLoader.exists(normal_path) else null
	if normal_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = normal_tex
		mat.normal_scale = normal_strength
	return mat


func _solid(color: Color, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


# ---------------- 地面与天花 ----------------

func _build_floors() -> void:
	for room in ROOMS:
		var rect: Rect2 = _scaled_rect(room["rect"])
		var cx := rect.position.x + rect.size.x * 0.5
		var cz := rect.position.y + rect.size.y * 0.5

		if room["name"] == "shaft":
			# 管道井：整块实体，从地到顶
			_add_box("shaft", Vector3(cx, WALL_H * 0.5, cz),
				Vector3(rect.size.x, WALL_H, rect.size.y), _mat_wall, true)
			continue

		var mat: Material = _mat_tile if room["name"] in ["bath", "kitchen"] else _mat_floor
		_add_box("floor_" + str(room["name"]), Vector3(cx, -0.05, cz),
			Vector3(rect.size.x, 0.1, rect.size.y), mat, true)
		_add_box("ceiling_" + str(room["name"]), Vector3(cx, WALL_H + 0.05, cz),
			Vector3(rect.size.x, 0.1, rect.size.y), _mat_ceil, false)


# ---------------- 墙与洞口 ----------------

func _build_walls() -> void:
	for wall in WALLS:
		_build_wall(wall)


func _build_wall(wall: Dictionary) -> void:
	var from := Vector2(wall["from"].x * PLAN_SCALE_X, wall["from"].y * PLAN_SCALE_Z)
	var to := Vector2(wall["to"].x * PLAN_SCALE_X, wall["to"].y * PLAN_SCALE_Z)
	var openings: Array = _scaled_openings(wall, from, to)

	var length := from.distance_to(to)
	var dir := (to - from) / length
	var horizontal: bool = absf(dir.x) > absf(dir.y)

	# 1) 实墙段：洞与洞之间
	var cursor := 0.0
	var spans: Array = []
	for opening in openings:
		var a: float = opening["at"][0]
		var b: float = opening["at"][1]
		if a - cursor > EPS:
			spans.append([cursor, a])
		cursor = b
	if length - cursor > EPS:
		spans.append([cursor, length])

	for span in spans:
		var s0: float = span[0]
		var s1: float = span[1]
		_build_wall_piece(from, dir, s0, s1, WALL_H, 0.0, horizontal)

	# 2) 洞口
	for opening in openings:
		var a: float = opening["at"][0]
		var b: float = opening["at"][1]
		var kind: String = opening.get("type", "door")
		var top := DOOR_H
		if kind == "window":
			top = WIN_HEAD
			# 窗台墙
			_build_wall_piece(from, dir, a, b, WIN_SILL, 0.0, horizontal)
			# 窗楣
			_build_wall_piece(from, dir, a, b, WALL_H - WIN_HEAD, WIN_HEAD, horizontal)
			_build_window(from, dir, a, b, horizontal)
		elif kind == "door":
			_build_wall_piece(from, dir, a, b, WALL_H - DOOR_H, DOOR_H, horizontal)
			_build_casing(from, dir, a, b, DOOR_H, horizontal)
			_build_door_leaf(from, dir, a, b, int(opening.get("swing", 1)), horizontal, \
			int(opening.get("hinge", 1)), bool(opening.get("closed", false)))
		else:  # open：只留上方墙体，不做门套不做门扇
			_build_wall_piece(from, dir, a, b, WALL_H - OPEN_HEAD, OPEN_HEAD, horizontal)


func _scaled_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.position.x * PLAN_SCALE_X, rect.position.y * PLAN_SCALE_Z,
		rect.size.x * PLAN_SCALE_X, rect.size.y * PLAN_SCALE_Z)


func _scaled_openings(wall: Dictionary, sfrom: Vector2, sto: Vector2) -> Array:
	# 开洞位置随墙段长度缩放；门/窗是"真实构件"，宽度不放大，只挪中心
	var unscaled_len: float = wall["from"].distance_to(wall["to"])
	var factor: float = sfrom.distance_to(sto) / unscaled_len
	var out := []
	for op in wall.get("openings", []):
		var a: float = op["at"][0] * factor
		var b: float = op["at"][1] * factor
		var kind: String = op.get("type", "door")
		# 门/窗：中心随墙段缩放，宽度保持感知尺寸（设计值 × OBJ_SCALE）
		var w := (float(op["at"][1]) - float(op["at"][0])) * OBJ_SCALE
		var cc := (a + b) * 0.5
		a = cc - w * 0.5
		b = cc + w * 0.5
		out.append({"type": kind, "at": [a, b], "swing": int(op.get("swing", 1)),
			"hinge": int(op.get("hinge", 1)), "closed": bool(op.get("closed", false))})
	return out


func _build_wall_piece(from: Vector2, dir: Vector2, s0: float, s1: float,
		height: float, base_y: float, horizontal: bool) -> void:
	var a: Vector2 = from + dir * s0
	var b: Vector2 = from + dir * s1
	var center: Vector2 = (a + b) * 0.5
	var seg_len: float = s1 - s0
	if seg_len <= EPS or height <= EPS:
		return

	var size := Vector3(seg_len, height, WALL_T) if horizontal else Vector3(WALL_T, height, seg_len)
	var pos := Vector3(center.x, base_y + height * 0.5, center.y)
	_add_box("wall", pos, size, _mat_wall, base_y < EPS)

	# 踢脚线：只贴在实墙、且只贴落地的那些
	if base_y < EPS and height > 1.0:
		var skirt_size := Vector3(seg_len, SKIRT_H, WALL_T + SKIRT_OUT * 2.0) if horizontal \
			else Vector3(WALL_T + SKIRT_OUT * 2.0, SKIRT_H, seg_len)
		_add_box("skirting", Vector3(center.x, SKIRT_H * 0.5, center.y), skirt_size, _mat_wood, false)


func _build_casing(from: Vector2, dir: Vector2, a: float, b: float,
		door_h: float, horizontal: bool) -> void:
	# 门套：只留两侧竖条（精简构件），比墙面略凸
	var jamb := 0.04 * OBJ_SCALE
	var depth := WALL_T + 0.02
	var p0: Vector2 = from + dir * a
	var p1: Vector2 = from + dir * b
	var mid: Vector2 = (p0 + p1) * 0.5
	var width: float = b - a

	if horizontal:
		_add_box("casing_l", Vector3(p0.x - jamb * 0.5, door_h * 0.5, p0.y),
			Vector3(jamb, door_h, depth), _mat_white, false)
		_add_box("casing_r", Vector3(p1.x + jamb * 0.5, door_h * 0.5, p1.y),
			Vector3(jamb, door_h, depth), _mat_white, false)
	else:
		_add_box("casing_l", Vector3(p0.x, door_h * 0.5, p0.y - jamb * 0.5),
			Vector3(depth, door_h, jamb), _mat_white, false)
		_add_box("casing_r", Vector3(p1.x, door_h * 0.5, p1.y + jamb * 0.5),
			Vector3(depth, door_h, jamb), _mat_white, false)


func _build_door_leaf(from: Vector2, dir: Vector2, a: float, b: float,
		swing: int, horizontal: bool, hinge_end: int = 1, closed: bool = false) -> void:
	# closed=true：入户门关上——一块嵌在门洞里的门板（门外是世界未做的虚空）。
	if closed:
		var width: float = b - a
		var mid: Vector2 = from + dir * ((a + b) * 0.5)
		var cpos := Vector3(mid.x, (DOOR_H - 0.03 * OBJ_SCALE) * 0.5, mid.y)
		var csize := Vector3(width, DOOR_H - 0.06 * OBJ_SCALE, 0.06 * OBJ_SCALE) \
			if horizontal else Vector3(0.06 * OBJ_SCALE, DOOR_H - 0.06 * OBJ_SCALE, width)
		_add_box("front_door", cpos, csize, _mat_wood, true)
		for py in [-0.22, 0.22]:
			var ppos := cpos + (Vector3(0, py * (DOOR_H - 0.06 * OBJ_SCALE), 0.04 * OBJ_SCALE) if horizontal \
				else Vector3(0.04 * OBJ_SCALE, py * (DOOR_H - 0.06 * OBJ_SCALE), 0))
			var psize := Vector3(width * 0.68, (DOOR_H - 0.06 * OBJ_SCALE) * 0.28, 0.012 * OBJ_SCALE) if horizontal \
				else Vector3(0.012 * OBJ_SCALE, (DOOR_H - 0.06 * OBJ_SCALE) * 0.28, width * 0.68)
			_add_box("front_panel", ppos, psize, _mat_wood, false)
		var hpos := cpos + (Vector3(width * 0.5 - 0.12 * OBJ_SCALE, -0.1 * OBJ_SCALE,
			(0.09 * OBJ_SCALE) * (1.0 if swing == -1 else -1.0)) if horizontal \
			else Vector3((0.09 * OBJ_SCALE) * (1.0 if swing == -1 else -1.0), -0.1 * OBJ_SCALE,
			width * 0.5 - 0.12 * OBJ_SCALE))
		_add_box("front_handle", hpos, Vector3(0.05, 0.05, 0.12) * OBJ_SCALE \
			if horizontal else Vector3(0.12, 0.05, 0.05) * OBJ_SCALE, _mat_metal, false)
		return
	# 以下为开启态：门扇打开后平靠在门洞旁的墙上（真实开门的常态）。
	# hinge_end = 1 铰链在起点端；-1 在终点端。
	var leaf_w: float = (b - a) - 0.03 * OBJ_SCALE
	var leaf_h := DOOR_H - 0.03 * OBJ_SCALE
	var hinge_t := b if hinge_end == -1 else a
	var hinge: Vector2 = from + dir * hinge_t

	# 门往房间哪一侧开：法线方向 = 墙面法线 * swing
	var normal := Vector2(-dir.y, dir.x) * float(swing)

	var pivot := Node3D.new()
	pivot.name = "door_pivot"
	pivot.position = Vector3(hinge.x + normal.x * (WALL_T * 0.5 + 0.05), 0.0,
		hinge.y + normal.y * (WALL_T * 0.5 + 0.05))
	# 局部 +X 指向：关闭态=从铰链横铺过门洞；开启态=平靠方向（背离门洞）
	if closed:
		pivot.rotation.y = atan2(-dir.y, dir.x) if hinge_end == 1 else atan2(dir.y, -dir.x)
	else:
		var extend := 1.0 if hinge_end == 1 else -1.0
		pivot.rotation.y = atan2(dir.y * extend, -dir.x * extend)
	add_child(pivot)

	var mesh := BoxMesh.new()
	mesh.size = Vector3(leaf_w, leaf_h, 0.04 * OBJ_SCALE)
	var leaf := MeshInstance3D.new()
	leaf.name = "door_leaf"
	leaf.mesh = mesh
	leaf.material_override = _mat_wood
	leaf.position = Vector3(leaf_w * 0.5, leaf_h * 0.5, 0.0)
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(leaf)
	# 门扇嵌板（上下两块内凹板）
	for py in [-0.2, 0.2]:
		_add_box("door_panel", Vector3(0.0, leaf_h * float(py), 0.025 * OBJ_SCALE),
			Vector3(leaf_w * 0.7, leaf_h * 0.3, 0.012 * OBJ_SCALE), _mat_wood, false, leaf)

	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = mesh.size
	shape.shape = box
	body.add_child(shape)
	leaf.add_child(body)

	# 把手：装在门扇外侧靠边缘
	var handle := MeshInstance3D.new()
	var handle_mesh := BoxMesh.new()
	handle_mesh.size = Vector3(0.05, 0.05, 0.12) * OBJ_SCALE
	handle.mesh = handle_mesh
	handle.material_override = _mat_metal
	handle.position = Vector3(leaf_w * 0.5 - 0.09 * OBJ_SCALE, 0.0, 0.055 * OBJ_SCALE)
	leaf.add_child(handle)


func _build_window(from: Vector2, dir: Vector2, a: float, b: float, horizontal: bool) -> void:
	var p0: Vector2 = from + dir * a
	var p1: Vector2 = from + dir * b
	var mid: Vector2 = (p0 + p1) * 0.5
	var width: float = b - a
	var mid_y := (WIN_SILL + WIN_HEAD) * 0.5
	var glass_h := WIN_HEAD - WIN_SILL

	if horizontal:
		_add_box("win_glass", Vector3(mid.x, mid_y, mid.y),
			Vector3(width, glass_h, 0.03 * OBJ_SCALE), _mat_glass, false)
		_add_box("win_sill", Vector3(mid.x, WIN_SILL + 0.02 * OBJ_SCALE, mid.y),
			Vector3(width + 0.16 * OBJ_SCALE, 0.05 * OBJ_SCALE, WALL_T + 0.18 * OBJ_SCALE), _mat_white, false)
	else:
		_add_box("win_glass", Vector3(mid.x, mid_y, mid.y),
			Vector3(0.03 * OBJ_SCALE, glass_h, width), _mat_glass, false)
		_add_box("win_sill", Vector3(mid.x, WIN_SILL + 0.02 * OBJ_SCALE, mid.y),
			Vector3(WALL_T + 0.18 * OBJ_SCALE, 0.05 * OBJ_SCALE, width + 0.16 * OBJ_SCALE), _mat_white, false)


# ---------------- 灯光 ----------------

func _build_lights() -> void:
	var spots := {
		"master": Vector3(1.8, WALL_H - 0.2, 6.4),
		"second": Vector3(1.8, WALL_H - 0.2, 1.65),
		"living_2": Vector3(6.4, WALL_H - 0.2, 5.6),
		"living": Vector3(5.5, WALL_H - 0.2, 6.4),
		"dining": Vector3(9.1, WALL_H - 0.2, 6.9),
		"kitchen": Vector3(9.1, WALL_H - 0.2, 3.8),
		"corridor": Vector3(5.4, WALL_H - 0.2, 3.9),
		"corridor_w": Vector3(1.8, WALL_H - 0.2, 3.9),
		"corridor_mid": Vector3(3.9, WALL_H - 0.2, 3.9),
		"entry": Vector3(9.9, WALL_H - 0.2, 9.0),
		"kitchen_n": Vector3(10.3, WALL_H - 0.2, 4.6),
		"storage": Vector3(9.1, WALL_H - 0.35, 1.4),
		"bath": Vector3(5.5, WALL_H - 0.2, 2.15),
	}
	for key in spots:
		var at: Vector3 = Vector3(spots[key].x * PLAN_SCALE_X, spots[key].y, spots[key].z * PLAN_SCALE_Z)
		var light := OmniLight3D.new()
		light.name = "lamp_" + str(key)
		light.position = at
		light.shadow_enabled = true
		light.light_color = Color(1.0, 0.88, 0.72)
		light.light_energy = 1.7
		light.omni_range = 4.8 * OBJ_SCALE * 1.45
		light.shadow_enabled = true
		add_child(light)

		var shade := CylinderMesh.new()
		shade.top_radius = 0.17 * OBJ_SCALE
		shade.bottom_radius = 0.19 * OBJ_SCALE
		shade.height = 0.1 * OBJ_SCALE
		var shade_node := MeshInstance3D.new()
		shade_node.mesh = shade
		shade_node.material_override = _mat_lamp
		shade_node.position = at + Vector3(0, 0.16 * OBJ_SCALE, 0)
		shade_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shade_node)

	var sun := DirectionalLight3D.new()
	sun.name = "sun"
	sun.rotation_degrees = Vector3(-22, -90, 0)
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.light_energy = 0.95
	sun.light_color = Color(1.0, 0.85, 0.72)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 26.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)


# ---------------- 构件 ----------------

func _add_box(name: String, pos: Vector3, size: Vector3, mat: Material, collide: bool, parent: Node = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.name = name
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	(parent if parent != null else self).add_child(instance)

	if collide:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		instance.add_child(body)

	return instance


# ---------------- 家具 ----------------
## 位置用未缩放设计坐标（_fp 换算），尺寸是真实米数不随缩放。
## 布置依据 .workbuddy/design/feelings.md 附带的龟龟批注。

func _fp(x: float, z: float) -> Vector3:
	return Vector3(x * PLAN_SCALE_X, 0.0, z * PLAN_SCALE_Z)


func _furn_holder(name: String, x: float, z: float, rot_y: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = name
	holder.rotation.y = deg_to_rad(rot_y)
	holder.position = _fp(x, z)
	holder.scale = Vector3.ONE * OBJ_SCALE
	add_child(holder)
	return holder


func _place_model_aligned(rel_path: String, anchor: Vector2, normal: Vector2,
		rot_y: float, gap := 0.02) -> Node3D:
	# anchor：模型背面中心贴合的墙线点（设计坐标，×PLAN_SCALE 取墙线）
	# normal：指向屋内的单位方向；模型 AABB 的背面沿 normal 反推到墙线
	var packed: PackedScene = load("res://assets/models/%s/%s_1k.gltf" % [rel_path, rel_path])
	if packed == null:
		push_warning("missing model: " + rel_path)
		return null
	var holder := Node3D.new()
	holder.name = "prop_al_" + rel_path
	var inst: Node3D = packed.instantiate()
	holder.add_child(inst)
	holder.rotation.y = deg_to_rad(rot_y)
	var ms_al: float = float(MODEL_SCALES.get(rel_path, 1.0))
	holder.scale = Vector3.ONE * (OBJ_SCALE * ms_al)
	add_child(holder)

	var aabb := _merged_aabb(inst, Transform3D.IDENTITY)
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y)).scaled(Vector3.ONE * (OBJ_SCALE * ms_al))
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := Vector3(-1e9, -1e9, -1e9)
	for cx in [0.0, aabb.size.x]:
		for cy in [0.0, aabb.size.y]:
			for cz in [0.0, aabb.size.z]:
				var wc: Vector3 = basis * (aabb.position + Vector3(cx, cy, cz))
				mn = mn.min(wc)
				mx = mx.max(wc)
	var nn := Vector2(normal.x, normal.y).normalized()
	var half: float = (mx.x - mn.x) * 0.5 if absf(nn.x) > 0.7 else (mx.z - mn.z) * 0.5
	var n3 := Vector3(nn.x, 0, nn.y) if absf(nn.x) > 0.7 else Vector3(0, 0, nn.y)
	var wall_pt := Vector3(anchor.x * PLAN_SCALE_X, 0, anchor.y * PLAN_SCALE_Z)
	var center_now := Vector3((mx.x + mn.x) * 0.5, 0, (mx.z + mn.z) * 0.5)
	var center_target := wall_pt + n3 * (half + gap)
	var delta := center_target - center_now
	holder.position.x += delta.x
	holder.position.z += delta.z
	return holder


func _merged_aabb(node: Node3D, xf: Transform3D) -> AABB:
	var result := AABB(Vector3.ZERO, Vector3.ZERO)
	var has := false
	var t := xf * node.transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			result = t * mi.mesh.get_aabb()
			has = true
	for c in node.get_children():
		if c is Node3D:
			var sub := _merged_aabb(c, t)
			if sub.size != Vector3.ZERO:
				result = sub if not has else result.merge(sub)
				has = true
	return result


func _place_model(rel_path: String, x: float, z: float, rot_y: float = 0.0, parent: Node3D = null) -> Node3D:
	var path := "res://assets/models/%s/%s_1k.gltf" % [rel_path, rel_path]
	var packed: PackedScene = load(path)
	if packed == null:
		push_warning("missing model: " + path)
		return null
	var holder := Node3D.new()
	holder.name = "prop_" + rel_path
	var inst: Node3D = packed.instantiate()
	holder.add_child(inst)
	var aabb := _merged_aabb(inst, Transform3D.IDENTITY)
	inst.position.y = -aabb.position.y  # 原点不在底部的模型落地
	var size := aabb.size
	var rot := wrapf(rot_y, 0.0, 360.0)
	if absf(rot - 90.0) < 45.0 or absf(rot - 270.0) < 45.0:
		size = Vector3(size.z, size.y, size.x)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y * 0.5 + 0.01, 0)
	body.add_child(shape)
	holder.add_child(body)
	holder.rotation.y = deg_to_rad(rot)
	var ms: float = float(MODEL_SCALES.get(rel_path, 1.0))
	if parent != null:
		holder.position = Vector3(x * OBJ_SCALE, 0, z * OBJ_SCALE)
		holder.scale = Vector3.ONE * ms
	else:
		holder.position = _fp(x, z)
		holder.scale = Vector3.ONE * (OBJ_SCALE * ms)
	add_child(holder)
	return holder


# ---- 程序化家具 ----

func _build_bed(name: String, x: float, z: float, rot_y: float, width: float, length: float) -> void:
	# 床头在局部 -z 方向；rot_y 控制床头朝向
	var holder := _furn_holder(name, x, z, rot_y)
	var hw := width * 0.5
	var hl := length * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_box("leg", Vector3(sx * (hw - 0.05), 0.16, sz * (hl - 0.05)),
				Vector3(0.07, 0.32, 0.07), _mat_wood, true, holder)
	for sx in [-1.0, 1.0]:
		_add_box("rail", Vector3(sx * (hw - 0.035), 0.22, 0),
			Vector3(0.07, 0.3, length - 0.1), _mat_wood, true, holder)
	for sz in [-1.0, 1.0]:
		_add_box("end", Vector3(0, 0.22, sz * (hl - 0.035)),
			Vector3(width - 0.1, 0.3, 0.07), _mat_wood, true, holder)
	# 床头板：一排竖条 + 顶档
	var head_z := -hl + 0.02
	var slats := 7
	for i in slats:
		var t := (float(i) + 0.5) / slats
		_add_box("slat", Vector3(-hw + width * t, 0.72, head_z),
			Vector3(width / slats * 0.55, 0.9, 0.05), _mat_wood, false, holder)
	_add_box("head_rail", Vector3(0, 1.16, head_z),
		Vector3(width, 0.08, 0.09), _mat_wood, false, holder)
	_add_box("mattress", Vector3(0, 0.48, 0),
		Vector3(width - 0.14, 0.18, length - 0.18), _mat_white, false, holder)
	_add_box("quilt", Vector3(0, 0.58, length * 0.1),
		Vector3(width - 0.06, 0.07, length * 0.62), _mat_fabric, false, holder)
	for sx in [-1.0, 1.0]:
		_add_box("pillow", Vector3(sx * width * 0.22, 0.62, -hl + 0.35),
			Vector3(0.55, 0.12, 0.34), _mat_white, false, holder)


func _build_wardrobe(name: String, x: float, z: float, rot_y: float, length: float = 1.8) -> void:
	var holder := _furn_holder(name, x, z, rot_y)
	_add_box("body", Vector3(0, 1.0, 0), Vector3(length, 2.0, 0.6), _mat_wood, true, holder)
	# 双开门缝 + 把手
	_add_box("seam", Vector3(0, 1.0, 0.31), Vector3(0.015, 1.9, 0.01), _mat_white, false, holder)
	for sx in [-1.0, 1.0]:
		_add_box("handle", Vector3(sx * 0.12, 1.05, 0.33),
			Vector3(0.03, 0.28, 0.03), _mat_metal, false, holder)


func _build_desk(x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder("desk", x, z, rot_y)
	_add_box("top", Vector3(0, 0.75, 0), Vector3(1.4, 0.05, 0.6), _mat_wood, true, holder)
	for sx in [-1.0, 1.0]:
		_add_box("side", Vector3(sx * 0.65, 0.375, 0), Vector3(0.05, 0.7, 0.55), _mat_wood, true, holder)
	_add_box("back", Vector3(0, 0.375, -0.26), Vector3(1.3, 0.7, 0.03), _mat_wood, false, holder)
	# 桌上的书与台灯
	_add_box("books", Vector3(-0.35, 0.81, 0.05), Vector3(0.28, 0.07, 0.2), _mat_fabric, false, holder)


func _build_counter(name: String, x: float, z: float, rot_y: float, length: float) -> void:
	var holder := _furn_holder(name, x, z, rot_y)
	_add_box("kick", Vector3(0, 0.04, -0.06), Vector3(length - 0.1, 0.08, 0.45), _mat_screen, false, holder)
	_add_box("cabinet", Vector3(0, 0.47, 0), Vector3(length, 0.86, 0.6), _mat_wood, true, holder)
	_add_box("top", Vector3(0, 0.925, 0), Vector3(length + 0.04, 0.05, 0.64), _mat_tile, false, holder)
	var doors := int(length / 0.45)
	for i in doors:
		var dx: float = -length * 0.5 + length * (float(i) + 0.5) / float(doors)
		_add_box("cdoor", Vector3(dx, 0.45, 0.3), Vector3(length / float(doors) - 0.03, 0.72, 0.02), _mat_wood, false, holder)
		_add_box("chandle", Vector3(dx + length / float(doors) * 0.3, 0.62, 0.32),
			Vector3(0.025, 0.11, 0.03), _mat_metal, false, holder)


func _cyl(parent: Node3D, name: String, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, collide := false) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = maxf(r_top, r_bot)
		sh.height = h
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _build_toilet(x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder("toilet", x, z, rot_y)
	_add_box("tank", Vector3(0, 0.62, -0.22), Vector3(0.42, 0.5, 0.2), _mat_porcelain, true, holder)
	_add_box("tank_lid", Vector3(0, 0.885, -0.22), Vector3(0.45, 0.03, 0.23), _mat_porcelain, false, holder)
	var bowl := _cyl(holder, "bowl", Vector3(0, 0.2, 0.08), 0.2, 0.14, 0.4, _mat_porcelain, true)
	bowl.scale = Vector3(1.0, 1.0, 1.3)
	var seat := _cyl(holder, "seat", Vector3(0, 0.42, 0.08), 0.21, 0.21, 0.04, _mat_white)
	seat.scale = Vector3(1.0, 1.0, 1.3)
	_add_box("flush_btn", Vector3(0.12, 0.9, -0.22), Vector3(0.05, 0.02, 0.04), _mat_metal, false, holder)


func _build_sink(x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder("sink", x, z, rot_y)
	_cyl(holder, "pedestal", Vector3(0, 0.35, 0), 0.1, 0.14, 0.7, _mat_porcelain, true)
	var basin := _cyl(holder, "basin", Vector3(0, 0.78, 0), 0.3, 0.22, 0.16, _mat_porcelain, true)
	basin.scale = Vector3(1.0, 1.0, 0.85)
	_cyl(holder, "basin_inner", Vector3(0, 0.83, 0), 0.24, 0.24, 0.1, _mat_porcelain)
	_add_box("tap", Vector3(0, 0.93, -0.16), Vector3(0.05, 0.12, 0.05), _mat_metal, false, holder)


func _build_washing_machine(x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder("washer", x, z, rot_y)
	_add_box("body", Vector3(0, 0.42, 0), Vector3(0.6, 0.84, 0.6), _mat_metal, true, holder)
	_add_box("door", Vector3(0, 0.45, 0.31), Vector3(0.42, 0.42, 0.02), _mat_screen, false, holder)
	_add_box("panel", Vector3(0, 0.8, 0.3), Vector3(0.5, 0.08, 0.02), _mat_white, false, holder)


func _build_shower(x: float, z: float) -> void:
	var holder := _furn_holder("shower", x, z, 0)
	_add_box("tray", Vector3(0.4, 0.06, 0.4), Vector3(0.8, 0.12, 0.8), _mat_tile, true, holder)
	_add_box("tray_rim", Vector3(0.4, 0.13, 0.4), Vector3(0.84, 0.03, 0.84), _mat_metal, false, holder)
	_add_box("glass_a", Vector3(0.81, 1.05, 0.4), Vector3(0.03, 1.9, 0.8), _mat_shower_glass, true, holder)
	_add_box("glass_b", Vector3(0.4, 1.05, 0.81), Vector3(0.8, 1.9, 0.03), _mat_shower_glass, true, holder)
	_add_box("head", Vector3(0.4, 2.0, 0.15), Vector3(0.18, 0.04, 0.18), _mat_metal, false, holder)


func _build_tv(name: String, x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder(name, x, z, rot_y)
	_add_box("cabinet", Vector3(0, 0.25, 0), Vector3(1.6, 0.5, 0.42), _mat_wood, true, holder)
	_add_box("panel", Vector3(0, 0.95, 0), Vector3(1.3, 0.75, 0.05), _mat_screen, true, holder)
	_add_box("stand", Vector3(0, 0.55, 0), Vector3(0.3, 0.1, 0.2), _mat_screen, false, holder)


func _build_shoe_cabinet(x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder("shoe_cabinet", x, z, rot_y)
	_add_box("body", Vector3(0, 0.4, 0), Vector3(1.0, 0.65, 0.35), _mat_wood, true, holder)
	for sx in [-1.0, 1.0]:
		_add_box("door", Vector3(sx * 0.24, 0.4, 0.176), Vector3(0.46, 0.58, 0.02), _mat_wood, false, holder)
		_add_box("handle", Vector3(sx * 0.05, 0.42, 0.19), Vector3(0.025, 0.11, 0.03), _mat_metal, false, holder)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_add_box("foot", Vector3(sx * 0.4, 0.04, sz * 0.12), Vector3(0.06, 0.08, 0.06), _mat_wood, false, holder)
	_add_box("seam", Vector3(0, 0.4, 0.175), Vector3(0.015, 0.56, 0.01), _mat_white, false, holder)


func _build_box_pile(x: float, z: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261201  # 固定种子：每次启动摆法一致
	var holder := _furn_holder("box_pile", x, z, 0)
	var floor_boxes := [
		[0.0, 0.0, 0.55, 0.0], [0.62, 0.1, 0.48, 14.0], [0.15, -0.58, 0.52, -9.0],
		[-0.5, -0.15, 0.45, 22.0], [-0.35, 0.5, 0.5, -17.0], [0.7, -0.45, 0.42, 5.0],
	]
	for b in floor_boxes:
		var w: float = b[2]
		_add_box("box", Vector3(b[0], w * 0.5, b[1]),
			Vector3(w, w * 0.72, w * 0.9), _mat_cardboard, true, holder)
	var stack_base: Array = floor_boxes[0]
	var top_w: float = stack_base[2] * 0.85
	_add_box("box_top", Vector3(stack_base[0] + 0.05, stack_base[2] * 0.72 + top_w * 0.5, stack_base[1] - 0.03),
		Vector3(top_w, top_w * 0.7, top_w * 0.85), _mat_cardboard, false, holder)
	var third_w: float = top_w * 0.8
	_add_box("box_top2", Vector3(stack_base[0] - 0.04, stack_base[2] * 0.72 + top_w * 0.7 + third_w * 0.5, stack_base[1] + 0.05),
		Vector3(third_w, third_w * 0.65, third_w * 0.8), _mat_cardboard, false, holder)


# ---- 布置清单 ----

func _build_furniture() -> void:
	# ============ 次卧：old_bed_frame + 中式立柜 + 磨旧书架 + 木质座椅 ============
	var bed2 := _place_model_aligned("old_bed_frame", Vector2(3.55, 2.05), Vector2(-1, 0), 270)
	_bed2_holder = bed2
	if bed2 != null:
		_add_box("mattress2", Vector3(0, 0.5, 0.05), Vector3(0.84, 0.16, 2.4), _mat_white, false, bed2)
		_add_box("quilt2", Vector3(0, 0.6, 0.35), Vector3(0.86, 0.07, 1.6), _mat_fabric, false, bed2)
		_add_box("quilt2_drop_r", Vector3(0.42, 0.46, 0.35), Vector3(0.05, 0.28, 1.6), _mat_fabric, false, bed2)
		_add_box("quilt2_drop_l", Vector3(-0.42, 0.46, 0.35), Vector3(0.05, 0.28, 1.6), _mat_fabric, false, bed2)
		_soft_pillow(bed2, Vector3(0, 0.6, -0.95), Vector3(0.5, 0.16, 0.3), _mat_white)
	_place_model_aligned("chinese_cabinet", Vector2(0.03, 1.5), Vector2(1, 0), 270)
	_place_model_aligned("wooden_bookshelf_worn", Vector2(2.7, 2.79), Vector2(0, -1), 180)
	_place_model_aligned("painted_wooden_chair_01", Vector2(2.6, 1.05), Vector2(0, -1), 0)
	_build_desk(2.6, 0.34, 180)
	var desk := scene_get("desk")
	_place_model("desk_lamp_arm_01", 0.45, -0.05, 0, desk)
	_add_box("tissue", Vector3(0.35, 0.85, -0.12), Vector3(0.26, 0.15, 0.14), _solid(Color(0.72, 0.68, 0.6), 0.9), false, desk)
	_add_box("tissue_out", Vector3(0.35, 0.945, -0.12), Vector3(0.1, 0.06, 0.08), _mat_white, false, desk)
	_build_rug("second_rug", 1.4, 2.3, 0, 1.8, 1.2, Color(0.55, 0.58, 0.52))
	_build_painting("art4", 2.6, 0.06, 180, 0.7, 0.5, Color(1, 1, 1))

	# ============ 主卧：old_bed_frame + 中式立柜 + 条案 ============
	var bed1 := _place_model_aligned("old_bed_frame", Vector2(1.8, 8.33), Vector2(0, -1), 180)
	_bed1_holder = bed1
	if bed1 != null:
		bed1.scale = Vector3(OBJ_SCALE * 1.6, OBJ_SCALE, OBJ_SCALE)  # 横向拉伸成双人床
		_add_box("mattress1", Vector3(0, 0.5, 0.05), Vector3(0.84, 0.16, 2.4), _mat_white, false, bed1)
		_add_box("quilt1", Vector3(0, 0.6, 0.35), Vector3(0.86, 0.07, 1.6), _mat_fabric, false, bed1)
		for sx in [-1.0, 1.0]:
			_add_box("quilt1_drop", Vector3(sx * 0.42, 0.46, 0.35), Vector3(0.05, 0.28, 1.6), _mat_fabric, false, bed1)
		for sx in [-1.0, 0.0, 1.0]:
			_soft_pillow(bed1, Vector3(sx * 0.28, 0.6, -0.95), Vector3(0.36, 0.16, 0.3), _mat_white)
	_place_model_aligned("chinese_cabinet", Vector2(1.2, 4.73), Vector2(0, 1), 0)
	_place_model_aligned("chinese_console_table", Vector2(0.05, 5.5), Vector2(1, 0), 90)
	_place_model("ClassicNightstand_01", 2.9, 7.9, 180)
	_build_rug("master_rug", 1.8, 6.6, 0, 2.2, 1.4, Color(0.62, 0.55, 0.47))
	_build_painting("art2", 1.8, 8.32, 180, 0.9, 0.6, Color(1, 1, 1))

	# ============ 客厅：电视（真机）+ 中式茶角 + 绿植 ============
	_place_model("television_02", 3.95, 6.5, 90)
	# 沙发组（东墙，面向西墙电视）
	_place_model("Sofa_01", 6.65, 6.5, 270)
	_place_model("round_wooden_table_01", 5.55, 6.5, 0)
	_place_model("ArmChair_01", 6.65, 5.75, 225)
	var throw := _furn_holder("sofa_throw", 6.25, 6.5, 90)
	_curtain_panel(throw, 0.5, 0.5, 0.035, 2, 0.35, _ext_cloth[1])
	# 中式茶角（南东角，破格局匀称）
	_place_model_aligned("chinese_tea_table", Vector2(7.32, 7.95), Vector2(-0.5, -0.85), 215)
	_place_model("chinese_armchair", 6.65, 7.45, 130)
	_place_model("chinese_armchair", 7.35, 7.05, 250)
	_place_model("potted_plant_02", 4.05, 5.15, 0)
	_build_rug("living_rug", 5.6, 6.5, 0, 2.4, 1.7, Color(0.58, 0.5, 0.44))
	_build_shoe_cabinet(6.35, 8.15, 180)
	_place_model("book_encyclopedia_set_01", 6.6, 8.12, 180)

	# ============ 餐厅：真餐椅 + 老柜 ============
	_place_model_aligned("painted_wooden_cabinet_02", Vector2(10.08, 5.45), Vector2(0, 1), 0)
	_build_painting("art3", 9.0, 5.42, 180, 0.9, 0.6, Color(1, 1, 1))
	_place_model("WoodenTable_01", 9.1, 6.9, 0)
	_place_model("dining_chair_02", 8.5, 6.9, 90)
	_place_model("dining_chair_02", 9.85, 6.9, 270)
	_place_model("dining_chair_02", 9.35, 6.15, 0)
	_place_model("dining_chair_02", 9.1, 7.65, 180)

	# ============ 厨房（保留成型台面）+ 墙裙 + 灯 ============
	_build_counter("kitchen_n", 8.1, 2.52, 0, 1.4)
	_build_counter("kitchen_w", 7.72, 3.8, 90, 3.2)
	_build_counter("kitchen_e", 10.48, 3.9, 90, 2.4)
	var _fridge_mat := _pbr2("Metal049A", Color(0.86, 0.85, 0.8), 0.6, 0.3)
	_fridge_mat.metallic = 0.15
	_fridge_mat.roughness = 0.55
	var fr := _furn_holder("fridge", 10.42, 2.42, 0)
	_add_box("fridge", Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.7), _fridge_mat, true, fr)
	_add_box("fridge_door_seam", Vector3(0, 1.2, 0.355), Vector3(0.66, 0.015, 0.01), _mat_screen, false, fr)
	_add_box("fridge_handle", Vector3(0.28, 1.45, 0.37), Vector3(0.03, 0.3, 0.03), _mat_metal, false, fr)
	_add_box("stove", Vector3(0, 0.96, 0), Vector3(0.55, 0.03, 0.5), _mat_screen, false, _furn_holder("kitchen_stove", 7.75, 3.3, 90))
	_add_box("sink_basin", Vector3(0, 0.915, 0), Vector3(0.5, 0.045, 0.4), _mat_screen, false, _furn_holder("kitchen_sink", 10.45, 3.6, 90))

	# ============ 卫生间 ============
	_build_shower(3.75, 1.1)
	_build_toilet(3.95, 2.55, 90)
	_build_sink(5.6, 1.22, 0)
	# 龙头（立柱+弯嘴）
	var faucet := _furn_holder("faucet", 5.6, 1.06, 0)
	_add_box("faucet_riser", Vector3(0, 1.06 * OBJ_SCALE + 0.06, 0), Vector3(0.045, 0.12, 0.045), _mat_metal, false, faucet)
	_add_box("faucet_spout", Vector3(0, 1.06 * OBJ_SCALE + 0.13, 0.07), Vector3(0.04, 0.035, 0.16), _mat_metal, false, faucet)
	_build_washing_machine(6.5, 1.22, 0)
	# 洗衣机旋钮
	var wm := scene_get("washer")
	if wm != null:
		_add_box("wm_knob", Vector3(0.18, 0.62, 0.31), Vector3(0.07, 0.07, 0.04), _mat_screen, false, wm)
	var mirror := _furn_holder("bath_mirror", 5.6, 1.08, 0)
	_add_box("mirror_frame", Vector3(0, 1.55, 0), Vector3(0.6, 0.8, 0.03), _mat_wood, false, mirror)
	_add_box("mirror_glass", Vector3(0, 1.55, 0.02), Vector3(0.54, 0.72, 0.01), _mat_screen, false, mirror)
	for sx in [-1.0, 1.0]:
		_add_box("mirror_clip", Vector3(sx * 0.2, 1.9, 0.01), Vector3(0.05, 0.06, 0.02), _mat_metal, false, mirror)
	_build_towel_rack(4.15, 2.55, 90)

	# ============ 储藏间：钢架 + 真纸箱 + 军用品箱 ============
	_place_model("steel_frame_shelves_01", 10.5, 1.4, 270)
	_place_model_aligned("vintage_cabinet_01", Vector2(7.45, 1.2), Vector2(1, 0), 90)
	_place_model("cardboard_box_01", 9.55, 1.25, 12)
	_place_model("cardboard_box_01", 8.35, 1.9, -18)
	_place_model("cardboard_box_01", 9.3, 1.85, 31)
	_place_model("old_military_crate", 9.9, 1.15, 20)
	for bx in [[8.1, 0.45], [10.35, 1.95]]:
		_add_box("loose_box", _fp(bx[0], bx[1]) + Vector3(0, 0.22, 0),
			Vector3(0.44, 0.44, 0.5), _mat_cardboard, true)
	_build_dust("dust_storage", 9.4, 1.4, 3.0, 1.6)

	# ============ 走廊：配电箱 + 挂画 ============
	_place_model_aligned("power_box_01", Vector2(3.6, 3.02), Vector2(0, -1), 180)
	_build_painting("art1", 2.6, 3.02, 0, 0.9, 0.65, Color(1, 1, 1))
	_build_painting("art3", 6.3, 3.02, 0, 0.75, 0.55, Color(1, 1, 1))
	_build_wainscot()
	_build_socket_placements()

	# ============ 生活杂物 ============
	_build_clutter()

func _build_painting(name: String, x: float, z: float, rot_y: float, w: float, h: float, art: Color) -> void:
	# 挂画：木框 + 素色"画作"，中心默认离地 1.55（感知）
	var holder := _furn_holder(name, x, z, rot_y)
	var cy: float = 1.55 * OBJ_SCALE
	_add_box("back", Vector3(0, cy, 0.008 * OBJ_SCALE), Vector3(w, h, 0.016 * OBJ_SCALE), _solid(Color(0.5, 0.48, 0.44), 0.9), false, holder)
	_add_box("frame", Vector3(0, cy, 0.03 * OBJ_SCALE), Vector3(w, h, 0.05 * OBJ_SCALE), _mat_wood, false, holder)
	var canvas_mat := _pbr2(str(name), Color(1, 1, 1), 0.0, 0.05)
	canvas_mat.uv1_triplanar = false
	canvas_mat.uv1_scale = Vector3.ONE
	_add_box("canvas", Vector3(0, cy, 0.058 * OBJ_SCALE), Vector3(w - 0.1, h - 0.1, 0.015 * OBJ_SCALE), canvas_mat, false, holder)
	for sx in [-1.0, 1.0]:
		_add_box("clip", Vector3(sx * w * 0.32, cy + h * 0.42, 0.012 * OBJ_SCALE),
			Vector3(0.05, 0.05, 0.02 * OBJ_SCALE), _mat_metal, false, holder)


func _build_rug(name: String, x: float, z: float, rot_y: float, w: float, d: float, tint: Color) -> void:
	var holder := _furn_holder(name, x, z, rot_y)
	var rug := _pbr2("Fabric081C", tint, 1.6, 0.35)
	rug.roughness = 0.95
	rug.uv1_triplanar = false
	_add_box("rug", Vector3(0, 0.015 * OBJ_SCALE, 0), Vector3(w, 0.03 * OBJ_SCALE, d), rug, false, holder)


func _build_towel_rack(x: float, z: float, rot_y: float) -> void:
	# 真实挂架：两块贴墙固定板 + 斜支架 + 横杆
	var holder := _furn_holder("towel_rack", x, z, rot_y)
	var hy := 1.5 * OBJ_SCALE
	for sx in [-1.0, 1.0]:
		_add_box("plate", Vector3(sx * 0.3, hy, 0.012 * OBJ_SCALE),
			Vector3(0.09, 0.13, 0.025 * OBJ_SCALE), _mat_metal, false, holder)
		_add_box("bracket", Vector3(sx * 0.3, hy - 0.05 * OBJ_SCALE, 0.06 * OBJ_SCALE),
			Vector3(0.035, 0.035, 0.11 * OBJ_SCALE), _mat_metal, false, holder)
	_add_box("bar", Vector3(0, hy, 0.11 * OBJ_SCALE), Vector3(0.7, 0.03, 0.03), _mat_metal, false, holder)
	for sx in [-1.0, 1.0]:
		var tw := _curtain_panel(holder, 0.3, 0.42, 0.022, 2, hy - 0.19 * OBJ_SCALE - 0.42, _mat_white)
		tw.position.x = sx * 0.18
		tw.position.z = 0.12 * OBJ_SCALE


func _build_hook_rail(x: float, z: float, rot_y: float) -> void:
	var holder := _furn_holder("hook_rail", x, z, rot_y)
	_add_box("rail", Vector3(0, 1.6 * OBJ_SCALE, 0), Vector3(0.8, 0.05, 0.04), _mat_wood, false, holder)
	for sx in [-1.0, 0.0, 1.0]:
		_add_box("hook", Vector3(sx * 0.25, 1.52 * OBJ_SCALE, 0.03), Vector3(0.035, 0.1, 0.035), _mat_metal, false, holder)
	for sx in [-0.3, 0.3]:
		_add_box("screw", Vector3(sx, 1.62 * OBJ_SCALE, 0.015 * OBJ_SCALE),
			Vector3(0.025, 0.025, 0.02 * OBJ_SCALE), _mat_metal, false, holder)


func _build_dust(name: String, x: float, z: float, span_x: float, span_z: float) -> void:
	# 扬尘：窗光里的浮尘（储藏间）
	var particles := GPUParticles3D.new()
	particles.name = name
	particles.amount = 100
	particles.lifetime = 9.0
	particles.preprocess = 8.0
	particles.position = _fp(x, z)
	particles.position.y = 1.6 * OBJ_SCALE

	var quad := QuadMesh.new()
	quad.size = Vector2(0.005 * OBJ_SCALE, 0.005 * OBJ_SCALE)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.97, 0.9, 0.14)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = false
	quad.material = mat
	particles.draw_pass_1 = quad

	var proc := ParticleProcessMaterial.new()
	proc.gravity = Vector3(0.015, -0.02, 0.01)
	proc.initial_velocity_min = 0.02
	proc.initial_velocity_max = 0.09
	proc.direction = Vector3(0.4, 0, 0.3)
	proc.spread = 80.0
	var box := BoxShape3D.new()
	box.size = Vector3(span_x, 2.2, span_z)
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = box.size * 0.5
	particles.process_material = proc
	add_child(particles)


# ---------------- 窗外居民区 ----------------
## 真实搭建的老旧居民区：每栋楼独立模型/纹理/色调，逐层窗格，
## 阳台/空调外机/晾衣杆/电线/水塔按楼层随机布置。
## 外部世界用感知尺度（EX_SCALE=1.5）：层高感知 3m，与室内透视一致。
## 无碰撞——玩家不会走到窗外。

const EX_SCALE := OBJ_SCALE
# 每个模型的独立缩放（Poly Haven 模型尺度不一，以感知人体尺度为准）
const MODEL_SCALES := {
	"steel_frame_shelves_01": 0.1,
	"chinese_cabinet": 0.75,
	"painted_wooden_cabinet_02": 0.4,
	"chinese_armchair": 0.72,
	"desk_lamp_arm_01": 0.55,
	"potted_plant_02": 1.6,
	"vintage_cabinet_01": 0.85,
	"WoodenTable_01": 1.2,
	"television_02": 1.4,
	"round_wooden_table_01": 1.1,
}
const EXT_FLOOR_H := 3.0  # 感知层高
const EXT_BUILDINGS := [
	{ "c": Vector3(8.0, 0, -27.5), "s": Vector3(13, 21, 6.5), "floors": 7, "face": "S", "v": 1, "tier": "near", "seed": 11 },
	{ "c": Vector3(20.0, 0, -25.0), "s": Vector3(9, 18, 6), "floors": 6, "face": "S", "v": 2, "tier": "near", "seed": 22 },
	{ "c": Vector3(-3.8, 0, -23.5), "s": Vector3(9.5, 24, 6), "floors": 8, "face": "S", "v": 3, "tier": "near", "seed": 33 },
	{ "c": Vector3(27.5, 0, 7.0), "s": Vector3(6, 18, 11), "floors": 6, "face": "W", "v": 2, "tier": "near", "seed": 44 },
	{ "c": Vector3(-15.0, 0, 9.0), "s": Vector3(6, 21, 11), "floors": 7, "face": "E", "v": 4, "tier": "near", "seed": 77 },
	{ "c": Vector3(25.0, 0, 18.0), "s": Vector3(6, 15, 9), "floors": 5, "face": "W", "v": 1, "tier": "mid", "seed": 55 },
	{ "c": Vector3(-24.0, 0, 17.0), "s": Vector3(11, 18, 8), "floors": 6, "face": "E", "v": 3, "tier": "mid", "seed": 88 },
	{ "c": Vector3(8.0, 0, -45.0), "s": Vector3(18, 21, 7), "floors": 7, "face": "S", "v": 1, "tier": "far", "seed": 101 },
	{ "c": Vector3(32.5, 0, 6.0), "s": Vector3(6, 18, 12), "floors": 6, "face": "W", "v": 4, "tier": "far", "seed": 66 },
	{ "c": Vector3(-27.0, 0, 8.0), "s": Vector3(6, 21, 10), "floors": 7, "face": "E", "v": 2, "tier": "far", "seed": 99 },
]

func _ext(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * EX_SCALE, y * EX_SCALE, z * EX_SCALE)


func _build_exterior() -> void:
	# 户外地坪：大平面暗色铺装
	var ground := _solid(Color(0.16, 0.16, 0.17), 0.95)
	ground.uv1_scale = Vector3(0.08, 0.08, 0.08)
	_add_box("ext_ground", Vector3(0, -0.25, 0), Vector3(300, 0.12, 300), ground, false)
	for d in EXT_BUILDINGS:
		_ext_building(d)
	# 楼间杂乱电线（北排两栋之间）
	_ext_wire(Vector3(1.2, 19.5, -24.0), Vector3(2.0, 18.6, -24.1), Vector3(14.0, 17.8, -24.0))
	_ext_wire(Vector3(2.0, 18.6, -24.1), Vector3(2.6, 19.3, -24.05), Vector3(14.0, 17.8, -24.0))
	_ext_wire(Vector3(14.6, 17.2, -23.6), Vector3(15.1, 17.8, -23.7), Vector3(22.0, 16.6, -23.5))


func _ext_building(d: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d["seed"])
	var c: Vector3 = d["c"]
	var sz: Vector3 = d["s"]
	var floors: int = d["floors"]
	var face: String = d["face"]
	var tier: String = d["tier"]

	var holder := Node3D.new()
	holder.name = "ext_b" + str(d["seed"])
	holder.position = _ext(c.x, 0, c.z)
	holder.scale = Vector3.ONE * EX_SCALE
	add_child(holder)

	var facade: StandardMaterial3D = _ext_facades[int(d["v"]) - 1].duplicate()
	var fade := 0.0 if tier == "near" else (0.18 if tier == "mid" else 0.3)
	facade.albedo_color = Color(1, 1, 1).lerp(Color(0.78, 0.8, 0.84), fade) \
		.lerp(Color(1, 1, 1), rng.randf() * 0.25)

	# 主楼体 + 女儿墙 + 楼顶水塔
	_add_box("slab", Vector3(0, sz.y * 0.5, 0), sz, facade, false, holder)
	var pw: float = 0.22
	var ph: float = 0.85
	_add_box("parapet_n", Vector3(0, sz.y + ph * 0.5, -sz.z * 0.5 + pw * 0.5),
		Vector3(sz.x, ph, pw), facade, false, holder)
	_add_box("parapet_s", Vector3(0, sz.y + ph * 0.5, sz.z * 0.5 - pw * 0.5),
		Vector3(sz.x, ph, pw), facade, false, holder)
	_add_box("parapet_w", Vector3(-sz.x * 0.5 + pw * 0.5, sz.y + ph * 0.5, 0),
		Vector3(pw, ph, sz.z - pw * 2.0), facade, false, holder)
	_add_box("parapet_e", Vector3(sz.x * 0.5 - pw * 0.5, sz.y + ph * 0.5, 0),
		Vector3(pw, ph, sz.z - pw * 2.0), facade, false, holder)
	if rng.randf() < 0.6:
		var tank := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.7
		cyl.bottom_radius = 0.7
		cyl.height = 1.1
		tank.mesh = cyl
		tank.material_override = _mat_metal
		tank.position = _ext_local_tank(rng, sz)
		holder.add_child(tank)

	# 窗格：逐层逐开间，内凹暗玻璃；部分点亮（稀疏、不均匀）
	var bays: int = maxi(2, int(sz.x / 2.3))
	var bay_w: float = sz.x / bays
	var lit_mats := _ext_lit
	var lit_i := rng.randi() % lit_mats.size()
	for f in floors:
		var y_c: float = EXT_FLOOR_H * (float(f) + 0.55)
		for b in bays:
			var wx: float = -sz.x * 0.5 + bay_w * (float(b) + 0.5)
			var lit_p := rng.randf() < (0.22 if tier == "near" else (0.16 if tier == "mid" else 0.10))
			_ext_window(holder, face, wx, y_c, sz, lit_p, lit_mats[(lit_i + f + b) % lit_mats.size()], rng, tier)
	# 附加细节
	if tier != "far":
		_ext_details(holder, face, sz, floors, rng, tier)


func _ext_local_tank(rng: RandomNumberGenerator, sz: Vector3) -> Vector3:
	return Vector3(rng.randf_range(-sz.x * 0.3, sz.x * 0.3),
		sz.y + 0.6, rng.randf_range(-sz.z * 0.3, sz.z * 0.3))


func _ext_window(holder: Node3D, face: String, u: float, y_c: float, sz: Vector3,
		lit: bool, mat: StandardMaterial3D, rng: RandomNumberGenerator, tier: String) -> void:
	# u：沿面横向坐标；face 决定映射到 x/z 与朝向
	var w: float = 1.15
	var h: float = 1.5
	var depth: float = 0.14
	var pos: Vector3
	var size: Vector3
	var sign_v := 1.0
	if face == "S":
		sign_v = 1.0
		pos = Vector3(u, y_c, sz.z * 0.5 - depth * 0.5)
		size = Vector3(w, h, depth)
	elif face == "N":
		pos = Vector3(u, y_c, -sz.z * 0.5 + depth * 0.5)
		size = Vector3(w, h, depth)
	elif face == "W":
		pos = Vector3(-sz.x * 0.5 + depth * 0.5, y_c, u)
		size = Vector3(depth, h, w)
	else:
		pos = Vector3(sz.x * 0.5 - depth * 0.5, y_c, u)
		size = Vector3(depth, h, w)
	if lit:
		# 点亮：发光窗直接内凹（不盖暗玻璃）
		var inner := pos
		var isize := size
		if face == "S" or face == "N":
			inner = Vector3(pos.x, y_c, pos.z - sign_v * 0.06)
			isize = Vector3(w - 0.1, h - 0.1, 0.08)
		else:
			inner = Vector3(pos.x - sign_v * 0.06, y_c, pos.z)
			isize = Vector3(0.08, h - 0.1, w - 0.1)
		_add_box("ext_lit", inner, isize, mat, false, holder)
	else:
		_add_box("ext_win", pos, size, _ext_glass_dark, false, holder)
	if tier == "near":
		# 窗框（浅色边框，让窗格在暗面上读得出来）
		var fpos := pos
		var fsize := size
		if face == "S" or face == "N":
			fpos = Vector3(pos.x, y_c, pos.z + sign_v * 0.04)
			fsize = Vector3(w + 0.14, h + 0.14, depth * 0.8)
		else:
			fpos = Vector3(pos.x + sign_v * 0.04, y_c, pos.z)
			fsize = Vector3(depth * 0.8, h + 0.14, w + 0.14)
		_add_box("ext_frame", fpos, fsize, _ext_frame_mat, false, holder)


func _ext_details(holder: Node3D, face: String, sz: Vector3, floors: int,
		rng: RandomNumberGenerator, tier: String) -> void:
	# 阳台、空调外机、晾衣杆+衣物：贴在面向屋内的那一面
	var bays: int = maxi(2, int(sz.x / 2.3))
	var bay_w: float = sz.x / bays
	var out := 1.0
	for f in floors:
		var y0: float = EXT_FLOOR_H * float(f)
		# 阳台（隔层出现）
		if f % 2 == 0 and rng.randf() < 0.8:
			var by: float = y0 + 0.1
			for b in bays:
				if rng.randf() < 0.5:
					var u: float = -sz.x * 0.5 + bay_w * (float(b) + 0.5)
					_ext_balcony(holder, face, u, by, bay_w * 0.7, sz)
		# 空调外机（贴窗边）
		if rng.randf() < 0.75:
			var u2: float = -sz.x * 0.5 + bay_w * rng.randf_range(0.2, 0.8)
			var ay: float = y0 + EXT_FLOOR_H * 0.55 + rng.randf_range(-0.3, 0.3)
			_ext_ac(holder, face, u2, ay, sz)
		# 晾衣杆 + 衣物
		if rng.randf() < 0.45:
			var u3: float = -sz.x * 0.5 + bay_w * rng.randf_range(0.3, 0.7)
			_ext_pole(holder, face, u3, y0 + EXT_FLOOR_H * 0.85, sz, rng)


func _ext_face_pos(face: String, sz: Vector3, u: float, out: float, y: float) -> Vector3:
	if face == "S":
		return Vector3(u, y, sz.z * 0.5 + out)
	if face == "N":
		return Vector3(u, y, -sz.z * 0.5 - out)
	if face == "W":
		return Vector3(-sz.x * 0.5 - out, y, u)
	return Vector3(sz.x * 0.5 + out, y, u)


func _ext_size(face: String, along: float, out: float, thick: float) -> Vector3:
	if face == "S" or face == "N":
		return Vector3(along, thick, out)
	return Vector3(out, thick, along)


func _ext_balcony(holder: Node3D, face: String, u: float, y: float, w: float, sz: Vector3) -> void:
	var out_d := 0.5
	var base := _ext_face_pos(face, sz, u, out_d * 0.5, y + 0.06)
	_add_box("ext_balcony", base, _ext_size(face, w, out_d, 0.12), _mat_wood, false, holder)
	var rail_h := 0.95
	var rail_c := _ext_face_pos(face, sz, u, out_d * 0.9, y + 0.12 + rail_h * 0.5)
	_add_box("ext_rail_f", rail_c, _ext_size(face, w, 0.04, rail_h), _mat_metal, false, holder)
	var side_off := w * 0.5
	var rail_l := _ext_face_pos(face, sz, u - side_off, out_d * 0.5, y + 0.12 + rail_h * 0.5)
	_add_box("ext_rail_l", rail_l, _ext_size(face, 0.04, out_d, rail_h), _mat_metal, false, holder)
	var rail_r := _ext_face_pos(face, sz, u + side_off, out_d * 0.5, y + 0.12 + rail_h * 0.5)
	_add_box("ext_rail_r", rail_r, _ext_size(face, 0.04, out_d, rail_h), _mat_metal, false, holder)


func _ext_ac(holder: Node3D, face: String, u: float, y: float, sz: Vector3) -> void:
	var p := _ext_face_pos(face, sz, u, 0.2, y)
	_add_box("ext_ac", p, _ext_size(face, 0.45, 0.32, 0.55), _mat_metal, false, holder)


func _ext_pole(holder: Node3D, face: String, u: float, y: float, sz: Vector3, rng: RandomNumberGenerator) -> void:
	var p := _ext_face_pos(face, sz, u, 0.55, y)
	_add_box("ext_pole", p, _ext_size(face, 0.035, 1.2, 0.035), _mat_metal, false, holder)
	for i in 2:
		if rng.randf() < 0.7:
			var cx := u + rng.randf_range(-0.35, 0.35)
			var cp := _ext_face_pos(face, sz, cx, 0.5 + rng.randf_range(-0.1, 0.1), y - 0.28)
			var cloth := _ext_cloth[rng.randi() % _ext_cloth.size()]
			_add_box("ext_cloth", cp, _ext_size(face, 0.34, 0.03, 0.42), cloth, false, holder)


func _ext_wire(p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	_ext_wire_seg(p1, p2)
	_ext_wire_seg(p2, p3)


func _ext_wire_seg(p1: Vector3, p2: Vector3) -> void:
	var a := _ext(p1.x, p1.y, p1.z)
	var b := _ext(p2.x, p2.y, p2.z)
	var mid := (a + b) * 0.5
	var len := a.distance_to(b)
	if len < 0.3:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, len)
	mi.mesh = bm
	mi.material_override = _solid(Color(0.08, 0.08, 0.09), 0.8)
	add_child(mi)
	mi.position = mid
	mi.look_at(b, Vector3.UP)


# ---- 窗帘（布艺褶皱：三段窄板微错位）----

func _build_curtains(wall: String, a: float, b: float) -> void:
	var mid := (a + b) * 0.5
	var width := b - a
	var rod_y := 3.68
	var panel_y := 2.42
	var panel_h := 2.45
	var depth := 0.16

	var folds := [0.0, 0.035, -0.038, 0.028, -0.02, 0.016, -0.012]
	var fw := 0.14
	if wall == "N":
		_add_box("curtain_rod", _fp(mid, depth) + Vector3(0, rod_y, 0),
			Vector3(width + 0.6, 0.035, 0.035), _mat_metal, false)
		for px in [a + 0.26, b - 0.26]:
			var h := _furn_holder("curtain_N" + str(int(px * 100)), px, depth, 0)
			_curtain_panel(h, 0.55, panel_h, 0.085, 3, rod_y - 0.03 - panel_h)
	elif wall == "E":
		_add_box("curtain_rod", _fp(10.8 - depth, mid) + Vector3(0, rod_y, 0),
			Vector3(0.035, 0.035, width + 0.6), _mat_metal, false)
		for pz in [a + 0.26, b - 0.26]:
			var h := _furn_holder("curtain_E" + str(int(pz * 100)), 10.8 - depth, pz, 90)
			_curtain_panel(h, 0.55, panel_h, 0.085, 3, rod_y - 0.03 - panel_h)
	else:  # W
		_add_box("curtain_rod", _fp(depth, mid) + Vector3(0, rod_y, 0),
			Vector3(0.035, 0.035, width + 0.6), _mat_metal, false)
		for pz in [a + 0.26, b - 0.26]:
			var h := _furn_holder("curtain_W" + str(int(pz * 100)), depth, pz, 90)
			_curtain_panel(h, 0.55, panel_h, 0.085, 3, rod_y - 0.03 - panel_h)


func _build_curtain_placements() -> void:
	_build_curtains("W", 6.0, 7.6)   # 主卧西窗
	_build_curtains("N", 1.7, 3.5)   # 次卧北窗
	_build_curtains("N", 8.2, 9.8)   # 储藏间北窗
	_build_curtains("E", 4.0, 5.6)   # 厨房东窗
	_build_curtains("E", 6.4, 8.0)   # 餐厅东窗


# ---- 厨卫半墙瓷砖（墙裙）----
## 以房间角落为原点的局部坐标系（设计米），整块挂到 holder 上统一缩放。

func _build_wainscot() -> void:
	# 直接在缩放后世界坐标里铺墙裙（跟随 PLAN_SCALE，与房间跨度一致）
	var th := 0.028 * OBJ_SCALE
	var bath_h := 1.8 * OBJ_SCALE
	var k_h := 0.9 * OBJ_SCALE

	var bx0 := 3.6 * PLAN_SCALE_X
	var bx1 := 7.4 * PLAN_SCALE_X
	var bz0 := 1.0 * PLAN_SCALE_Z
	var bz1 := 3.1 * PLAN_SCALE_Z
	_add_box("wt_n", Vector3((bx0 + bx1) * 0.5, bath_h * 0.5, bz0 + th * 0.5),
		Vector3(bx1 - bx0, bath_h, th), _mat_tile, false)
	_add_box("wt_s1", Vector3((bx0 + 4.2 * PLAN_SCALE_X) * 0.5, bath_h * 0.5, bz1 - th * 0.5),
		Vector3(4.2 * PLAN_SCALE_X - bx0, bath_h, th), _mat_tile, false)
	_add_box("wt_s2", Vector3((5.4 * PLAN_SCALE_X + bx1) * 0.5, bath_h * 0.5, bz1 - th * 0.5),
		Vector3(bx1 - 5.4 * PLAN_SCALE_X, bath_h, th), _mat_tile, false)
	_add_box("wt_w", Vector3(bx0 + th * 0.5, bath_h * 0.5, (bz0 + bz1) * 0.5),
		Vector3(th, bath_h, bz1 - bz0), _mat_tile, false)
	_add_box("wt_e", Vector3(bx1 - th * 0.5, bath_h * 0.5, (bz0 + bz1) * 0.5),
		Vector3(th, bath_h, bz1 - bz0), _mat_tile, false)

	var kx0 := 7.4 * PLAN_SCALE_X
	var kx1 := 10.8 * PLAN_SCALE_X
	var kz0 := 2.2 * PLAN_SCALE_Z
	var kz1 := 5.4 * PLAN_SCALE_Z
	_add_box("kt_n1", Vector3((kx0 + 8.8 * PLAN_SCALE_X) * 0.5, k_h * 0.5, kz0 + th * 0.5),
		Vector3(8.8 * PLAN_SCALE_X - kx0, k_h, th), _mat_kitchen_tile, false)
	_add_box("kt_n2", Vector3((10.0 * PLAN_SCALE_X + kx1) * 0.5, k_h * 0.5, kz0 + th * 0.5),
		Vector3(kx1 - 10.0 * PLAN_SCALE_X, k_h, th), _mat_kitchen_tile, false)
	_add_box("kt_w", Vector3(kx0 + th * 0.5, k_h * 0.5, (kz0 + kz1) * 0.5),
		Vector3(th, k_h, kz1 - kz0), _mat_kitchen_tile, false)
	_add_box("kt_e", Vector3(kx1 - th * 0.5, k_h * 0.5, (kz0 + kz1) * 0.5),
		Vector3(th, k_h, kz1 - kz0), _mat_kitchen_tile, false)


# ---- 生活杂物（少量、随意、像住过）----

func _build_clutter() -> void:
	# 客厅：地毯上的旧报纸与拖鞋、电视柜旁的塑料袋
	var p1 := _furn_holder("clutter_paper", 5.9, 6.15, 14)
	_add_box("paper", Vector3(0, 0.036, 0), Vector3(0.32, 0.008, 0.44), _solid(Color(0.78, 0.76, 0.7), 0.95), false, p1)
	_add_box("paper2", Vector3(0.02, 0.043, -0.06), Vector3(0.3, 0.006, 0.22), _solid(Color(0.74, 0.72, 0.67), 0.95), false, p1)
	var s1 := _furn_holder("clutter_slip_liv", 6.35, 6.95, -24)
	for sx in [-1.0, 1.0]:
		_add_box("slipper", Vector3(sx * 0.065, 0.05, 0), Vector3(0.1, 0.035, 0.27), _solid(Color(0.3, 0.32, 0.36), 0.9), false, s1)
	var p2 := _furn_holder("clutter_bag_liv", 4.35, 5.3, 38)
	_add_box("bag", Vector3(0, 0.1, 0), Vector3(0.3, 0.18, 0.24), _mat_plastic, false, p2)
	_add_box("bag2", Vector3(0.06, 0.21, 0.03), Vector3(0.16, 0.1, 0.14), _mat_plastic, false, p2)

	# 厨房：水槽边的碗筷、杯子、洗洁精、抹布
	var kp := _furn_holder("clutter_kitchen", 10.4, 3.35, 90)
	_ext_bowl(kp, Vector3(0, 0.96, 0.12))
	var bowl2 := _ext_bowl(kp, Vector3(0.02, 1.01, 0.12))
	bowl2.scale = Vector3(0.85, 0.8, 0.85)
	_ext_cup(kp, Vector3(0.16, 0.965, -0.18))
	var soap := MeshInstance3D.new()
	var soap_m := CylinderMesh.new()
	soap_m.top_radius = 0.03
	soap_m.bottom_radius = 0.036
	soap_m.height = 0.19
	soap.mesh = soap_m
	soap.material_override = _mat_detergent
	soap.position = Vector3(-0.18, 1.06, 0.42)
	kp.add_child(soap)
	_add_box("soap_pump", Vector3(-0.18, 1.18, 0.42), Vector3(0.035, 0.06, 0.035), _mat_white, false, kp)
	_add_box("rag", Vector3(0.14, 0.945, 0.62), Vector3(0.16, 0.02, 0.13), _ext_cloth[1], false, kp)

	# 卫生间：洗手台上的漱口杯、马桶边的洁厕剂
	var bp := _furn_holder("clutter_bath", 5.6, 1.22, 0)
	_ext_cup(bp, Vector3(0.16, 0.905, 0.05), _mat_porcelain)
	# 马桶上方置物架（木板+托架）+ 一瓶清洁剂
	var shelf := _furn_holder("bath_shelf", 3.78, 2.55, 90)
	_add_box("shelf_board", Vector3(0.32, 1.35 * OBJ_SCALE, 0.05), Vector3(0.55, 0.04, 0.3), _mat_wood, false, shelf)
	for sx in [-1.0, 1.0]:
		_add_box("shelf_bracket", Vector3(0.32 + sx * 0.2, 1.24 * OBJ_SCALE, 0.05),
			Vector3(0.035, 0.22, 0.025), _mat_metal, false, shelf)
	var cl := _furn_holder("clutter_bath_clean", 4.75, 2.9, 15)
	var bottle := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.04
	bm.bottom_radius = 0.05
	bm.height = 0.28
	bottle.mesh = bm
	bottle.material_override = _mat_detergent
	bottle.position = Vector3(0, 0.15, 0)
	cl.add_child(bottle)

	# 次卧：书桌上的纸巾盒（抽出一截）+ 床上搭着的衣服
	var desk := scene_get("desk")
	_add_box("tissue", Vector3(0.35, 0.85, -0.12), Vector3(0.26, 0.15, 0.14), _solid(Color(0.72, 0.68, 0.6), 0.9), false, desk)
	_add_box("tissue_out", Vector3(0.35, 0.945, -0.12), Vector3(0.1, 0.06, 0.08), _mat_white, false, desk)
	var sb := _bed2_holder
	var c1 := _add_box("clothes_c1", Vector3(0.05, 0.635, 0.28), Vector3(0.38, 0.045, 0.32), _ext_cloth[2], false, sb)
	c1.rotation.y = deg_to_rad(7)
	var c2 := _add_box("clothes_c2", Vector3(-0.08, 0.632, 0.42), Vector3(0.3, 0.04, 0.26), _ext_cloth[1], false, sb)
	c2.rotation.y = deg_to_rad(-9)
	var drape := Node3D.new()
	sb.add_child(drape)
	drape.position = Vector3(0.42 * OBJ_SCALE, 0, 0.3 * OBJ_SCALE)
	drape.rotation.y = PI * 0.5
	_curtain_panel(drape, 0.36, 0.28, 0.02, 2, 0.34, _ext_cloth[0])

	# 主卧：床头柜边叠好的衣服、床边拖鞋
	var mb := _bed1_holder
	_add_box("clothes_f1", Vector3(0.55, 0.655, -0.45), Vector3(0.4, 0.1, 0.32), _ext_cloth[1], false, mb)
	_add_box("clothes_f2", Vector3(0.52, 0.7, -0.42), Vector3(0.36, 0.08, 0.28), _ext_cloth[2], false, mb)
	var ms := _furn_holder("clutter_slip_master", 3.05, 7.0, 12)
	for sx in [-1.0, 1.0]:
		_add_box("slipper", Vector3(sx * 0.06, 0.05, 0), Vector3(0.1, 0.035, 0.26), _solid(Color(0.42, 0.36, 0.3), 0.9), false, ms)

	# 玄关：门口拖鞋
	var es := _furn_holder("clutter_slip_entry", 10.15, 9.3, -8)
	for sx in [-1.0, 1.0]:
		_add_box("slipper", Vector3(sx * 0.065, 0.05, 0), Vector3(0.1, 0.035, 0.27), _solid(Color(0.36, 0.38, 0.42), 0.9), false, es)


func scene_get(n: String) -> Node3D:
	return get_node_or_null(n) as Node3D


func _ext_bowl(parent: Node3D, pos: Vector3) -> MeshInstance3D:
	var bowl := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.085
	bm.bottom_radius = 0.045
	bm.height = 0.055
	bowl.mesh = bm
	bowl.material_override = _mat_porcelain
	bowl.position = pos
	parent.add_child(bowl)
	return bowl


func _ext_cup(parent: Node3D, pos: Vector3, mat: StandardMaterial3D = null) -> void:
	var cup := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.038
	cm.bottom_radius = 0.032
	cm.height = 0.095
	cup.mesh = cm
	cup.material_override = mat if mat != null else _mat_white
	cup.position = pos
	parent.add_child(cup)


# ---- 插座与开关（发黄旧塑料，贴墙）----

func _build_socket(name: String, x: float, z: float, rot_y: float, kind: String = "socket") -> void:
	var holder := _furn_holder(name, x, z, rot_y)
	var py := 0.32 * OBJ_SCALE if kind == "socket" else 1.15 * OBJ_SCALE
	var sz := Vector3(0.09, 0.13, 0.02 * OBJ_SCALE) if kind == "socket" else Vector3(0.09, 0.11, 0.02 * OBJ_SCALE)
	_add_box("plate", Vector3(0, py, 0.011 * OBJ_SCALE), sz, _mat_plastic_old, false, holder)
	if kind == "socket":
		for sx in [-1.0, 1.0]:
			_add_box("hole", Vector3(sx * 0.02, py, 0.023 * OBJ_SCALE),
				Vector3(0.016, 0.02, 0.005 * OBJ_SCALE), _mat_screen, false, holder)
	else:
		_add_box("rocker", Vector3(0, py, 0.024 * OBJ_SCALE),
			Vector3(0.05, 0.06, 0.008 * OBJ_SCALE), _mat_plastic_old, false, holder)


func _build_socket_placements() -> void:
	_build_socket("socket_liv", 5.4, 4.78, 180)          # 客厅北墙（走廊侧）
	_build_socket("socket_liv2", 7.3, 8.28, 180)         # 客厅南墙
	_build_socket("socket_second", 3.48, 0.9, 90)        # 次卧东墙书桌旁
	_build_socket("socket_master", 0.12, 5.6, 90)        # 主卧西墙
	_build_socket("socket_kitchen", 10.68, 4.8, 270)     # 厨房东墙
	_build_socket("socket_bath", 4.05, 1.12, 0, "switch") # 卫生间门口（开关）
	_build_socket("switch_hall", 7.32, 3.16, 180, "switch") # 走廊进门开关
	_build_socket("switch_entry", 9.1, 9.58, 0, "switch")   # 玄关开关


func _curtain_panel(parent: Node3D, width: float, height: float, depth: float,
		waves: int, bottom_y: float, cloth_mat: Material = null) -> MeshInstance3D:
	# 真实布料：正弦截面网格（连续褶皱），双面材质，法线沿波形
	var N := 28
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in range(N + 1):
		var t := float(i) / float(N)
		var x := (t - 0.5) * width
		var z := sin(t * TAU * float(waves)) * depth
		var dzdx := cos(t * TAU * float(waves)) * TAU * float(waves) * depth / width
		var nrm := Vector3(-dzdx, 0.0, 1.0).normalized()
		verts.append(Vector3(x, height, z))
		verts.append(Vector3(x, 0.0, z * 1.3))
		norms.append(nrm)
		norms.append(nrm)
		uvs.append(Vector2(t * 2.0, 0.0))
		uvs.append(Vector2(t * 2.0, 1.0))
	for i in range(N):
		var a := i * 2
		idx.append_array([a, a + 1, a + 2, a + 2, a + 1, a + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "curtain_cloth"
	mi.mesh = mesh
	var base_mat: StandardMaterial3D = _mat_curtain if cloth_mat == null else cloth_mat as StandardMaterial3D
	var mat: StandardMaterial3D = base_mat.duplicate()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position.y = bottom_y
	parent.add_child(mi)
	var hem := _solid(Color(0.55, 0.5, 0.42), 0.95) if cloth_mat == _mat_white else _mat_curtain
	_add_box("cloth_hem", Vector3(0, 0.012, 0), Vector3(width, 0.018, 0.025), hem, false, mi)
	return mi


func _soft_pillow(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 24
	m.rings = 12
	var mi := MeshInstance3D.new()
	mi.name = "soft_pillow"
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.scale = size
	parent.add_child(mi)
