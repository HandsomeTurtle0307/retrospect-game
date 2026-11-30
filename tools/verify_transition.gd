extends SceneTree
## 转场自检：手动实例化转场服务，确认「压黑 → 换场景 → 淡出」整条链路能走通。
## 用法：godot --headless --path . --script tools/verify_transition.gd --log-file /tmp/t.log

func _initialize() -> void:
	_run()


func _run() -> void:
	var transition: Node = load("res://scripts/core/scene_transition.gd").new()
	root.add_child(transition)

	await create_timer(0.3).timeout
	transition.change_scene("res://scenes/ui/settings_menu.tscn")

	await create_timer(1.5).timeout
	var current: Node = current_scene
	var name_text: String = current.name if current != null else "<null>"
	print("当前场景 = ", name_text)
	print("转场结束" if name_text == "Settings" else "转场失败")
	quit(0 if name_text == "Settings" else 1)
