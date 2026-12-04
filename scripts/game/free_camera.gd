extends Node3D
## F7 自由观察视角：只切换相机和输入，不改玩家参数、场景或材质。

const MOVE_SPEED := 4.5
const FAST_MULT := 2.8
const LOOK_SENS := 0.0022
const PITCH_LIMIT := 85.0

var _active := false
var _player: CharacterBody3D
var _player_cam: Camera3D
var _player_physics := true
var _player_unhandled := true

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_player = get_parent().get_node("Player") as CharacterBody3D
	_player_cam = _player.get_node("Head/Camera3D") as Camera3D
	camera.current = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_F7 or event.physical_keycode == KEY_F7):
		get_viewport().set_input_as_handled()
		_toggle()
		return

	if not _active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera.rotation.y -= event.relative.x * LOOK_SENS
		camera.rotation.x = clampf(
			camera.rotation.x - event.relative.y * LOOK_SENS,
			deg_to_rad(-PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))


func _process(delta: float) -> void:
	if not _active:
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := camera.global_transform.basis.x * input.x \
		+ camera.global_transform.basis.z * input.y
	var vertical := 0.0
	if Input.is_key_pressed(KEY_E):
		vertical += 1.0
	if Input.is_key_pressed(KEY_Q):
		vertical -= 1.0
	direction.y += vertical
	if direction.length_squared() > 0.0:
		var speed := MOVE_SPEED
		if Input.is_key_pressed(KEY_SHIFT):
			speed *= FAST_MULT
		camera.global_position += direction.normalized() * speed * delta


func _toggle() -> void:
	if _active:
		_exit_free()
	else:
		_enter_free()


func _enter_free() -> void:
	_active = true
	_player_physics = _player.is_physics_processing()
	_player_unhandled = _player.is_processing_unhandled_input()
	_player.set_physics_process(false)
	_player.set_process_unhandled_input(false)

	camera.global_transform = _player_cam.global_transform
	camera.fov = _player_cam.fov
	camera.keep_aspect = _player_cam.keep_aspect
	camera.near = _player_cam.near
	camera.far = _player_cam.far
	_player_cam.current = false
	camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_free() -> void:
	_active = false
	camera.current = false
	_player_cam.current = true
	_player.set_physics_process(_player_physics)
	_player.set_process_unhandled_input(_player_unhandled)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
