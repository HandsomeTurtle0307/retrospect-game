extends SceneTree
func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 5:
		await process_frame
	for c in scene.get_children():
		var n := String(c.name)
		if n.begins_with("prop_") or n.begins_with("prop_al_"):
			var mi := _first_mesh(c)
			if mi != null and mi.mesh != null:
				var aabb: AABB = mi.mesh.get_aabb()
				var s: Vector3 = c.scale
				var world := aabb.size * s.x
				print(n, "  world_size=", Vector2(world.x, world.z), " h=", world.y)
	quit()

func _first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node
	for ch in node.get_children():
		var r := _first_mesh(ch)
		if r != null:
			return r
	return null
