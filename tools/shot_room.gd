extends SceneTree
## 临时工具：把自由相机摆到各房间门口，检查土建是否成立。
## 用法：godot --path . --script tools/shot_room.gd

const SHOTS := [
	{"name": "entry", "pos": Vector3(7.050, 1.60, 12.325), "target": Vector3(7.050, 1.35, 8.060)},
	{"name": "living", "pos": Vector3(6.600, 1.60, 7.515), "target": Vector3(9.900, 1.15, 11.780)},
	{"name": "master", "pos": Vector3(4.800, 1.60, 8.680), "target": Vector3(1.650, 1.20, 11.780)},
	{"name": "second", "pos": Vector3(4.800, 1.60, 4.495), "target": Vector3(1.500, 1.20, 1.085)},
	{"name": "kitchen", "pos": Vector3(12.150, 1.60, 7.595), "target": Vector3(15.000, 1.15, 4.340)},
	{"name": "bath", "pos": Vector3(7.20, 1.60, 4.60), "target": Vector3(5.90, 1.00, 2.20)},
	{"name": "storage", "pos": Vector3(14.100, 1.60, 3.100), "target": Vector3(13.800, 1.00, 0.930)},
	{"name": "debug_se", "pos": Vector3(8.80, 1.60, 11.90), "target": Vector3(15.00, 1.30, 11.00)},
	{"name": "corridor", "pos": Vector3(10.500, 1.60, 5.965), "target": Vector3(5.850, 1.45, 5.965)},
]

func _initialize() -> void:
	_run()

func _run() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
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
