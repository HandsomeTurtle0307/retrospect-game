extends CharacterBody3D
## 第一人称控制。
## 手感基调：慢、稳、没有惯性滑步 —— 这个人走路是沉着的，不是玩家在飞。
## 头部的轻微上下晃（bob）是有意保留的：梦核那种"真实但不对劲"很吃身体感。
##
## 视高的依据（不拍脑袋）：
##   Minecraft 1.62/1.80 = 0.90，Source 64u/73u = 0.877 → 业界收敛在 0.885 × 身高。
##   主角按普通人 1.72m → 感知眼高 1.52m；场景整体在 OBJ_SCALE(1.5) 缩放空间里，
##   故实际眼高 = 1.52 × 1.5 = 2.28m —— 感知比例与设计空间完全一致。
##   交叉验证：眼/门顶 2.05 = 0.74（现实约 0.76），眼/天花 2.8 = 0.543（业界 0.50~0.54）。
##   FOV 不在这里定死，读 GameSettings.fov（设置页可调）。

const WALK_SPEED := 2.85
const ACCEL := 9.0
const MOUSE_SENS := 0.0022
const PITCH_LIMIT := 82.0
const BOB_SPEED := 7.0
const BOB_HEIGHT := 0.027

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D

var _bob_time := 0.0
var _head_base_y := 0.0


func _ready() -> void:
	_head_base_y = head.position.y
	camera.fov = GameSettings.fov
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * MOUSE_SENS)
		camera.rotate_x(-event.relative.y * MOUSE_SENS)
		var pitch := clampf(camera.rotation.x, deg_to_rad(-PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))
		camera.rotation.x = pitch
	elif event.is_action_pressed("ui_cancel"):
		_open_pause()
	elif event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_pause() -> void:
	# 暂停菜单自己负责：树暂停、鼠标可见、恢复时收回鼠标
	var pause: CanvasLayer = load("res://scenes/ui/pause_menu.tscn").instantiate()
	add_child(pause)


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

	# 走动时头部轻微起伏；停下就回落
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.2:
		_bob_time += delta * BOB_SPEED
		var bob := sin(_bob_time) * BOB_HEIGHT
		head.position.y = lerpf(head.position.y, _head_base_y + bob, 12.0 * delta)
	else:
		_bob_time = 0.0
		head.position.y = lerpf(head.position.y, _head_base_y, 8.0 * delta)
