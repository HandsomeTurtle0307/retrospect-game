extends CanvasLayer
## 场景切换服务（autoload 名：SceneTransition）。
## 作用：换场景时不要"啪"地一下跳过去，先压黑再淡出。
## 用法：SceneTransition.change_scene("res://scenes/ui/settings_menu.tscn")

const FADE_TIME := 0.28

var _veil: ColorRect
var _busy := false


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS

	_veil = ColorRect.new()
	_veil.name = "Veil"
	_veil.color = Color(0.024, 0.024, 0.027, 1.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.modulate.a = 1.0
	add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 启动时从黑场淡入，和菜单自身的入场动画叠在一起
	var tween := create_tween()
	tween.tween_property(_veil, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_SINE)


func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true

	var out := create_tween()
	out.tween_property(_veil, "modulate:a", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await out.finished

	get_tree().change_scene_to_file(path)

	# 等两帧，确保新场景已经完成 _ready
	await get_tree().process_frame
	await get_tree().process_frame

	var back := create_tween()
	back.tween_property(_veil, "modulate:a", 0.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await back.finished

	_busy = false


func fade_and_quit() -> void:
	if _busy:
		return
	_busy = true

	var out := create_tween()
	out.tween_property(_veil, "modulate:a", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await out.finished

	# 退出前把音乐收掉，避免"啪"地一声断掉
	Music.stop(0.4)
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()
