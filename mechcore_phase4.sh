#!/bin/bash
# ============================================================
# MECH//CORE - Phase 4: Player Input, Mobile Controls, Weapons
# ============================================================

echo "🔥 MECH//CORE Builder — Phase 4: Input, Controls & Weapons"
echo "============================================================="

cd MechCore

# ── scripts/core/player_input.gd ────────────────────────────
cat > scripts/core/player_input.gd << 'EOF'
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
EOF

echo "✅ player_input.gd"

# ── scripts/core/weapon_base.gd ──────────────────────────────
cat > scripts/core/weapon_base.gd << 'EOF'
class_name WeaponBase
extends Node3D

## Abstract base for all weapons.

@export var weapon_id: String = ""
var _data: Dictionary = {}
var _owner_robot: RobotController

## Object pool for projectiles
var _pool: Array[Node3D] = []
const POOL_SIZE := 10

func _ready() -> void:
	var db: PartsDatabase = get_node("/root/PartsDatabase")
	_data = db.get_weapon(weapon_id)
	_init_pool()

func _init_pool() -> void:
	var proj_scene_path := _get_projectile_scene_path()
	if proj_scene_path == "":
		return
	var scene: PackedScene = load(proj_scene_path)
	if scene == null:
		return
	for i in POOL_SIZE:
		var p: Node3D = scene.instantiate()
		p.visible = false
		add_child(p)
		_pool.append(p)

func _get_projectile_scene_path() -> String:
	return "res://scenes/weapons/projectile.tscn"

func fire(owner_robot: RobotController) -> void:
	_owner_robot = owner_robot
	_do_fire()

func _do_fire() -> void:
	## Override in subclasses
	pass

func _get_pooled_projectile() -> Node3D:
	for p in _pool:
		if not p.visible:
			return p
	return null
EOF

echo "✅ weapon_base.gd"

# ── scripts/core/projectile.gd ───────────────────────────────
cat > scripts/core/projectile.gd << 'EOF'
class_name Projectile
extends Area3D

## Poolable projectile. Activated by weapons, auto-returns to pool.

var speed:      float = 50.0
var damage:     float = 20.0
var knockback:  float = 5.0
var max_range:  float = 40.0
var owner_robot: RobotController

var _travel:    float = 0.0
var _direction: Vector3 = Vector3.FORWARD

func launch(from: Vector3, direction: Vector3, owner: RobotController) -> void:
	global_position = from
	_direction      = direction.normalized()
	_travel         = 0.0
	owner_robot     = owner
	visible         = true
	set_process(true)

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	set_process(false)

func _process(delta: float) -> void:
	var move := _direction * speed * delta
	global_position += move
	_travel += move.length()
	if _travel >= max_range:
		_return_to_pool()

func _on_area_entered(area: Area3D) -> void:
	pass  ## Optionally handle shield collisions

func _on_body_entered(body: Node3D) -> void:
	if body == owner_robot:
		return
	if body is RobotController:
		var target := body as RobotController
		var combat: CombatSystem = get_node_or_null("/root/CombatSystem")
		if combat:
			combat.resolve_hit(target, damage, global_position, _direction, owner_robot)
	_return_to_pool()

func _return_to_pool() -> void:
	visible = false
	set_process(false)
	global_position = Vector3(0, -100, 0)  ## Park below arena
EOF

echo "✅ projectile.gd"

# ── Weapon implementations ───────────────────────────────────
cat > scripts/core/weapon_laser.gd << 'EOF'
class_name WeaponLaser
extends WeaponBase

func _ready() -> void:
	weapon_id = "laser_mk1"
	super._ready()

func _do_fire() -> void:
	var proj := _get_pooled_projectile()
	if proj == null:
		return
	var db: PartsDatabase = get_node("/root/PartsDatabase")
	var d := _data
	proj.speed     = d.get("projectile_speed", 60.0)
	proj.damage    = d.get("damage", 25.0)
	proj.knockback = d.get("knockback", 2.0)
	proj.max_range = d.get("range", 40.0)
	var muzzle := $Muzzle if has_node("Muzzle") else self
	proj.launch(muzzle.global_position, -muzzle.global_transform.basis.z, _owner_robot)
EOF

cat > scripts/core/weapon_cannon.gd << 'EOF'
class_name WeaponCannon
extends WeaponBase

func _ready() -> void:
	weapon_id = "cannon_mk1"
	super._ready()

func _do_fire() -> void:
	var proj := _get_pooled_projectile()
	if proj == null:
		return
	var d := _data
	proj.speed     = d.get("projectile_speed", 40.0)
	proj.damage    = d.get("damage", 80.0)
	proj.knockback = d.get("knockback", 15.0)
	proj.max_range = d.get("range", 30.0)
	var muzzle := $Muzzle if has_node("Muzzle") else self
	proj.launch(muzzle.global_position, -muzzle.global_transform.basis.z, _owner_robot)
EOF

echo "✅ weapon_laser.gd + weapon_cannon.gd"

# ── scripts/ui/hud.gd ────────────────────────────────────────
cat > scripts/ui/hud.gd << 'EOF'
class_name HUD
extends CanvasLayer

## Main HUD: energy bar, heat bar, part health indicators,
## match timer, and touch controls overlay.

@onready var energy_bar:   ProgressBar = $MarginContainer/VBox/EnergyBar
@onready var heat_bar:     ProgressBar = $MarginContainer/VBox/HeatBar
@onready var timer_label:  Label       = $TimerLabel
@onready var status_label: Label       = $StatusLabel
@onready var joystick_bg:  Control     = $JoystickArea/Background
@onready var joystick_dot: Control     = $JoystickArea/Dot

## Part health indicators
@onready var hp_core:      ProgressBar = $PartHealth/Core
@onready var hp_arm_left:  ProgressBar = $PartHealth/ArmLeft
@onready var hp_arm_right: ProgressBar = $PartHealth/ArmRight
@onready var hp_legs:      ProgressBar = $PartHealth/Legs

var _robot: RobotController

func _ready() -> void:
	GameEvents.part_damaged.connect(_on_part_damaged)
	GameEvents.part_destroyed.connect(_on_part_destroyed)
	GameEvents.match_timer_tick.connect(_on_timer_tick)
	GameEvents.match_started.connect(_on_match_started)

func bind_robot(robot: RobotController) -> void:
	_robot = robot
	_init_part_bars()

func _init_part_bars() -> void:
	if _robot == null:
		return
	_set_bar(hp_core,      _robot.part_max_health.get("core",      30.0))
	_set_bar(hp_arm_left,  _robot.part_max_health.get("arm_left",  15.0))
	_set_bar(hp_arm_right, _robot.part_max_health.get("arm_right", 15.0))
	_set_bar(hp_legs,      _robot.part_max_health.get("legs",      15.0))

func _set_bar(bar: ProgressBar, max_val: float) -> void:
	if bar:
		bar.max_value = max_val
		bar.value     = max_val

func _process(_delta: float) -> void:
	if _robot == null or _robot.robot_data == null:
		return
	var d := _robot.robot_data
	if energy_bar:
		energy_bar.max_value = d.max_energy
		energy_bar.value     = d.current_energy
	if heat_bar:
		heat_bar.max_value = d.max_heat
		heat_bar.value     = d.current_heat

func _on_part_damaged(robot: Node, slot: String, _dmg: float) -> void:
	if robot != _robot:
		return
	var hp := _robot.part_health.get(slot, 0.0)
	_update_part_bar(slot, hp)

func _on_part_destroyed(robot: Node, slot: String) -> void:
	if robot != _robot:
		return
	_update_part_bar(slot, 0.0)

func _update_part_bar(slot: String, value: float) -> void:
	var map := {
		"core":      hp_core,
		"arm_left":  hp_arm_left,
		"arm_right": hp_arm_right,
		"legs":      hp_legs
	}
	var bar: ProgressBar = map.get(slot)
	if bar:
		bar.value = value

func _on_timer_tick(seconds: float) -> void:
	if timer_label:
		var m := int(seconds) / 60
		var s := int(seconds) % 60
		timer_label.text = "%d:%02d" % [m, s]

func _on_match_started() -> void:
	if status_label:
		status_label.text = ""

func show_countdown(n: int) -> void:
	if status_label:
		status_label.text = str(n) if n > 0 else "FIGHT!"
EOF

echo "✅ hud.gd"

echo ""
echo "🎉 Phase 4 Complete! Input, controls, weapons and HUD done."
echo "   Run mechcore_phase5.sh next."
