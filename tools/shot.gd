extends SceneTree
## 临时工具：把指定场景渲染成若干帧，用于检查动效节奏。
## 用法：godot --path . --script tools/shot.gd -- <场景路径> <输出前缀> [时间点逗号分隔]
## 例：  godot --path . --script tools/shot.gd -- res://scenes/ui/main_menu.tscn menu 0.15,0.35,0.9

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path := "res://scenes/ui/main_menu.tscn"
	var shot_name := "menu_shot"
	var times := [0.9]

	if args.size() >= 1:
		scene_path = args[0]
	if args.size() >= 2:
		shot_name = args[1]
	if args.size() >= 3:
		times = []
		for part in args[2].split(","):
			times.append(float(part))

	_capture(scene_path, shot_name, times)


func _capture(scene_path: String, shot_name: String, times: Array) -> void:
	var scene: Node = load(scene_path).instantiate()
	root.add_child(scene)

	var elapsed := 0.0
	var index := 0
	for t in times:
		await create_timer(maxf(0.0, t - elapsed)).timeout
		elapsed = t
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		var out := "res://.workbuddy/%s_%d.png" % [shot_name, index]
		image.save_png(out)
		print("captured: ", out, " at ", t, "s")
		index += 1

	quit()
