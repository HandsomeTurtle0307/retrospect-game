extends SceneTree
## 临时工具：把自由相机摆到各房间门口，检查土建是否成立。
## 用法：godot --path . --script tools/shot_room.gd

const SHOTS := [
	{"name": "entry", "pos": Vector3(9.400, 2.40, 16.301), "target": Vector3(9.400, 2.03, 10.660)},
	{"name": "living", "pos": Vector3(8.800, 2.40, 9.939), "target": Vector3(13.200, 1.72, 15.580)},
	{"name": "master", "pos": Vector3(6.400, 2.40, 11.480), "target": Vector3(2.200, 1.80, 15.580)},
	{"name": "second", "pos": Vector3(6.400, 2.40, 5.945), "target": Vector3(2.000, 1.80, 1.435)},
	{"name": "kitchen", "pos": Vector3(16.200, 2.40, 10.045), "target": Vector3(20.000, 1.72, 5.740)},
	{"name": "bath", "pos": Vector3(9.600, 2.40, 6.084), "target": Vector3(7.867, 1.50, 2.910)},
	{"name": "storage", "pos": Vector3(18.800, 2.40, 4.100), "target": Vector3(18.400, 1.50, 1.230)},
	{"name": "debug_se", "pos": Vector3(11.733, 2.40, 15.739), "target": Vector3(20.000, 1.95, 14.548)},
	{"name": "debug_top", "pos": Vector3(-6.00, 20.00, -6.00), "target": Vector3(10.80, 0.00, 9.00)},
	{"name": "debug_entry", "pos": Vector3(19.80, 2.30, 17.90), "target": Vector3(19.80, 1.60, 19.885)},
	{"name": "corridor", "pos": Vector3(14.000, 2.40, 7.889), "target": Vector3(7.800, 2.17, 7.889)},
]

func _initialize() -> void:
	_run()

func _run() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 20:
		await process_frame

	# 俯瞰调试：隐藏天花与灯罩（_ready 延迟一帧，必须 await 后执行）
	for room_entry in scene.ROOMS:
		var cnode := scene.get_node_or_null("ceiling_" + str(room_entry["name"])) as MeshInstance3D
		if cnode != null:
			cnode.visible = false
	for _i in 20:
		await process_frame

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
		cam.global_position = shot["pos"]
		cam.look_at(shot["target"], Vector3.UP)
		for _i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.workbuddy/room_%s.png" % shot["name"])
		print("captured ", shot["name"])
	quit()
