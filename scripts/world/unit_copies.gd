extends Node
## 以当前“我家”白模为模板，复制其余楼层和镜像邻居户型。
## 只复制结构白模，不复制灯光、玩家、暂停菜单、天空和室外节点。

const UNIT_W := 7.828
const DEPTH := 11.45
const STAIR_W := 2.60
const BUILD_W := UNIT_W * 2.0 + STAIR_W
const FLOOR_H := 3.0
const GROUND_Y := -12.0
const USER_LEVEL := 4
const COPY_FLOOR_LIFT := 0.12

var _copies: Node3D
var _collision: StaticBody3D
var _arch: Node3D
var _openings: Node3D
var _structure: Node3D
var _door_material: Material
var _floor_material: Material


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_arch = get_parent().get_node("Architecture") as Node3D
	_openings = get_parent().get_node("Openings") as Node3D
	_structure = get_parent().get_node("Structure") as Node3D
	_collision = get_parent().get_node("Exterior/Building_Exterior_Collision") as StaticBody3D
	for c in _openings.get_children():
		if c is MeshInstance3D and c.name.begins_with("DoorFrame_Entry"):
			_door_material = (c as MeshInstance3D).material_override
			break
	for c in _arch.get_children():
		if c is MeshInstance3D and c.name == "Floor_Living_Oak":
			_floor_material = (c as MeshInstance3D).material_override
			break
	_copies = Node3D.new()
	_copies.name = "Unit_Whitebox_Copies"
	add_child(_copies)
	_build_copies()


func _build_copies() -> void:
	for f in 7:
		var y := GROUND_Y + f * FLOOR_H
		if f != USER_LEVEL:
			_make_unit("User_F%d" % (f + 1), Vector3(0.0, y, 0.0), false)
		_make_unit("Neighbor_F%d" % (f + 1), Vector3(BUILD_W, y, 0.0), true)


func _make_unit(node_name: String, origin: Vector3, mirrored: bool) -> void:
	var unit := Node3D.new()
	unit.name = node_name
	unit.position = origin
	if mirrored:
		unit.scale = Vector3(-1.0, 1.0, 1.0)
	_copies.add_child(unit)

	for group in [_arch, _openings, _structure]:
		for child in group.get_children():
			if child.name.begins_with("Floor_Base") or child.name.begins_with("Ceiling"):
				continue
			var copy: Node = child.duplicate()
			if copy is MeshInstance3D and child.name.begins_with("Floor_"):
				# 当前楼层的天花板比 3.0m 楼面厚，复制层地板抬起 12cm，避免和下层天花板共面闪烁。
				copy.position.y += COPY_FLOOR_LIFT
			unit.add_child(copy)

	_add_closed_door(unit, origin, mirrored)
	_add_door_floor(unit, mirrored)

	# 每个户型补一整块地板碰撞；可见地面仍由复制出的房间地板组成。
	var shape := BoxShape3D.new()
	shape.size = Vector3(UNIT_W, 0.12, DEPTH)
	var collider := CollisionShape3D.new()
	collider.name = node_name + "_FloorCollision"
	collider.shape = shape
	var cx := UNIT_W * 0.5
	if mirrored:
		cx = BUILD_W - UNIT_W * 0.5
	collider.position = Vector3(cx, origin.y + COPY_FLOOR_LIFT - 0.06, DEPTH * 0.5)
	_collision.add_child(collider)


func _add_door_floor(unit: Node3D, mirrored: bool) -> void:
	# 抬高楼层与楼梯间之间补一个实体门槛台阶，避免门扇悬空或出现薄板。
	if _door_material == null:
		return
	var step := MeshInstance3D.new()
	step.name = "EntryThresholdStep"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.24, 0.1545, 0.90)
	step.mesh = mesh
	step.material_override = _door_material
	step.position = Vector3(UNIT_W - 0.12, 0.06725, 5.85)
	unit.add_child(step)


func _add_closed_door(unit: Node3D, origin: Vector3, mirrored: bool) -> void:
	if _door_material == null:
		return
	var leaf := MeshInstance3D.new()
	leaf.name = "EntryDoor_Closed"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.055, 2.16, 0.85)
	leaf.mesh = mesh
	leaf.material_override = _door_material
	leaf.position = Vector3(UNIT_W - 0.12, 1.02, 5.85)
	unit.add_child(leaf)

	var shape := BoxShape3D.new()
	shape.size = Vector3(0.08, 2.16, 0.86)
	var collider := CollisionShape3D.new()
	collider.name = unit.name + "_DoorCollision"
	collider.shape = shape
	var x := UNIT_W - 0.12
	if mirrored:
		x = BUILD_W - (UNIT_W - 0.12)
	collider.position = Vector3(x, origin.y + 1.02, 5.85)
	_collision.add_child(collider)
