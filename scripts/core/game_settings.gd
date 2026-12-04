extends Node
## 全局设置服务（autoload 名：GameSettings）。
##
## 设计约定：
## 1. 每一项设置都是「立即生效 + 立即落盘」，没有"应用/取消"按钮，避免玩家以为改了其实没生效。
## 2. 想读设置的地方直接读属性，例如 GameSettings.quality；不要自己再存一份。
## 3. 剧情/场景要判断是否显示血腥与自残内容，用：
##        if GameSettings.is_gore_visible():
##            ...
##    并监听信号以应对运行中切换：
##        GameSettings.gore_visibility_changed.connect(_on_gore_changed)
##    约定行为：隐藏时不是删场景，而是换成"留白 / 遮挡 / 声音替代"的版本，剧情推进不变。

signal setting_changed(key: String, value: Variant)
signal gore_visibility_changed(visible: bool)

const CONFIG_PATH := "user://settings.cfg"

enum WindowMode { WINDOWED, FULLSCREEN, BORDERLESS }
enum Upscaler { OFF, FSR1, FSR2 }
enum Quality { LOW, MEDIUM, HIGH, ULTRA }
enum AntiAliasing { OFF, FXAA, MSAA_2X, MSAA_4X }

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

const WINDOW_MODE_NAMES := ["窗口", "全屏", "无边框全屏"]
const QUALITY_NAMES := ["低", "中", "高", "极高"]
const UPSCALER_NAMES := ["关闭", "FSR 1", "FSR 2.2"]
const AA_NAMES := ["关闭", "FXAA", "MSAA 2×", "MSAA 4×"]
const SHADOW_NAMES := ["关闭", "低", "中", "高"]
const RENDER_SCALES := [1.0, 0.85, 0.75, 0.67, 0.5]

# ---------------- 当前值 ----------------
var window_mode: WindowMode = WindowMode.WINDOWED
var resolution: Vector2i = Vector2i(1600, 900)
var quality: Quality = Quality.HIGH
var vsync_enabled := true
var antialiasing: AntiAliasing = AntiAliasing.FXAA
var upscaler: Upscaler = Upscaler.FSR2
var render_scale := 0.85
var shadow_quality := 3
var ssao_strength := 40
var show_gore := true
var music_volume := 80  # 百分比，0 = 静音
var sfx_volume := 80    # 界面音效，百分比
var ambience_volume := 80  # 环境音（雨/车流/人声），百分比
var fov := 80           # 水平 FOV；Player 使用 Camera3D.KEEP_WIDTH 解释这个值
var interact_key := "F"


func _ready() -> void:
	load_from_disk()
	apply_all()


# ---------------- 对外 API ----------------

func is_gore_visible() -> bool:
	return show_gore


func set_window_mode(value: WindowMode) -> void:
	window_mode = value
	_apply_window()
	_persist("display", "window_mode", int(value))


func set_resolution(value: Vector2i) -> void:
	resolution = value
	_apply_window()
	_persist("display", "resolution", value)


func set_quality(value: Quality) -> void:
	quality = value
	# 画质档位是一组默认值的打包，单项设置仍然可以覆盖
	match value:
		Quality.LOW:
			antialiasing = AntiAliasing.OFF
			render_scale = 0.67
		Quality.MEDIUM:
			antialiasing = AntiAliasing.FXAA
			render_scale = 0.85
		Quality.HIGH:
			antialiasing = AntiAliasing.FXAA
			render_scale = 0.85
		Quality.ULTRA:
			antialiasing = AntiAliasing.MSAA_2X
			render_scale = 1.0
	_apply_viewport()
	_persist("graphics", "quality", int(value))
	_persist("graphics", "antialiasing", int(antialiasing))
	_persist("graphics", "render_scale", render_scale)


func apply_graphics(q: int, aa: int, up: int, scale: float) -> void:
	# 一次性提交画质页的四项：不触发 set_quality 的联动覆盖，所见即所得
	quality = q
	antialiasing = aa
	upscaler = up
	render_scale = scale
	_apply_viewport()
	_persist("graphics", "quality", int(quality))
	_persist("graphics", "antialiasing", int(antialiasing))
	_persist("graphics", "upscaler", int(upscaler))
	_persist("graphics", "render_scale", render_scale)


func set_shadow_quality(value: int) -> void:
	shadow_quality = clampi(value, 0, SHADOW_NAMES.size() - 1)
	_persist("graphics", "shadow_quality", shadow_quality)


func set_ssao_strength(value: int) -> void:
	ssao_strength = clampi(value, 0, 100)
	_persist("graphics", "ssao_strength", ssao_strength)


func set_vsync(value: bool) -> void:
	vsync_enabled = value
	_apply_vsync()
	_persist("display", "vsync", value)


func set_antialiasing(value: AntiAliasing) -> void:
	antialiasing = value
	_apply_viewport()
	_persist("graphics", "antialiasing", int(value))


func set_upscaler(value: Upscaler) -> void:
	upscaler = value
	_apply_viewport()
	_persist("graphics", "upscaler", int(value))


func set_render_scale(value: float) -> void:
	render_scale = value
	_apply_viewport()
	_persist("graphics", "render_scale", value)


func set_music_volume(value: int) -> void:
	music_volume = clampi(value, 0, 100)
	Music.apply_volume(music_volume)
	_persist("audio", "music_volume", music_volume)


func set_sfx_volume(value: int) -> void:
	sfx_volume = clampi(value, 0, 100)
	UiSfx.apply_volume(sfx_volume)
	_persist("audio", "sfx_volume", sfx_volume)


func set_ambience_volume(value: int) -> void:
	ambience_volume = clampi(value, 0, 100)
	_persist("audio", "ambience_volume", ambience_volume)


func set_show_gore(value: bool) -> void:
	if show_gore == value:
		return
	show_gore = value
	_persist("content", "show_gore", value)
	gore_visibility_changed.emit(value)


func set_fov(value: int) -> void:
	fov = clampi(value, 45, 110)
	_persist("display", "fov", fov)


func set_interact_key(value: String) -> void:
	interact_key = value.strip_edges().to_upper()
	if interact_key.is_empty():
		interact_key = "F"
	_persist("input", "interact_key", interact_key)


func apply_all() -> void:
	_apply_window()
	_apply_vsync()
	_apply_viewport()


# ---------------- 内部实现 ----------------

func _apply_window() -> void:
	var win := get_window()
	match window_mode:
		WindowMode.FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		WindowMode.BORDERLESS:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			win.size = resolution
			var screen_size := DisplayServer.screen_get_size(win.current_screen)
			DisplayServer.window_set_position((screen_size - resolution) / 2)


func _apply_vsync() -> void:
	var mode := DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(mode)


func _apply_viewport() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return

	match antialiasing:
		AntiAliasing.OFF:
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		AntiAliasing.FXAA:
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		AntiAliasing.MSAA_2X:
			viewport.msaa_3d = Viewport.MSAA_2X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		AntiAliasing.MSAA_4X:
			viewport.msaa_3d = Viewport.MSAA_4X
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED

	# 阴影贴图尺寸：低画质直接砍半，肉眼几乎看不出，帧数差别明显
	match quality:
		Quality.LOW:
			viewport.positional_shadow_atlas_size = 1024
		Quality.MEDIUM:
			viewport.positional_shadow_atlas_size = 2048
		_:
			viewport.positional_shadow_atlas_size = 4096

	viewport.scaling_3d_scale = render_scale
	match upscaler:
		Upscaler.FSR1:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		Upscaler.FSR2:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		_:
			viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR


func _persist(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)  # 不存在时返回错误，忽略即可
	config.set_value(section, key, value)
	if key == "fov":
		# 标记视野已经过一次基线迁移；之后玩家自己改的值会原样保留
		config.set_value("display", "fov_baseline", 2)
	config.save(CONFIG_PATH)
	setting_changed.emit(key, value)


func load_from_disk() -> void:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return
	window_mode = config.get_value("display", "window_mode", window_mode)
	resolution = config.get_value("display", "resolution", resolution)
	vsync_enabled = config.get_value("display", "vsync", vsync_enabled)
	var saved_fov := int(config.get_value("display", "fov", fov))
	var fov_baseline := int(config.get_value("display", "fov_baseline", 0))
	# 旧版本的 79/90° 垂直视野过广，首次加载迁移到 68°；玩家之后的调节不覆盖
	if fov_baseline < 2 and saved_fov > 75:
		saved_fov = 80
	fov = clampi(saved_fov, 45, 110)
	quality = config.get_value("graphics", "quality", quality)
	antialiasing = config.get_value("graphics", "antialiasing", antialiasing)
	upscaler = config.get_value("graphics", "upscaler", upscaler)
	render_scale = config.get_value("graphics", "render_scale", render_scale)
	shadow_quality = int(config.get_value("graphics", "shadow_quality", shadow_quality))
	ssao_strength = int(config.get_value("graphics", "ssao_strength", ssao_strength))
	interact_key = str(config.get_value("input", "interact_key", interact_key)).to_upper()
	show_gore = config.get_value("content", "show_gore", show_gore)
	music_volume = config.get_value("audio", "music_volume", music_volume)
	sfx_volume = config.get_value("audio", "sfx_volume", sfx_volume)
	ambience_volume = config.get_value("audio", "ambience_volume", ambience_volume)
