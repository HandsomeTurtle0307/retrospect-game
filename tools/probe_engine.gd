extends SceneTree
## 一次性探查：这个 Godot 4.7.2 构建里有哪些画质/超分相关的项目设置与枚举。

func _initialize() -> void:
	var keywords := ["dlss", "fsr", "xess", "upscal", "scaling_3d", "taa", "msaa", "ssao", "sdfgi", "vsync", "anti_alias"]
	print("=== ProjectSettings 命中 ===")
	for prop in ProjectSettings.get_property_list():
		var name: String = prop.name
		var lower := name.to_lower()
		for kw in keywords:
			if lower.contains(kw):
				print("%s  =  %s" % [name, ProjectSettings.get_setting(name)])
				break

	print("\n=== Viewport.Scaling3DMode ===")
	for item in ClassDB.class_get_enum_constants("Viewport", "Scaling3DMode"):
		print(item, " = ", ClassDB.class_get_integer_constant("Viewport", item))

	print("\n=== FSR 相关投影设置是否存在 ===")
	for key in ["rendering/scaling_3d/mode", "rendering/scaling_3d/scale", "rendering/anti_aliasing/quality/msaa_3d"]:
		print(key, " -> ", ProjectSettings.has_setting(key), " = ", ProjectSettings.get_setting(key))

	quit()
