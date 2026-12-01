extends CanvasLayer
## 暂停菜单：游戏内按 Esc 呼出。整棵树暂停，只有本层（ALWAYS）继续跑。
## 结构：继续游戏 / 设置（覆盖层）/ 返回主菜单；Esc = 继续游戏。

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const DIM := Color(0.84, 0.84, 0.82, 1.0)
const HOVER_TIME := 0.15

@onready var resume_button: Button = $Content/Column/BtnResume
@onready var settings_button: Button = $Content/Column/BtnSettings
@onready var quit_button: Button = $Content/Column/BtnQuit

var _settings: Control


func _ready() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for b: Button in [resume_button, settings_button, quit_button]:
		b.modulate = DIM
		b.mouse_entered.connect(_set_highlight.bind(b, true))
		b.mouse_exited.connect(_set_highlight.bind(b, false))
		b.focus_entered.connect(_set_highlight.bind(b, true))
		b.focus_exited.connect(_set_highlight.bind(b, false))
	resume_button.pressed.connect(func() -> void:
		UiSfx.play("click", -11.0)
		_resume())
	settings_button.pressed.connect(func() -> void:
		UiSfx.play("click", -11.0)
		_open_settings())
	quit_button.pressed.connect(func() -> void:
		UiSfx.play("back", -11.0)
		_quit_to_menu())


func _unhandled_input(event: InputEvent) -> void:
	# 设置覆盖层打开时它自己会吃掉 Esc，走不到这里
	if event.is_action_pressed("ui_cancel"):
		_resume()
		get_viewport().set_input_as_handled()


func _set_highlight(button: Button, active: bool) -> void:
	if active:
		UiSfx.play("hover", -19.0)
	var tween := create_tween()
	tween.tween_property(button, "modulate", Color.WHITE if active else DIM, HOVER_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _resume() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()


func _open_settings() -> void:
	if _settings != null:
		return
	_settings = load("res://scenes/ui/settings_menu.tscn").instantiate()
	_settings.overlay_mode = true
	add_child(_settings)


func _quit_to_menu() -> void:
	get_tree().paused = false
	SceneTransition.change_scene(MAIN_MENU)
