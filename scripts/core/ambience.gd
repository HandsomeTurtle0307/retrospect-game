extends Node
## 全局环境音服务（autoload 名：Ambience）。
##
## 分两层：
##   1. 持续层：雨、远处车流、风吹树叶、蝉/蟋蟀、远处人声；
##   2. 零散层：电动车、狗吠、楼道/楼上脚步、铁门、小贩叫卖。
##
## 所有室外声走 Outside 总线（低通 ≈6.2kHz，像隔着窗）；
## 楼道/楼上的声音走 Corridor 总线（低通 ≈1.5kHz + 轻混响，像隔着一堵墙）。
## 时间用 0-24 的 hour 表示：蝉只在白天，蟋蟀在夜里，车流夜里自动降低。
##
## 目前没有游戏内时钟，默认 19:00（黄昏，两种虫鸣都留一点）；
## 以后接时间系统时调用 set_hour() 即可。

const BUS_MAIN := "Ambience"
const BUS_OUT := "Outside"
const BUS_COR := "Corridor"
const BUS_DISTANT := "Distant"
const BUS_ECHO := "Echo"

const BASE_DB := -8.0
const FADE_IN := 2.0
const FADE_OUT := 1.2

const LOOPS := {
	"rain_light": preload("res://assets/audio/ambience/amb_rain_window_eryliaa.mp3"),
	"rain_medium": preload("res://assets/audio/ambience/amb_rain_medium_feedthestraycats.mp3"),
	"rain_heavy": preload("res://assets/audio/ambience/amb_rain_heavy_window_eryliaa.mp3"),
	"rain_storm": preload("res://assets/audio/ambience/amb_rain_storm_audiopapkin.mp3"),
	"traffic": preload("res://assets/audio/ambience/amb_traffic_loop.wav"),
	"wind": preload("res://assets/audio/ambience/amb_wind_dragon_studio.mp3"),
	"cicada": preload("res://assets/audio/ambience/amb_cicada_loop.wav"),
	"cricket": preload("res://assets/audio/ambience/amb_cricket_loop.wav"),
	"night": preload("res://assets/audio/ambience/amb_night_atmosphere_photos.mp3"),
	"morning": preload("res://assets/audio/ambience/amb_morning_freesound.mp3"),
	"voice": preload("res://assets/audio/ambience/amb_voice_walla_amber2023.mp3"),
}

const ONESHOTS := {
	"scooter": preload("res://assets/audio/ambience/sfx_scooter_pass.wav"),
	"corridor": preload("res://assets/audio/ambience/sfx_concrete_footsteps_freesound.mp3"),
	"upstairs": preload("res://assets/audio/ambience/sfx_upstairs_steps.wav"),
	"horn": preload("res://assets/audio/ambience/sfx_car_horn_freesound.mp3"),
	"horn_long": preload("res://assets/audio/ambience/sfx_car_horn_long_universfield.mp3"),
	"bell": preload("res://assets/audio/ambience/sfx_bicycle_bell_arunangshubanerjee.mp3"),
	"dog": preload("res://assets/audio/ambience/sfx_dog_bark_dragon_studio.mp3"),
	"dog_far": preload("res://assets/audio/ambience/sfx_dog_bark_dragon_studio.mp3"),
	"howl": preload("res://assets/audio/ambience/sfx_dog_howl_dragon_studio.mp3"),
	"thunder": preload("res://assets/audio/ambience/sfx_distant_thunder_derrickmckinnon.mp3"),
	"cellar": preload("res://assets/audio/ambience/sfx_footsteps_cellar_freesound.mp3"),
}

var _loops: Dictionary = {}
var _oneshots: Array[AudioStreamPlayer] = []
var _cursor := 0
var _active := false
var _hour := 19.0
var _rain_level := "light"
var _volume_percent := 80
var _bus_main := -1
var _target_db := BASE_DB
var _fade: Tween
var _event_timer: Timer
var _generation := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_rng.seed = 20261202
	_ensure_buses()
	_create_players()

	_event_timer = Timer.new()
	_event_timer.one_shot = true
	_event_timer.timeout.connect(_on_event_timer)
	add_child(_event_timer)
	_event_timer.start(_rng.randf_range(8.0, 14.0))

	GameSettings.setting_changed.connect(_on_setting_changed)
	apply_volume(GameSettings.ambience_volume)


# ---------------- 对外 API ----------------

func set_active(value: bool) -> void:
	if value != _active:
		_set_active(value)


func set_hour(value: float) -> void:
	_hour = clampf(value, 0.0, 24.0)
	_refresh_layers()


func set_rain_level(level: String) -> void:
	if level not in ["light", "medium", "heavy", "storm"]:
		push_warning("rain level 只支持 light / medium / heavy / storm: " + level)
		return
	_rain_level = level
	_refresh_layers()


func apply_volume(percent: int) -> void:
	_volume_percent = clampi(percent, 0, 100)
	if _bus_main == -1:
		return
	if _volume_percent <= 0:
		AudioServer.set_bus_mute(_bus_main, true)
		return
	AudioServer.set_bus_mute(_bus_main, false)
	_target_db = BASE_DB + linear_to_db(float(_volume_percent) / 100.0)
	if _active:
		_fade_bus_to(_target_db, 0.4)


func is_active() -> bool:
	return _active


# ---------------- 激活 / 停用 ----------------

func _set_active(value: bool) -> void:
	_generation += 1
	var gen := _generation
	_active = value

	if value:
		for key in _loops:
			var p: AudioStreamPlayer = _loops[key]
			if not p.playing:
				p.play()
		_refresh_layers()
		_fade_bus_to(_target_db, FADE_IN)
		return

	_fade_bus_to(-60.0, FADE_OUT)
	await get_tree().create_timer(FADE_OUT + 0.1).timeout
	if gen != _generation or _active:
		return
	for key in _loops:
		var p: AudioStreamPlayer = _loops[key]
		p.stop()
	for p in _oneshots:
		p.stop()


func _on_setting_changed(key: String, value: Variant) -> void:
	if key == "ambience_volume":
		apply_volume(int(value))


# ---------------- 分层音量 ----------------

func _day_factor() -> float:
	# 13:00 最亮，01:00 最暗；19:00 落在 0.5，蝉与蟋蟀都留一点
	var h := fposmod(_hour, 24.0)
	return clampf(cos((h - 13.0) / 24.0 * TAU) * 0.5 + 0.5, 0.0, 1.0)


func _morning_factor() -> float:
	# 5:00-11:00，8:00 最强；用于清晨鸟鸣，不影响黄昏/夜晚
	var h := fposmod(_hour, 24.0)
	return clampf(1.0 - absf(h - 8.0) / 4.0, 0.0, 1.0)


func _refresh_layers() -> void:
	var day := _day_factor()
	var night := 1.0 - day
	var morning := _morning_factor()

	_set_layer("rain_light", -11.0 if _rain_level == "light" else -60.0)
	_set_layer("rain_medium", -9.0 if _rain_level == "medium" else -60.0)
	_set_layer("rain_heavy", -7.0 if _rain_level == "heavy" else -60.0)
	_set_layer("rain_storm", -6.0 if _rain_level == "storm" else -60.0)
	_set_layer("traffic", lerpf(-12.0, -20.0, night))
	_set_layer("wind", -20.0 - 8.0 * morning)
	_set_layer("voice", lerpf(-22.0, -25.0, night))
	_set_layer("cicada", -34.0 + 28.0 * day)
	_set_layer("cricket", -28.0 + 24.0 * night)
	_set_layer("night", -36.0 + 12.0 * night)
	_set_layer("morning", -60.0 + 40.0 * morning)


func _set_layer(key: String, db: float) -> void:
	var p: AudioStreamPlayer = _loops.get(key)
	if p != null:
		p.volume_db = db


# ---------------- 零散事件 ----------------

func _on_event_timer() -> void:
	if not _active:
		_event_timer.start(4.0)
		return

	var day := _day_factor()
	var night := 1.0 - day
	var options: Array = [
		["scooter", 0.30 * (1.0 - 0.45 * night), BUS_OUT, -14.0],
		["corridor", 0.14, BUS_COR, -14.0],
		["upstairs", 0.12, BUS_COR, -15.0],
		["horn", 0.18, BUS_OUT, -20.0],
		["horn_long", 0.10, BUS_OUT, -18.0],
		["bell", 0.12, BUS_OUT, -24.0],
		["dog", 0.14, BUS_OUT, -14.0],
		["dog_far", 0.20, BUS_DISTANT, -22.0],
		["howl", 0.10 * (0.35 + 0.65 * night), BUS_OUT, -18.0],
		["thunder", 0.0 if _rain_level == "storm" else (0.06 + (0.16 if _rain_level != "light" else 0.0)), BUS_OUT, -16.0],
		["cellar", 0.08, BUS_ECHO, -14.0],
	]
	var total := 0.0
	for entry in options:
		total += float(entry[1])
	if total > 0.0:
		var pick := _rng.randf() * total
		for entry in options:
			pick -= float(entry[1])
			if pick <= 0.0:
				_play_one(str(entry[0]), str(entry[2]), float(entry[3]))
				break

	_event_timer.start(_rng.randf_range(12.0, 24.0))


func _play_one(name: String, bus: String, volume_db: float) -> void:
	var stream: AudioStream = ONESHOTS.get(name)
	if stream == null:
		return
	var p: AudioStreamPlayer = _oneshots[_cursor]
	_cursor = (_cursor + 1) % _oneshots.size()
	p.stream = stream
	p.bus = bus
	p.volume_db = volume_db + _rng.randf_range(-1.5, 1.5)
	p.pitch_scale = 1.0 + _rng.randf_range(-0.025, 0.025)
	p.play()


# ---------------- 初始化 ----------------

func _create_players() -> void:
	for key in LOOPS:
		var p := AudioStreamPlayer.new()
		p.stream = _loop_stream(LOOPS[key])
		p.bus = BUS_OUT
		p.volume_db = -60.0
		add_child(p)
		_loops[key] = p

	for i in 4:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_OUT
		p.volume_db = -60.0
		add_child(p)
		_oneshots.append(p)


func _loop_stream(stream: AudioStream) -> AudioStream:
	var mp3 := stream as AudioStreamMP3
	if mp3 != null:
		var mp3_copy := mp3.duplicate() as AudioStreamMP3
		mp3_copy.loop = true
		mp3_copy.loop_offset = 0.0
		return mp3_copy
	var wav := stream as AudioStreamWAV
	if wav == null:
		return stream
	var copy := wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(copy.get_length() * float(copy.mix_rate))
	return copy


func _ensure_buses() -> void:
	_bus_main = _ensure_bus(BUS_MAIN, "Master")
	var out := _ensure_bus(BUS_OUT, BUS_MAIN)
	var cor := _ensure_bus(BUS_COR, BUS_MAIN)
	var dist := _ensure_bus(BUS_DISTANT, BUS_MAIN)
	var echo := _ensure_bus(BUS_ECHO, BUS_MAIN)

	if AudioServer.get_bus_effect_count(out) == 0:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 6200.0
		lp.resonance = 0.12
		AudioServer.add_bus_effect(out, lp)

	if AudioServer.get_bus_effect_count(cor) == 0:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 1500.0
		lp.resonance = 0.1
		AudioServer.add_bus_effect(cor, lp)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.22
		reverb.damping = 0.75
		reverb.wet = 0.08
		reverb.dry = 1.0
		AudioServer.add_bus_effect(cor, reverb)

	if AudioServer.get_bus_effect_count(dist) == 0:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 1900.0
		lp.resonance = 0.1
		AudioServer.add_bus_effect(dist, lp)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.85
		reverb.damping = 0.7
		reverb.wet = 0.35
		reverb.dry = 0.65
		reverb.spread = 0.6
		AudioServer.add_bus_effect(dist, reverb)

	if AudioServer.get_bus_effect_count(echo) == 0:
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 4500.0
		lp.resonance = 0.08
		AudioServer.add_bus_effect(echo, lp)
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.92
		reverb.damping = 0.55
		reverb.wet = 0.42
		reverb.dry = 0.65
		reverb.spread = 0.7
		AudioServer.add_bus_effect(echo, reverb)

	AudioServer.set_bus_volume_db(_bus_main, -60.0)


func _ensure_bus(bus_name: String, send: String) -> int:
	var index := AudioServer.get_bus_index(bus_name)
	if index != -1:
		return index
	index = AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, send)
	return index


# ---------------- 总线音量渐入渐出 ----------------

func _fade_bus_to(db: float, seconds: float) -> void:
	if _bus_main == -1 or _volume_percent <= 0:
		return
	var from := AudioServer.get_bus_volume_db(_bus_main)
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_method(_set_bus_db, from, db, seconds).set_trans(Tween.TRANS_SINE)


func _set_bus_db(db: float) -> void:
	AudioServer.set_bus_volume_db(_bus_main, db)
