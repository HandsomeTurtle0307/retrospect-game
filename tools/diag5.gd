extends SceneTree
func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 5:
		await process_frame
	# 打印厨房东区（x 20~28, z 4~15）所有网格的全局位置与尺寸
	for mi in scene.find_children("*", "MeshInstance3D", true, false):
		var p: Vector3 = mi.global_position
		if p.x > 19.0 and p.x < 29.0 and p.z > 3.0 and p.z < 16.0:
			var sz := "?"
			if mi.mesh != null and mi.mesh is BoxMesh:
				sz = str((mi.mesh as BoxMesh).size)
			var parent_name: String = mi.get_parent().name if mi.get_parent() else "?"
			print(mi.name, " @ ", p, " parent=", parent_name, " size=", sz)
	quit()
