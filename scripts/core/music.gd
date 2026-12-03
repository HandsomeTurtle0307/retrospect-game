extends Node
## 背景音乐服务（autoload 名：Music）。
## 主菜单环境曲：Relax by VelarioMusic（Pixabay，见 CREDITS.md）。
## 孤独感来自空旷，不是来自"阴森"；切换场景时音乐不中断，只有进入游玩场景才淡出。

const TRACK := preload("res://assets/audio/music/menu_theme_velariomusic_relax.mp3")
const BASE_DB := -18.0  # 固定衰减：它是背景，不是主角；玩家音量在其上叠加
const FADE_IN := 4.0
const BUS_NAME := "Music"

var _player: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	# 暂停菜单打开时（树暂停）音效服务仍需可用
	process_mode = Node.PROCESS_MODE_ALWAYS

	_ensure_bus()
	_player = AudioStreamPlayer.new()
	_player.stream = _loop_stream(TRACK)
	_player.bus = BUS_NAME
	_player.volume_db = BASE_DB
	add_child(_player)

	# 应用玩家上次设定的音乐音量
	apply_volume(GameSettings.music_volume)


func _loop_stream(stream: AudioStream) -> AudioStream:
	# MP3 导入默认不循环；复制一份并打开循环
	var mp3 := stream as AudioStreamMP3
	if mp3 != null:
		var copy := mp3.duplicate() as AudioStreamMP3
		copy.loop = true
		copy.loop_offset = 0.0
		return copy
	return stream


func apply_volume(percent: int) -> void:
	var index := AudioServer.get_bus_index(BUS_NAME)
	if index == -1:
		return
	if percent <= 0:
		AudioServer.set_bus_volume_db(index, -80.0)   # 直接静音
		AudioServer.set_bus_mute(index, true)
		return
	AudioServer.set_bus_mute(index, false)
	AudioServer.set_bus_volume_db(index, linear_to_db(percent / 100.0))


func play_menu_theme() -> void:
	if _player.playing:
		return
	_player.volume_db = -60.0
	_player.play()
	_fade_to(BASE_DB, FADE_IN)


func stop(fade_seconds: float = 2.5) -> void:
	if not _player.playing:
		return
	_fade_to(-60.0, fade_seconds)
	await get_tree().create_timer(fade_seconds).timeout
	_player.stop()


func _fade_to(db: float, seconds: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", db, seconds).set_trans(Tween.TRANS_SINE)


func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS_NAME) != -1:
		return
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, BUS_NAME)
	AudioServer.set_bus_send(index, "Master")
