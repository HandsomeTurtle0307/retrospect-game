extends Control
## 设置页（分页式）。
## 五个页签：显示 / 画质 / 音频 / 内容 / 操作。
## 画质页的改动先进入"待应用"状态，按「应用」才真正生效 —— 避免拖一档就闪一次。
## 操作页暂时是占位（视角、键位），把位置先留出来。

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const DIM := Color(0.84, 0.84, 0.82, 1.0)
const ACTIVE_TAB := Color(1.0, 1.0, 1.0, 1.0)
const IDLE_TAB := Color(0.40, 0.39, 0.37, 1.0)
const HOVER_TIME := 0.15
const RISE := 12.0

@onready var content: MarginContainer = $Content
@onready var tabs: HBoxContainer = $Content/Column/Tabs
@onready var pages: Control = $Content/Column/Pages
@onready var hint: Label = $Content/Column/Hint
@onready var back_button: Button = $Content/Column/BtnBack
@onready var apply_button: Button = $Content/Column/Pages/Graphics/ApplyRow/Apply
@onready var dirty_label: Label = $Content/Column/Pages/Graphics/ApplyRow/Dirty
@onready var resource_label: Label = $Content/Column/Pages/Graphics/Resource

var _page_index := 0
var _pending := {}


func _ready() -> void:
	_pending = {
		"quality": GameSettings.quality,
		"antialiasing": GameSettings.antialiasing,
		"upscaler": GameSettings.upscaler,
		"render_scale": GameSettings.render_scale,
	}

	for tab in tabs.get_children():
		tab.pressed.connect(_switch_tab.bind(int(tab.get_meta("tab", 0))))
		_wire_hover(tab)

	for page in pages.get_children():
		for row in page.get_children():
			var button := row.get_node_or_null("Value") as Button
			if button == null:
				continue
			var key: String = button.get_meta("setting", "")
			button.pressed.connect(func() -> void:
				if button.disabled:
					return
				UiSfx.play("click", -11.0))
			button.pressed.connect(_cycle.bind(key))
			_wire_hover(button)

	_wire_hover(back_button)
	_wire_hover(apply_button)
	back_button.pressed.connect(func() -> void: UiSfx.play("back", -11.0))
	back_button.pressed.connect(_go_back)
	apply_button.pressed.connect(_apply_graphics)

	GameSettings.gore_visibility_changed.connect(func(_v: bool) -> void: _refresh())
	Music.play_menu_theme()

	_switch_tab(0, false)
	_refresh()

	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.timeout.connect(_update_resources)
	add_child(timer)
	timer.start()
	_update_resources()

	_play_intro()


func _play_intro() -> void:
	var base := content.position
	content.position = base + Vector2(0, RISE)
	content.modulate.a = 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(content, "modulate:a", 1.0, 0.4)
	tween.tween_property(content, "position", base, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()


# ---------------- 页签 ----------------

func _switch_tab(index: int, play_sound: bool = true) -> void:
	_page_index = index
	if play_sound:
		UiSfx.play("click", -14.0)

	var list := pages.get_children()
	for i in list.size():
		list[i].visible = i == index

	var tab_list := tabs.get_children()
	for i in tab_list.size():
		var tab: Button = tab_list[i]
		var target := ACTIVE_TAB if i == index else IDLE_TAB
		var tween := create_tween()
		tween.tween_property(tab, "modulate", target, 0.2)

	hint.text = "点击右侧数值切换　·　Esc 返回" if index == 1 else "Esc 返回"


# ---------------- 交互 ----------------

func _wire_hover(button: Button) -> void:
	button.modulate = DIM if button != back_button else Color(0.82, 0.82, 0.80, 1.0)
	button.mouse_entered.connect(_set_highlight.bind(button, true))
	button.mouse_exited.connect(_set_highlight.bind(button, false))
	button.focus_entered.connect(_set_highlight.bind(button, true))
	button.focus_exited.connect(_set_highlight.bind(button, false))


func _set_highlight(button: Button, active: bool) -> void:
	if active:
		UiSfx.play("hover", -19.0)
	var old: Tween = button.get_meta("hl_tween", null) if button.has_meta("hl_tween") else null
	if old != null and old.is_valid():
		old.kill()

	var target := Color.WHITE if active else (DIM if button != back_button else Color(0.82, 0.82, 0.80, 1.0))
	var tween := create_tween()
	tween.tween_property(button, "modulate", target, HOVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	button.set_meta("hl_tween", tween)


func _cycle(key: String) -> void:
	match key:
		"display_resolution":
			var options := _resolution_options()
			var index := options.find(GameSettings.resolution)
			GameSettings.set_resolution(options[(index + 1) % options.size()])
		"display_window":
			GameSettings.set_window_mode(
				(GameSettings.window_mode + 1) % GameSettings.WINDOW_MODE_NAMES.size())
		"display_vsync":
			GameSettings.set_vsync(not GameSettings.vsync_enabled)

		"graphics_quality":
			_set_pending_quality((_pending["quality"] + 1) % GameSettings.QUALITY_NAMES.size())
		"graphics_aa":
			_pending["antialiasing"] = (_pending["antialiasing"] + 1) % GameSettings.AA_NAMES.size()
		"graphics_upscaler":
			_pending["upscaler"] = (_pending["upscaler"] + 1) % GameSettings.UPSCALER_NAMES.size()
		"graphics_scale":
			var scales: Array = GameSettings.RENDER_SCALES
			var at := scales.find(_pending["render_scale"])
			_pending["render_scale"] = scales[(at + 1) % scales.size()]

		"audio_music":
			var steps: Array = GameSettings.MUSIC_VOLUME_STEPS
			var mi := steps.find(GameSettings.music_volume)
			GameSettings.set_music_volume(steps[(mi + 1) % steps.size()])
		"audio_sfx":
			var sfx_steps: Array = GameSettings.MUSIC_VOLUME_STEPS
			var si: int = sfx_steps.find(GameSettings.sfx_volume)
			GameSettings.set_sfx_volume(sfx_steps[(si + 1) % sfx_steps.size()])

		"content_gore":
			GameSettings.set_show_gore(not GameSettings.show_gore)

	_refresh()


func _set_pending_quality(q: int) -> void:
	# 画质档位是一组默认值的打包，规则与 GameSettings.set_quality 一致
	_pending["quality"] = q
	match q:
		GameSettings.Quality.LOW:
			_pending["antialiasing"] = GameSettings.AntiAliasing.OFF
			_pending["render_scale"] = 0.67
		GameSettings.Quality.MEDIUM:
			_pending["antialiasing"] = GameSettings.AntiAliasing.FXAA
			_pending["render_scale"] = 0.85
		GameSettings.Quality.HIGH:
			_pending["antialiasing"] = GameSettings.AntiAliasing.FXAA
			_pending["render_scale"] = 0.85
		GameSettings.Quality.ULTRA:
			_pending["antialiasing"] = GameSettings.AntiAliasing.MSAA_2X
			_pending["render_scale"] = 1.0


func _apply_graphics() -> void:
	if not _is_dirty():
		return
	UiSfx.play("confirm", -11.0)
	GameSettings.apply_graphics(
		_pending["quality"], _pending["antialiasing"],
		_pending["upscaler"], _pending["render_scale"])
	_refresh()


func _is_dirty() -> bool:
	return _pending["quality"] != GameSettings.quality \
		or _pending["antialiasing"] != GameSettings.antialiasing \
		or _pending["upscaler"] != GameSettings.upscaler \
		or not is_equal_approx(_pending["render_scale"], GameSettings.render_scale)


func _resolution_options() -> Array:
	var options: Array = GameSettings.RESOLUTIONS.duplicate()
	var native := DisplayServer.screen_get_size(get_window().current_screen)
	if not options.has(native):
		options.append(native)
	return options


# ---------------- 刷新 ----------------

func _refresh() -> void:
	_set_row("display_resolution", "%d × %d" % [GameSettings.resolution.x, GameSettings.resolution.y])
	_set_row("display_window", GameSettings.WINDOW_MODE_NAMES[GameSettings.window_mode])
	_set_row("display_vsync", "开" if GameSettings.vsync_enabled else "关")

	_set_row("graphics_quality", GameSettings.QUALITY_NAMES[_pending["quality"]])
	_set_row("graphics_aa", GameSettings.AA_NAMES[_pending["antialiasing"]])
	_set_row("graphics_upscaler", GameSettings.UPSCALER_NAMES[_pending["upscaler"]])
	_set_row("graphics_scale", "%d%%" % roundi(_pending["render_scale"] * 100.0))

	_set_row("audio_music", "%d%%" % GameSettings.music_volume)
	_set_row("audio_sfx", "%d%%" % GameSettings.sfx_volume)

	_set_row("content_gore", "显示" if GameSettings.show_gore else "隐藏")

	var dirty := _is_dirty()
	apply_button.disabled = not dirty
	dirty_label.text = "有未应用的修改" if dirty else ""
	hint.text = "点击右侧数值切换　·　Esc 返回" if _page_index == 1 else "Esc 返回"


func _set_row(key: String, text: String) -> void:
	for page in pages.get_children():
		for row in page.get_children():
			var button := row.get_node_or_null("Value") as Button
			if button != null and button.get_meta("setting", "") == key:
				button.text = text
				return


func _update_resources() -> void:
	var vram := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var ram := OS.get_static_memory_usage()
	var vram_text := "显存 —"
	if vram > 0:
		vram_text = "显存 %d MB" % int(vram / (1024.0 * 1024.0))
	resource_label.text = "%s　·　内存 %d MB" % [vram_text, int(ram / (1024.0 * 1024.0))]


func _go_back() -> void:
	SceneTransition.change_scene(MAIN_MENU)
