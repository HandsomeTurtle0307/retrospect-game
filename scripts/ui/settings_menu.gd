extends Control
## 设置页（分页式）。
## 五个页签：显示 / 画质 / 音频 / 内容 / 操作。
## 显示页：分辨率 / 显示模式 / 垂直同步 进"待应用"，按「应用」才真正改窗口；
##         视场角滑杆实时生效（进场景时由 Player 读取，不影响当前窗口）。
## 画质页：画质/抗锯齿/超分点选 + 渲染比例滑杆，按「应用」一次性提交。
## 音频页：两个滑杆，拖动即时生效。
## overlay_mode：由暂停菜单拉起时为 true —— 返回只关闭本页，不切场景、不播菜单音乐。

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const DIM := Color(0.84, 0.84, 0.82, 1.0)
const ACTIVE_TAB := Color(1.0, 1.0, 1.0, 1.0)
const IDLE_TAB := Color(0.40, 0.39, 0.37, 1.0)
const HOVER_TIME := 0.15
const RISE := 12.0

@onready var content: MarginContainer = $Content
@onready var tabs: HBoxContainer = $Content/Column/Tabs
@onready var pages: Control = $Content/Column/Pages
@onready var back_button: Button = $Content/Column/BtnBack
@onready var apply_button: Button = $Content/Column/Pages/Graphics/ApplyRow/Apply
@onready var dirty_label: Label = $Content/Column/Pages/Graphics/ApplyRow/Dirty
@onready var display_apply: Button = $Content/Column/Pages/Display/ApplyRow/Apply
@onready var display_dirty: Label = $Content/Column/Pages/Display/ApplyRow/Dirty
@onready var vram_fill: ColorRect = $Content/Column/Pages/Graphics/Resource/VramRow/VramBg/VramFill
@onready var vram_value: Label = $Content/Column/Pages/Graphics/Resource/VramRow/VramVal
@onready var ram_fill: ColorRect = $Content/Column/Pages/Graphics/Resource/RamRow/RamBg/RamFill
@onready var ram_value: Label = $Content/Column/Pages/Graphics/Resource/RamRow/RamVal

var overlay_mode := false
var _page_index := 0
var _pending := {}          # 画质页待应用
var _pending_display := {}  # 显示页待应用（分辨率/显示模式/垂直同步）


func _ready() -> void:
	_pending = {
		"quality": GameSettings.quality,
		"antialiasing": GameSettings.antialiasing,
		"upscaler": GameSettings.upscaler,
		"render_scale": GameSettings.render_scale,
		"shadow_quality": GameSettings.shadow_quality,
		"ssao_strength": GameSettings.ssao_strength,
	}
	_pending_display = {
		"resolution": GameSettings.resolution,
		"window_mode": GameSettings.window_mode,
		"vsync": GameSettings.vsync_enabled,
	}

	for tab in tabs.get_children():
		tab.pressed.connect(_switch_tab.bind(int(tab.get_meta("tab", 0))))
		var indicator := tab.get_node_or_null("Indicator") as ColorRect
		if indicator != null:
			indicator.modulate.a = 0.0
		_wire_hover(tab)

	for page in pages.get_children():
		for row in page.get_children():
			var button := row.get_node_or_null("Value") as Button
			if button != null:
				var key: String = button.get_meta("setting", "")
				button.pressed.connect(func() -> void:
					if button.disabled:
						return
					UiSfx.play("click", -11.0))
				button.pressed.connect(_cycle.bind(key))
				_wire_hover(button)
			var slider := row.get_node_or_null("Slider") as HSlider
			if slider != null:
				slider.value_changed.connect(_on_slider.bind(slider.get_meta("setting", "")))

	_wire_hover(back_button)
	_wire_hover(apply_button)
	_wire_hover(display_apply)
	back_button.pressed.connect(func() -> void: UiSfx.play("back", -11.0))
	back_button.pressed.connect(_go_back)
	apply_button.pressed.connect(_apply_graphics)
	display_apply.pressed.connect(_apply_display)

	GameSettings.gore_visibility_changed.connect(func(_v: bool) -> void: _refresh())
	if not overlay_mode:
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
		tween.set_parallel(true)
		tween.tween_property(tab, "modulate", target, 0.2)
		var indicator := tab.get_node_or_null("Indicator") as ColorRect
		if indicator != null:
			tween.tween_property(indicator, "modulate:a", 1.0 if i == index else 0.0, 0.2)


# ---------------- 交互 ----------------

func _wire_hover(button: Button) -> void:
	button.modulate = DIM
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

	var target := Color.WHITE if active else DIM
	var tween := create_tween()
	tween.tween_property(button, "modulate", target, HOVER_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	button.set_meta("hl_tween", tween)


func _cycle(key: String) -> void:
	match key:
		"display_resolution":
			var options := _resolution_options()
			var index := options.find(_pending_display["resolution"])
			_pending_display["resolution"] = options[(index + 1) % options.size()]
		"display_window":
			_pending_display["window_mode"] = \
				(_pending_display["window_mode"] + 1) % GameSettings.WINDOW_MODE_NAMES.size()
		"display_vsync":
			_pending_display["vsync"] = not _pending_display["vsync"]

		"graphics_quality":
			_set_pending_quality((_pending["quality"] + 1) % GameSettings.QUALITY_NAMES.size())
		"graphics_aa":
			_pending["antialiasing"] = (_pending["antialiasing"] + 1) % GameSettings.AA_NAMES.size()
		"graphics_upscaler":
			_pending["upscaler"] = (_pending["upscaler"] + 1) % GameSettings.UPSCALER_NAMES.size()
		"graphics_shadows":
			_pending["shadow_quality"] = (_pending["shadow_quality"] + 1) % GameSettings.SHADOW_NAMES.size()

		"content_gore":
			GameSettings.set_show_gore(not GameSettings.show_gore)

	_refresh()


func _on_slider(value: float, key: String) -> void:
	match key:
		"display_fov":
			GameSettings.set_fov(int(value))
			_set_slider("display_fov", int(value), "%d°" % int(value))
		"graphics_scale":
			_pending["render_scale"] = value
			_set_slider("graphics_scale", value, "%d%%" % roundi(value * 100.0))
			_refresh_graphics_dirty()
		"graphics_ssao":
			_pending["ssao_strength"] = int(value)
			_set_slider("graphics_ssao", int(value),
				"关闭" if int(value) == 0 else "%d%%" % int(value))
			_refresh_graphics_dirty()
		"audio_music":
			GameSettings.set_music_volume(int(value))
			_set_slider("audio_music", value, "%d%%" % int(value))
		"audio_sfx":
			GameSettings.set_sfx_volume(int(value))
			_set_slider("audio_sfx", value, "%d%%" % int(value))
		"audio_ambience":
			GameSettings.set_ambience_volume(int(value))
			_set_slider("audio_ambience", value, "%d%%" % int(value))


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


# ---------------- 应用 ----------------

func _apply_graphics() -> void:
	if not _is_dirty():
		return
	UiSfx.play("confirm", -11.0)
	GameSettings.apply_graphics(
		_pending["quality"], _pending["antialiasing"],
		_pending["upscaler"], _pending["render_scale"])
	GameSettings.set_shadow_quality(_pending["shadow_quality"])
	GameSettings.set_ssao_strength(_pending["ssao_strength"])
	_refresh()


func _is_dirty() -> bool:
	return _pending["quality"] != GameSettings.quality \
		or _pending["antialiasing"] != GameSettings.antialiasing \
		or _pending["upscaler"] != GameSettings.upscaler \
		or not is_equal_approx(_pending["render_scale"], GameSettings.render_scale) \
		or _pending["shadow_quality"] != GameSettings.shadow_quality \
		or _pending["ssao_strength"] != GameSettings.ssao_strength


func _apply_display() -> void:
	if not _is_display_dirty():
		return
	UiSfx.play("confirm", -11.0)
	GameSettings.set_window_mode(_pending_display["window_mode"])
	GameSettings.set_resolution(_pending_display["resolution"])
	GameSettings.set_vsync(_pending_display["vsync"])
	_pending_display = {
		"resolution": GameSettings.resolution,
		"window_mode": GameSettings.window_mode,
		"vsync": GameSettings.vsync_enabled,
	}
	_refresh()


func _is_display_dirty() -> bool:
	return _pending_display["resolution"] != GameSettings.resolution \
		or _pending_display["window_mode"] != GameSettings.window_mode \
		or _pending_display["vsync"] != GameSettings.vsync_enabled


func _resolution_options() -> Array:
	var options: Array = GameSettings.RESOLUTIONS.duplicate()
	var native := DisplayServer.screen_get_size(get_window().current_screen)
	if not options.has(native):
		options.append(native)
	return options


# ---------------- 刷新 ----------------

func _refresh() -> void:
	_set_row("display_resolution",
		"%d × %d" % [_pending_display["resolution"].x, _pending_display["resolution"].y])
	_set_row("display_window", GameSettings.WINDOW_MODE_NAMES[_pending_display["window_mode"]])
	_set_row("display_vsync", "开" if _pending_display["vsync"] else "关")
	_set_slider("display_fov", GameSettings.fov, "%d°" % GameSettings.fov)

	_set_row("graphics_quality", GameSettings.QUALITY_NAMES[_pending["quality"]])
	_set_row("graphics_aa", GameSettings.AA_NAMES[_pending["antialiasing"]])
	_set_row("graphics_upscaler", GameSettings.UPSCALER_NAMES[_pending["upscaler"]])
	_set_slider("graphics_scale", _pending["render_scale"],
		"%d%%" % roundi(_pending["render_scale"] * 100.0))
	_set_row("graphics_shadows", GameSettings.SHADOW_NAMES[_pending["shadow_quality"]])
	_set_slider("graphics_ssao", _pending["ssao_strength"],
		"关闭" if _pending["ssao_strength"] == 0 else "%d%%" % _pending["ssao_strength"])

	_set_slider("audio_music", GameSettings.music_volume, "%d%%" % GameSettings.music_volume)
	_set_slider("audio_sfx", GameSettings.sfx_volume, "%d%%" % GameSettings.sfx_volume)
	_set_slider("audio_ambience", GameSettings.ambience_volume, "%d%%" % GameSettings.ambience_volume)

	_set_row("content_gore", "显示" if GameSettings.show_gore else "隐藏")

	_refresh_graphics_dirty()
	_refresh_display_dirty()


func _refresh_graphics_dirty() -> void:
	var dirty := _is_dirty()
	apply_button.disabled = not dirty
	dirty_label.text = "有未应用的修改" if dirty else ""


func _refresh_display_dirty() -> void:
	var dirty := _is_display_dirty()
	display_apply.disabled = not dirty
	display_dirty.text = "有未应用的修改" if dirty else ""


func _set_row(key: String, text: String) -> void:
	for page in pages.get_children():
		for row in page.get_children():
			var button := row.get_node_or_null("Value") as Button
			if button != null and button.get_meta("setting", "") == key:
				button.text = text
				return


func _set_slider(key: String, value: float, text: String) -> void:
	for page in pages.get_children():
		for row in page.get_children():
			var slider := row.get_node_or_null("Slider") as HSlider
			if slider != null and slider.get_meta("setting", "") == key:
				slider.set_value_no_signal(value)
				(row.get_node("Value") as Label).text = text
				return


func _update_resources() -> void:
	# 柱状条：开方刻度——小占用也能看到一截，满条时不超过可信范围
	var vram := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var ram := OS.get_static_memory_usage()
	_set_bar(vram_fill, vram_value, int(vram / (1024.0 * 1024.0)), 4096.0)
	_set_bar(ram_fill, ram_value, int(ram / (1024.0 * 1024.0)), 8192.0)


func _set_bar(fill: ColorRect, value: Label, mb: int, cap: float) -> void:
	var frac := sqrt(clamp(float(mb) / cap, 0.0, 1.0))
	var width: float = fill.get_parent().size.x
	fill.size = Vector2(maxf(2.0, width * frac), fill.size.y)
	value.text = "%d MB" % mb


func _go_back() -> void:
	UiSfx.play("back", -11.0)
	if overlay_mode:
		queue_free()  # 暂停菜单的覆盖层：只关自己
	else:
		SceneTransition.change_scene(MAIN_MENU)
