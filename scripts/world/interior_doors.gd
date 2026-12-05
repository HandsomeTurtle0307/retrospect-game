extends Node3D
## 当前“我家”的室内木门与 F 键交互。只处理本户，不碰邻居和楼梯间。

const INTERACT_RANGE := 2.2
const DOOR_OPEN_TIME := 0.38
const WOOD_ALBEDO := preload("res://assets/textures/pbr/Wood098/albedo.jpg")
const WOOD_NORMAL := preload("res://assets/textures/pbr/Wood098/normal.jpg")
const WOOD_ROUGH := preload("res://assets/textures/pbr/Wood098/rough.jpg")
const INTERACT_CIRCLE := preload("res://assets/ui/interact_circle.png")
const KEY_FONT := preload("res://assets/fonts/NotoSansSC-Bold.otf")
const DOOR_OPEN_SOUND := preload("res://assets/audio/doors/door_open.mp3")
const DOOR_CLOSE_SOUND := preload("res://assets/audio/doors/door_close.mp3")

var _player: Node3D
var _doors: Array[Dictionary] = []
var _nearest: Dictionary = {}
var _wood: StandardMaterial3D
var _wood_dark: StandardMaterial3D
var _metal: StandardMaterial3D
var _key_label := "F"
var _keycode := KEY_F


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_player = get_parent().get_node("Player") as Node3D
	_key_label = GameSettings.interact_key.to_upper()
	_keycode = OS.find_keycode_from_string(_key_label)
	if _keycode == 0:
		_keycode = KEY_F
		_key_label = "F"
	_make_materials()
	_make_doors()
	_add_entry_floor_patch()


func _add_entry_floor_patch() -> void:
	# 入户门洞下原本露出白色结构楼板，用同款木地板补到门线，避免视觉断层。
	var source := get_parent().get_node_or_null("Architecture/Floor_Living_Oak") as MeshInstance3D
	if source == null or source.material_override == null:
		return
	var patch := MeshInstance3D.new()
	patch.name = "EntryFloorPatch"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.24, 0.006, 0.90)
	patch.mesh = mesh
	patch.material_override = source.material_override
	patch.position = Vector3(7.708, 0.0215, 5.85)
	add_child(patch)


func _make_materials() -> void:
	_wood = StandardMaterial3D.new()
	_wood.albedo_texture = WOOD_ALBEDO
	_wood.albedo_color = Color(0.60, 0.46, 0.33)
	_wood.normal_enabled = true
	_wood.normal_texture = WOOD_NORMAL
	_wood.normal_scale = 0.32
	_wood.roughness_texture = WOOD_ROUGH
	_wood.roughness = 0.78
	_wood.metallic = 0.0
	_wood.uv1_scale = Vector3(1.2, 1.2, 1.2)

	_wood_dark = _wood.duplicate()
	_wood_dark.albedo_color = Color(0.43, 0.32, 0.22)
	_wood_dark.roughness = 0.86

	_metal = StandardMaterial3D.new()
	_metal.albedo_color = Color(0.30, 0.29, 0.26)
	_metal.metallic = 0.45
	_metal.roughness = 0.55


func _make_doors() -> void:
	# 水平门洞：卧室门，铰链在左侧，向卧室内开。
	_add_door("Door_Bedroom2", Vector3(2.58, 0.0, 3.66),
		Vector3(0.84, 2.02, 0.045), Vector3(0.42, 1.025, 0.0), -90.0, "x")
	# 垂直门洞：卫生间、主卧、入户门，向房间/门厅内开。
	_add_door("Door_Bathroom", Vector3(2.16, 0.0, 4.30),
		Vector3(0.045, 2.02, 0.84), Vector3(0.0, 1.025, 0.42), 90.0, "z")
	_add_door("Door_Master", Vector3(3.58, 0.0, 6.45),
		Vector3(0.045, 2.02, 0.84), Vector3(0.0, 1.025, 0.42), 90.0, "z")
	_add_door("Door_Entry", Vector3(7.708, 0.0, 5.40),
		Vector3(0.045, 2.02, 0.84), Vector3(0.0, 1.025, 0.42), 90.0, "z")
	# 底层单元入口门，位于楼梯间北侧门洞。
	_add_door("Door_UnitEntrance", Vector3(8.628, -12.0, -0.13),
		Vector3(0.98, 2.08, 0.06), Vector3(0.49, 1.08, 0.0), 90.0, "x")


func _add_door(node_name: String, hinge: Vector3, size: Vector3, offset: Vector3,
		open_deg: float, axis: String) -> void:
	var body := AnimatableBody3D.new()
	body.name = node_name
	body.position = hinge
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name + "_Leaf"
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _wood
	mesh_instance.position = offset
	body.add_child(mesh_instance)

	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.name = node_name + "_Collision"
	collider.shape = shape
	collider.position = offset
	body.add_child(collider)

	_add_door_panels(body, size, offset, axis)
	_add_handle(body, size, offset, axis)
	var prompt := _add_prompt(body, size, offset, axis)
	var audio := AudioStreamPlayer3D.new()
	audio.name = node_name + "_Sound"
	audio.stream = DOOR_OPEN_SOUND
	audio.volume_db = -3.0
	audio.unit_size = 2.0
	audio.max_distance = 12.0
	audio.position = Vector3(0, 1.1, 0)
	body.add_child(audio)

	var info := {
		"body": body,
		"offset": offset,
		"prompt_point": body.to_global(offset),
		"prompt": prompt,
		"audio": audio,
		"open_deg": open_deg,
		"is_open": false,
		"animating": false,
		"node_name": node_name,
	}
	_doors.append(info)


func _add_door_panels(body: AnimatableBody3D, size: Vector3, offset: Vector3, axis: String) -> void:
	var panel_depth := 0.012
	for side in [-1.0, 1.0]:
		for k in 2:
			var panel := MeshInstance3D.new()
			var pmesh := BoxMesh.new()
			if axis == "z":
				pmesh.size = Vector3(panel_depth, 0.54, 0.52)
				panel.position = Vector3(
					offset.x + side * (size.x * 0.5 + panel_depth * 0.5),
					0.72 + k * 0.62,
					offset.z)
			else:
				pmesh.size = Vector3(0.52, 0.54, panel_depth)
				panel.position = Vector3(
					offset.x,
					0.72 + k * 0.62,
					offset.z + side * (size.z * 0.5 + panel_depth * 0.5))
			panel.mesh = pmesh
			panel.material_override = _wood_dark
			body.add_child(panel)


func _add_handle(body: AnimatableBody3D, size: Vector3, offset: Vector3, axis: String) -> void:
	var handle := MeshInstance3D.new()
	var hmesh := BoxMesh.new()
	if axis == "z":
		hmesh.size = Vector3(0.035, 0.06, 0.18)
		handle.position = Vector3(offset.x - 0.035, 1.0, offset.z + size.z * 0.30)
	else:
		hmesh.size = Vector3(0.18, 0.06, 0.035)
		handle.position = Vector3(offset.x + size.x * 0.30, 1.0, offset.z - 0.035)
	handle.mesh = hmesh
	handle.material_override = _metal
	body.add_child(handle)


func _add_prompt(body: AnimatableBody3D, size: Vector3, offset: Vector3, axis: String) -> Node3D:
	var prompt := Node3D.new()
	prompt.name = "InteractPrompt"
	if axis == "z":
		prompt.position = Vector3(offset.x - 0.08, 1.10, offset.z + size.z * 0.30)
	else:
		prompt.position = Vector3(offset.x + size.x * 0.30, 1.10, offset.z - 0.08)

	var sprite := Sprite3D.new()
	sprite.texture = INTERACT_CIRCLE
	sprite.pixel_size = 0.0009
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.no_depth_test = true
	sprite.render_priority = 0
	sprite.modulate = Color(1, 1, 1, 1)
	prompt.add_child(sprite)

	var key := Label3D.new()
	key.text = _key_label
	key.font = KEY_FONT
	key.font_size = 64
	key.pixel_size = 0.0008
	key.modulate = Color(0.0, 0.0, 0.0, 1.0)
	key.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	key.no_depth_test = true
	key.render_priority = 1
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.position = Vector3(0, 0, 0.003)
	prompt.add_child(key)
	prompt.visible = false
	body.add_child(prompt)
	return prompt


func _process(_delta: float) -> void:
	if _player == null:
		return
	var best: Dictionary = {}
	var best_dist := INTERACT_RANGE
	var player_pos := _player.global_position
	for door in _doors:
		(door["prompt"] as Node3D).visible = false
	for door in _doors:
		var point: Vector3 = door["prompt_point"]
		var dist := player_pos.distance_to(point)
		if dist < best_dist:
			best_dist = dist
			best = door
	_nearest = best
	if not _nearest.is_empty():
		(_nearest["prompt"] as Node3D).visible = true


func _unhandled_input(event: InputEvent) -> void:
	if _nearest.is_empty() or bool(_nearest["animating"]):
		return
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == _keycode or event.physical_keycode == _keycode):
		get_viewport().set_input_as_handled()
		_toggle_door(_nearest)


func _toggle_door(door: Dictionary) -> void:
	if bool(door["animating"]):
		return
	var body := door["body"] as AnimatableBody3D
	var opening := not bool(door["is_open"])
	var audio := door["audio"] as AudioStreamPlayer3D
	audio.stream = DOOR_OPEN_SOUND if opening else DOOR_CLOSE_SOUND
	audio.play()
	door["animating"] = true
	var target := deg_to_rad(float(door["open_deg"])) if opening else 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(body, "rotation:y", target, DOOR_OPEN_TIME)
	tween.finished.connect(func() -> void:
		door["is_open"] = opening
		door["animating"] = false
	)
	door["is_open"] = opening
