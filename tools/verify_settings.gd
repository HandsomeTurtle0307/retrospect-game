extends Node
## 设置自检台（开发用，不参与正式流程）。
## 运行：godot --headless --path . res://tools/verify_settings.tscn
## 作用：逐项改设置 → 立即回读引擎真实状态与磁盘配置，确认"改了确实生效、也确实存下来了"。

func _ready() -> void:
	var failures: Array[String] = []
	print("=== 起始状态 ===")
	print("upscaler=", GameSettings.upscaler, " scale=", GameSettings.render_scale, " aa=", GameSettings.antialiasing)

	# 1. 超分：FSR 2.2 应写入 viewport.scaling_3d_mode
	GameSettings.set_upscaler(GameSettings.Upscaler.FSR2)
	_expect(failures, get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_FSR2,
		"FSR2 未写入视口，实际=%d" % get_viewport().scaling_3d_mode)

	# 2. 渲染比例
	GameSettings.set_render_scale(0.67)
	_expect(failures, is_equal_approx(get_viewport().scaling_3d_scale, 0.67),
		"渲染比例未生效，实际=%f" % get_viewport().scaling_3d_scale)

	# 3. 画质档位：低档应同时压低阴影图尺寸与渲染比例
	GameSettings.set_quality(GameSettings.Quality.LOW)
	_expect(failures, get_viewport().positional_shadow_atlas_size == 1024,
		"低画质阴影图未降到 1024，实际=%d" % get_viewport().positional_shadow_atlas_size)
	_expect(failures, is_equal_approx(GameSettings.render_scale, 0.67), "低画质未联动渲染比例")
	_expect(failures, GameSettings.antialiasing == GameSettings.AntiAliasing.OFF, "低画质未关闭抗锯齿")

	# 4. 抗锯齿：MSAA 4× 应写入 msaa_3d
	GameSettings.set_antialiasing(GameSettings.AntiAliasing.MSAA_4X)
	_expect(failures, get_viewport().msaa_3d == Viewport.MSAA_4X,
		"MSAA 4x 未生效，实际=%d" % get_viewport().msaa_3d)

	# 5. 血腥内容开关 + 信号
	var captured := {"hit": false, "value": true}
	GameSettings.gore_visibility_changed.connect(func(v: bool) -> void:
		captured["hit"] = true
		captured["value"] = v)
	GameSettings.set_show_gore(false)
	_expect(failures, captured["hit"], "gore_visibility_changed 信号没有发出")
	_expect(failures, captured["value"] == false, "信号携带的值不对")
	_expect(failures, not GameSettings.is_gore_visible(), "is_gore_visible() 未跟随")

	# 6. 音乐音量：0 应静音总线，100 应回到 0dB 附近
	GameSettings.set_music_volume(0)
	var bus := AudioServer.get_bus_index("Music")
	_expect(failures, bus != -1, "没有创建 Music 总线")
	_expect(failures, AudioServer.is_bus_mute(bus), "音量 0 时总线未静音")
	GameSettings.set_music_volume(100)
	_expect(failures, not AudioServer.is_bus_mute(bus), "音量恢复后总线仍静音")
	_expect(failures, abs(AudioServer.get_bus_volume_db(bus)) < 0.5,
		"音量 100 时总线电平不是 0dB，实际 %f" % AudioServer.get_bus_volume_db(bus))
	GameSettings.set_music_volume(80)

	# 7. 界面音效音量：同一套逻辑，独立总线
	GameSettings.set_sfx_volume(0)
	var ui_bus := AudioServer.get_bus_index("UI")
	_expect(failures, ui_bus != -1, "没有创建 UI 总线")
	_expect(failures, AudioServer.is_bus_mute(ui_bus), "音效音量 0 时 UI 总线未静音")
	GameSettings.set_sfx_volume(100)
	_expect(failures, not AudioServer.is_bus_mute(ui_bus), "音效音量恢复后仍静音")
	GameSettings.set_sfx_volume(80)

	# 8. 画质"应用"：一次性提交四项，视口应立刻反映
	GameSettings.apply_graphics(0, 0, 0, 0.67)   # 低画质 / 无 AA / 无超分 / 67%
	_expect(failures, get_viewport().msaa_3d == Viewport.MSAA_DISABLED, "应用后 MSAA 未关闭")
	_expect(failures, get_viewport().scaling_3d_mode == Viewport.SCALING_3D_MODE_BILINEAR,
		"应用后超分模式未回到双线性")
	_expect(failures, is_equal_approx(get_viewport().scaling_3d_scale, 0.67), "应用后渲染比例未生效")
	GameSettings.set_quality(GameSettings.Quality.HIGH)
	GameSettings.set_upscaler(GameSettings.Upscaler.FSR2)
	GameSettings.set_render_scale(0.85)

	# 9. 窗口模式 / 分辨率：只验证值被记住（无界面环境无法真的改窗口）
	GameSettings.set_window_mode(GameSettings.WindowMode.BORDERLESS)
	GameSettings.set_resolution(Vector2i(1920, 1080))
	_expect(failures, GameSettings.resolution == Vector2i(1920, 1080), "分辨率未记住")

	# 7. 落盘回读：把内存清空后重新加载，看是否与刚才一致
	var before := {
		"quality": GameSettings.quality,
		"up": GameSettings.upscaler,
		"scale": GameSettings.render_scale,
		"gore": GameSettings.show_gore,
		"res": GameSettings.resolution,
		"mode": GameSettings.window_mode,
	}
	GameSettings.quality = GameSettings.Quality.ULTRA
	GameSettings.upscaler = GameSettings.Upscaler.OFF
	GameSettings.render_scale = 1.0
	GameSettings.show_gore = true
	GameSettings.resolution = Vector2i(1280, 720)
	GameSettings.window_mode = GameSettings.WindowMode.WINDOWED
	GameSettings.load_from_disk()
	_expect(failures, GameSettings.quality == before["quality"], "画质未从磁盘恢复")
	_expect(failures, GameSettings.upscaler == before["up"], "超分未从磁盘恢复")
	_expect(failures, is_equal_approx(GameSettings.render_scale, before["scale"]), "渲染比例未从磁盘恢复")
	_expect(failures, GameSettings.show_gore == before["gore"], "血腥开关未从磁盘恢复")
	_expect(failures, GameSettings.resolution == before["res"], "分辨率未从磁盘恢复")
	_expect(failures, GameSettings.window_mode == before["mode"], "窗口模式未从磁盘恢复")

	# 恢复默认，避免测试把玩家配置改乱
	GameSettings.set_show_gore(true)
	GameSettings.set_quality(GameSettings.Quality.HIGH)
	GameSettings.set_resolution(Vector2i(1600, 900))
	GameSettings.set_window_mode(GameSettings.WindowMode.WINDOWED)

	print("\n=== 结果 ===")
	if failures.is_empty():
		print("全部通过")
	else:
		for f in failures:
			print("失败：", f)

	print("\n=== user://settings.cfg ===")
	var config := ConfigFile.new()
	if config.load(GameSettings.CONFIG_PATH) == OK:
		for section in config.get_sections():
			for key in config.get_section_keys(section):
				print("  %s/%s = %s" % [section, key, config.get_value(section, key)])

	get_tree().quit(0 if failures.is_empty() else 1)


func _expect(failures: Array[String], condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
