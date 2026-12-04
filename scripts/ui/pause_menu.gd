extends CanvasLayer
## 暂停菜单：只负责暂停/恢复、重开当前场景和返回主菜单。
## 不修改玩家、相机、场景或渲染设置。

const WORLD_SCENE := "res://scenes/world/room.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var overlay: ColorRect = $Overlay
@onready var continue_button: Button = $Overlay/Center/Panel/Continue
@onready var restart_button: Button = $Overlay/Center/Panel/Restart
@onready var main_menu_button: Button = $Overlay/Center/Panel/MainMenu

var _paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	visible = false
	_wire_button(continue_button)
	_wire_button(restart_button)
	_wire_button(main_menu_button)
	continue_button.pressed.connect(_resume)
	restart_button.pressed.connect(_restart)
	main_menu_button.pressed.connect(_open_main_menu)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	# 先吃掉 ESC，避免 Player 的旧 ESC 逻辑同时切到主菜单。
	get_viewport().set_input_as_handled()
	if _paused:
		_resume()
	else:
		_pause()


func _pause() -> void:
	if _paused:
		return
	_paused = true
	get_tree().paused = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	continue_button.grab_focus()


func _resume() -> void:
	if not _paused:
		return
	_paused = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	_resume()
	SceneTransition.change_scene(WORLD_SCENE)


func _open_main_menu() -> void:
	_resume()
	SceneTransition.change_scene(MAIN_MENU_SCENE)


func _wire_button(button: Button) -> void:
	button.mouse_entered.connect(func() -> void:
		button.modulate = Color(1.0, 1.0, 1.0, 1.0))
	button.mouse_exited.connect(func() -> void:
		button.modulate = Color(1.0, 1.0, 1.0, 0.78))
	button.modulate = Color(1.0, 1.0, 1.0, 0.78)
