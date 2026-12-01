extends SceneTree
func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	print("immediate children: ", scene.get_children().size())
	print("immediate ceiling_second: ", scene.get_node_or_null("ceiling_second"))
	await process_frame
	print("after 1 frame ceiling_second: ", scene.get_node_or_null("ceiling_second"))
	await process_frame
	print("after 2 frames children: ", scene.get_children().size())
	quit()
