extends Node
## 界面音效服务（autoload 名：UiSfx）。
## 用途：悬停、点击、确认、返回四种反馈音，统一从这里播放。
##
## 设计约定：
## 1. 用一个小的播放器池，避免快速连点被截断。
## 2. 每次播放给音高 ±3% 的随机偏移 —— 连续点击时不会变成机关枪。
## 3. 全部走独立的 UI 总线，方便以后做「关闭界面音效」这个选项。

const STREAMS := {
	"hover": preload("res://assets/audio/ui/hover.wav"),
	"click": preload("res://assets/audio/ui/click.wav"),
	"confirm": preload("res://assets/audio/ui/confirm.wav"),
	"back": preload("res://assets/audio/ui/back.wav"),
}

const POOL_SIZE := 6
const BUS_NAME := "UI"

var _pool: Array[AudioStreamPlayer] = []
var _cursor := 0


func _ready() -> void:
	# 暂停菜单打开时（树暂停）音效服务仍需可用
	process_mode = Node.PROCESS_MODE_ALWAYS

	_ensure_bus()
	apply_volume(GameSettings.sfx_volume)

	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_NAME
		add_child(player)
		_pool.append(player)


func apply_volume(percent: int) -> void:
	var index := AudioServer.get_bus_index(BUS_NAME)
	if index == -1:
		return
	if percent <= 0:
		AudioServer.set_bus_mute(index, true)
		return
	AudioServer.set_bus_mute(index, false)
	# -4dB 是"界面音本来就不该抢戏"的固定基准，玩家音量叠在它之上
	AudioServer.set_bus_volume_db(index, -4.0 + linear_to_db(percent / 100.0))


func play(sound: String, volume_db: float = -12.0, pitch_jitter: float = 0.03) -> void:
	var stream: AudioStream = STREAMS.get(sound)
	if stream == null:
		return

	var player := _pool[_cursor]
	_cursor = (_cursor + 1) % _pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS_NAME) != -1:
		return
	var index := AudioServer.bus_count
	AudioServer.add_bus(index)
	AudioServer.set_bus_name(index, BUS_NAME)
	AudioServer.set_bus_send(index, "Master")
	# 界面音本来就不该抢戏，整条总线先压 4dB
	AudioServer.set_bus_volume_db(index, -4.0)
