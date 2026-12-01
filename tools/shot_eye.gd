extends SceneTree
## 临时：对比不同视高下的门洞透视。用法：-- tools/shot_eye.gd

const SHOTS := [
	{"name": "eye162", "y": 1.62},
	{"name": "eye155", "y": 1.55},
]

func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 20:
		await process_frame
	var cam := Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.05
	scene.add_child(cam)
	cam.current = true
	for shot in SHOTS:
		cam.position = Vector3(8.625, shot["y"], 4.8125)
		cam.look_at(Vector3(3.125, shot["y"] - 0.25, 4.8125), Vector3.UP)
		for _i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var out := "res://.workbuddy/compare_%s.png" % shot["name"]
		root.get_texture().get_image().save_png(out)
		print("captured ", out)
	quit()
