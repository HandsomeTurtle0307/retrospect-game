extends SceneTree
func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 5:
		await process_frame
	for c in scene.get_children():
		if String(c.name).begins_with("prop_") or String(c.name).begins_with("ext_b") or String(c.name).begins_with("curtain"):
			print(c.name, " @ ", c.position)
	quit()
