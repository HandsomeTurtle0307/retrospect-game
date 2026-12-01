extends SceneTree
## 临时：截设置页指定页签。用法：--script tools/shot_settings_tab.gd -- <页签序号>

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var index := 0
	if args.size() > 0:
		index = int(args[0])
	var scene: Node = load("res://scenes/ui/settings_menu.tscn").instantiate()
	root.add_child(scene)
	for _i in 8:
		await process_frame
	scene.call("_switch_tab", index, false)
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var out := "res://.workbuddy/ui_settings_tab%d.png" % index
	root.get_texture().get_image().save_png(out)
	print("captured: ", out)
	quit()
