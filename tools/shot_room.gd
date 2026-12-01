extends SceneTree
## 临时工具：把自由相机摆到各房间门口，检查土建是否成立。
## 用法：godot --path . --script tools/shot_room.gd

const SHOTS := [
	{"name": "entry", "pos": Vector3(7.050, 2.40, 12.325), "target": Vector3(7.050, 2.03, 8.060)},
	{"name": "living", "pos": Vector3(6.600, 2.40, 7.515), "target": Vector3(9.900, 1.72, 11.780)},
	{"name": "master", "pos": Vector3(4.800, 2.40, 8.680), "target": Vector3(1.650, 1.80, 11.780)},
	{"name": "second", "pos": Vector3(4.800, 2.40, 4.495), "target": Vector3(1.500, 1.80, 1.085)},
	{"name": "kitchen", "pos": Vector3(12.150, 2.40, 7.595), "target": Vector3(15.000, 1.72, 4.340)},
	{"name": "bath", "pos": Vector3(7.200, 2.40, 4.600), "target": Vector3(5.900, 1.50, 2.200)},
	{"name": "storage", "pos": Vector3(14.100, 2.40, 3.100), "target": Vector3(13.800, 1.50, 0.930)},
	{"name": "debug_se", "pos": Vector3(8.800, 2.40, 11.900), "target": Vector3(15.000, 1.95, 11.000)},
	{"name": "corridor", "pos": Vector3(10.500, 2.40, 5.965), "target": Vector3(5.850, 2.17, 5.965)},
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
