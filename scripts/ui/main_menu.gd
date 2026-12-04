extends Control
## 主菜单。
## 动效原则：进场时元素依次浮起（0.6s 内完成），悬停只做亮度补间 —— 不加缩放、不加弹跳。
## 越安静，进游戏后的变化才越容易被察觉。

const SETTINGS_SCENE := "res://scenes/ui/settings_menu.tscn"
const GAME_SCENE := "res://scenes/world/room.tscn"

const DIM := Color(0.82, 0.82, 0.80, 1.0)
const HOVER_TIME := 0.16
const RISE := 16.0

@onready var content: MarginContainer = $Content
@onready var title_block: VBoxContainer = $Content/Column/TitleBlock
@onready var menu: VBoxContainer = $Content/Column/Menu
@onready var notice: Label = $Content/Column/Notice
@onready var version: Label = $Version

var _notice_tween: Tween


func _ready() -> void:
	for child in menu.get_children():
		if child is Button:
			_wire(child)

	$Content/Column/Menu/BtnStart.pressed.connect(_on_start_pressed)
	$Content/Column/Menu/BtnSettings.pressed.connect(_on_settings_pressed)
	$Content/Column/Menu/BtnQuit.pressed.connect(_on_quit_pressed)

	notice.modulate.a = 0.0
	Music.play_menu_theme()
	_play_intro()


func _play_intro() -> void:
	# 整块内容从下方 16px 浮起 + 淡入
	var base := content.position
	content.position = base + Vector2(0, RISE)
	content.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "modulate:a", 1.0, 0.55)
	tween.tween_property(content, "position", base, 0.6)

	# 标题先一步到位，菜单项再逐条跟上
	title_block.modulate.a = 0.0
	var title_tween := create_tween()
	title_tween.tween_interval(0.08)
	title_tween.tween_property(title_block, "modulate:a", 1.0, 0.4) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

	var index := 0
	for child in menu.get_children():
		if child is Button:
			child.modulate = Color(DIM.r, DIM.g, DIM.b, 0.0)
			var t := create_tween()
			t.tween_interval(0.18 + index * 0.06)
			t.tween_property(child, "modulate", DIM, 0.36) \
				.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			index += 1

	version.modulate.a = 0.0
	var v := create_tween()
	v.tween_interval(0.42)
	v.tween_property(version, "modulate:a", 1.0, 0.4)


func _wire(button: Button) -> void:
	var indicator: ColorRect = button.get_node("Indicator")
	indicator.modulate.a = 0.0
	indicator.scale = Vector2(0.0, 1.0)

	button.pressed.connect(func() -> void: UiSfx.play("click", -11.0))
	button.mouse_entered.connect(_set_highlight.bind(button, true))
	button.mouse_exited.connect(_set_highlight.bind(button, false))
	button.focus_entered.connect(_set_highlight.bind(button, true))
	button.focus_exited.connect(_set_highlight.bind(button, false))


func _set_highlight(button: Button, active: bool) -> void:
	if active:
		UiSfx.play("hover", -19.0)
	var indicator: ColorRect = button.get_node("Indicator")

	if button.has_meta("hl_tween"):
		var old: Tween = button.get_meta("hl_tween")
		if old != null and old.is_valid():
			old.kill()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "modulate", Color.WHITE if active else DIM, HOVER_TIME)
	tween.tween_property(indicator, "modulate:a", 1.0 if active else 0.0, HOVER_TIME)
	tween.tween_property(indicator, "scale:x", 1.0 if active else 0.0, HOVER_TIME * 1.25)
	button.set_meta("hl_tween", tween)


func _on_start_pressed() -> void:
	if ResourceLoader.exists(GAME_SCENE):
		SceneTransition.change_scene(GAME_SCENE)
	else:
		_flash("这一章还没搭好")


func _on_settings_pressed() -> void:
	SceneTransition.change_scene(SETTINGS_SCENE)


func _on_quit_pressed() -> void:
	SceneTransition.fade_and_quit()


func _flash(text: String) -> void:
	notice.text = text
	if _notice_tween != null and _notice_tween.is_valid():
		_notice_tween.kill()
	notice.modulate.a = 0.0
	_notice_tween = create_tween()
	_notice_tween.tween_property(notice, "modulate:a", 0.75, 0.22)
	_notice_tween.tween_interval(1.3)
	_notice_tween.tween_property(notice, "modulate:a", 0.0, 0.45)
