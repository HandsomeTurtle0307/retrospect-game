extends SceneTree
func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 5:
		await process_frame
	var names := []
	for c in scene.get_children():
		names.append(c.name)
	print("children(", names.size(), "): ", names)
	var sofa := scene.get_node_or_null("prop_Sofa_01")
	print("sofa global pos: ", sofa.global_position if sofa else "MISSING")
	var cam_check := scene.get_node_or_null("ceiling_living")
	print("ceiling_living: ", cam_check.name if cam_check else "MISSING")
	quit()
