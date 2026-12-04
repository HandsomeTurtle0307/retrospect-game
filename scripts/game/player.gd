extends CharacterBody3D
## 第一人称控制（重建基线）。
## 慢、稳、没有惯性滑步；头部轻微起伏保留身体感。
## 脚步声用单步素材，按行走距离触发，不循环。

const WALK_SPEED := 1.9
const ACCEL := 9.0
const MOUSE_SENS := 0.0022
const PITCH_LIMIT := 82.0
const BOB_SPEED := 7.0
const BOB_HEIGHT := 0.0   # 按要求固定相机眼高 1.6m，不做上下起伏

const FOOTSTEP := preload("res://assets/audio/footsteps/sfx_footstep_indoor_eaglaxle.mp3")
const STEP_DISTANCE := 0.82
const STEP_VOLUME_DB := -14.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _bob_time := 0.0
var _head_base_y := 0.0
var _step_player: AudioStreamPlayer
var _step_distance := 0.0


func _ready() -> void:
	_head_base_y = head.position.y
	# Camera3D.fov 在 KEEP_WIDTH 下按水平视角解释；项目要求水平 65°。
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = float(GameSettings.fov)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_step_player = AudioStreamPlayer.new()
	_step_player.stream = FOOTSTEP
	_step_player.bus = "Master"
	_step_player.volume_db = STEP_VOLUME_DB
	add_child(_step_player)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		camera.rotate_x(-event.relative.y * MOUSE_SENS)
		var pitch := clampf(camera.rotation.x, deg_to_rad(-PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))
		camera.rotation.x = pitch
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		SceneTransition.change_scene("res://scenes/ui/main_menu.tscn")
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = -0.1

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	var target := direction * WALK_SPEED
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)

	move_and_slide()

	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.2:
		_bob_time += delta * BOB_SPEED
		var bob := sin(_bob_time) * BOB_HEIGHT
		head.position.y = lerpf(head.position.y, _head_base_y + bob, 12.0 * delta)
		if is_on_floor():
			_step_distance += speed * delta
			if _step_distance >= STEP_DISTANCE:
				_step_distance = 0.0
				_play_step()
	else:
		_bob_time = 0.0
		_step_distance = 0.0
		head.position.y = lerpf(head.position.y, _head_base_y, 8.0 * delta)


func _play_step() -> void:
	_step_player.pitch_scale = 1.0 + randf_range(-0.035, 0.035)
	_step_player.volume_db = STEP_VOLUME_DB + randf_range(-1.0, 0.5)
	_step_player.play()
