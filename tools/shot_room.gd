extends SceneTree
## 临时工具：把自由相机摆到各房间门口，检查土建是否成立。
## 用法：godot --path . --script tools/shot_room.gd

const SHOTS := [
	{"name": "entry", "pos": Vector3(11.515, 2.40, 19.879), "target": Vector3(11.515, 2.03, 13.000)},
	{"name": "living", "pos": Vector3(10.780, 2.40, 12.121), "target": Vector3(16.170, 1.72, 19.000)},
	{"name": "master", "pos": Vector3(7.840, 2.40, 14.000), "target": Vector3(2.695, 1.80, 19.000)},
	{"name": "second", "pos": Vector3(7.840, 2.40, 7.250), "target": Vector3(2.450, 1.80, 1.750)},
	{"name": "kitchen", "pos": Vector3(19.845, 2.40, 12.250), "target": Vector3(24.500, 1.72, 7.000)},
	{"name": "bath", "pos": Vector3(11.760, 2.40, 7.420), "target": Vector3(9.637, 1.50, 3.549)},
	{"name": "storage", "pos": Vector3(23.030, 2.40, 5.000), "target": Vector3(22.540, 1.50, 1.500)},
	{"name": "debug_se", "pos": Vector3(14.373, 2.40, 19.194), "target": Vector3(24.500, 1.95, 17.741)},
	{"name": "debug_top", "pos": Vector3(-6.00, 20.00, -6.00), "target": Vector3(13.230, 0.00, 10.976)},
	{"name": "debug_entry", "pos": Vector3(24.255, 2.30, 21.829), "target": Vector3(24.255, 1.60, 24.250)},
	{"name": "debug_dining", "pos": Vector3(19.500, 1.60, 12.800), "target": Vector3(24.500, 1.20, 16.500)},
	{"name": "debug_pillar", "pos": Vector3(18.000, 2.30, 10.500), "target": Vector3(22.500, 2.20, 6.000)},
	{"name": "debug_rusty", "pos": Vector3(5.500, 2.20, 5.500), "target": Vector3(0.500, 1.50, 3.000)},
	{"name": "corridor", "pos": Vector3(17.150, 2.40, 9.621), "target": Vector3(9.555, 2.17, 9.621)},
]

func _initialize() -> void:
	_run()

func _run() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 20:
		await process_frame
	# 俯瞰调试：只在 debug_top 机位隐藏天花，其余机位保持天花
	var _hidden_ceilings: Array[Node3D] = []

	var player: Node3D = scene.get_node("Player")
	player.set_physics_process(false)
	player.get_node("Head/Camera3D").current = false

	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.05
	cam.far = 60.0
	scene.add_child(cam)
	cam.current = true

	for shot in SHOTS:
		if shot["name"] == "debug_top":
			for room_entry in scene.ROOMS:
				var cn := scene.get_node_or_null("ceiling_" + str(room_entry["name"])) as MeshInstance3D
				if cn != null:
					cn.visible = false
					_hidden_ceilings.append(cn)
		elif _hidden_ceilings.size() > 0:
			for cn in _hidden_ceilings:
				cn.visible = true
			_hidden_ceilings.clear()
		cam.global_position = shot["pos"]
		cam.look_at(shot["target"], Vector3.UP)
		for _i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.workbuddy/room_%s.png" % shot["name"])
		print("captured ", shot["name"])
	quit()
