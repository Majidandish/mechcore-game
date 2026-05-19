class_name PlayerInput
extends Node

## Handles keyboard (debug) and touch (mobile) input.
## Injects movement/action into the attached RobotController.

@export var robot: RobotController
@export var camera_pivot: Node3D

## Touch state
var _left_joystick_active: bool = false
var _left_joystick_origin: Vector2 = Vector2.ZERO
var _left_joystick_pos:    Vector2 = Vector2.ZERO
var _left_touch_index: int = -1

const JOYSTICK_DEADZONE:  float = 0.15
const JOYSTICK_MAX_DIST:  float = 80.0

## Camera swipe
var _right_touch_index: int = -1
var _last_right_pos:    Vector2 = Vector2.ZERO
var _camera_yaw:        float = 0.0
const CAMERA_SENSITIVITY: float = 0.3

func _ready() -> void:
	set_process_input(true)

func _input(event: InputEvent) -> void:
	## ── Touch input ─────────────────────────────────────────
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)

	## ── Keyboard fallback (editor / desktop testing) ────────
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_SPACE: if robot: robot.jump_requested = true

func _handle_touch(event: InputEventScreenTouch) -> void:
	var half_w := get_viewport().get_visible_rect().size.x * 0.5

	if event.pressed:
		if event.position.x < half_w and _left_touch_index == -1:
			_left_touch_index   = event.index
			_left_joystick_origin = event.position
			_left_joystick_pos  = event.position
			_left_joystick_active = true
		elif event.position.x >= half_w and _right_touch_index == -1:
			_right_touch_index = event.index
			_last_right_pos    = event.position
	else:
		if event.index == _left_touch_index:
			_left_touch_index = -1
			_left_joystick_active = false
			if robot: robot.move_direction = Vector3.ZERO
		if event.index == _right_touch_index:
			_right_touch_index = -1

func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index == _left_touch_index:
		_left_joystick_pos = event.position
	if event.index == _right_touch_index:
		var delta := event.position - _last_right_pos
		_last_right_pos = event.position
		_camera_yaw -= delta.x * CAMERA_SENSITIVITY
		if camera_pivot:
			camera_pivot.rotation_degrees.y = _camera_yaw

func _process(_delta: float) -> void:
	if robot == null:
		return

	## ── Keyboard movement (PC testing) ──────────────────────
	var kb_dir := Vector3.ZERO
	if Input.is_action_pressed("move_forward"): kb_dir.z -= 1.0
	if Input.is_action_pressed("move_back"):    kb_dir.z += 1.0
	if Input.is_action_pressed("move_left"):    kb_dir.x -= 1.0
	if Input.is_action_pressed("move_right"):   kb_dir.x += 1.0
	if Input.is_action_pressed("shoot"):        robot.is_shooting = true
	else:                                        robot.is_shooting = false
	if Input.is_action_just_pressed("jump"):    robot.jump_requested = true

	## ── Touch joystick movement ──────────────────────────────
	var touch_dir := Vector3.ZERO
	if _left_joystick_active:
		var raw := _left_joystick_pos - _left_joystick_origin
		var clamped := raw.limit_length(JOYSTICK_MAX_DIST)
		var norm := clamped / JOYSTICK_MAX_DIST
		if norm.length() > JOYSTICK_DEADZONE:
			## Rotate relative to camera
			var cam_basis := Basis(Vector3.UP, deg_to_rad(_camera_yaw))
			var world_dir := cam_basis * Vector3(norm.x, 0.0, norm.y)
			touch_dir = world_dir.normalized() * norm.length()

	## Merge: touch overrides keyboard when active
	robot.move_direction = touch_dir if _left_joystick_active else kb_dir.normalized()
