extends SceneTree
func _initialize() -> void:
	var scene: Node = load("res://scenes/world/room.tscn").instantiate()
	root.add_child(scene)
	for _i in 5:
		await process_frame
	var found := {}
	for c in scene.get_children():
		if String(c.name).begins_with("prop_"):
			found[String(c.name)] = c.position
	for k in ["prop_Sofa_01", "prop_coffee_table_round_01", "prop_ArmChair_01", "prop_al_television_02",
			"prop_al_chinese_tea_table", "prop_al_chinese_armchair", "prop_al_potted_plant_01",
			"prop_al_old_bed_frame", "prop_al_chinese_cabinet", "shoe_cabinet", "prop_al_power_box_01"]:
		print(k, " -> ", found.get(k, "MISSING"))
	print("prop count: ", found.size())
	var cl := scene.get_node_or_null("ceiling_living")
	print("ceiling_living: ", cl, " visible: ", cl.visible if cl else "-")
	quit()
