#!/bin/bash
# ============================================================
# MECH//CORE - Phase 3: Robot Controller, Combat, AI
# ============================================================

echo "🔥 MECH//CORE Builder — Phase 3: Robot, Combat & AI"
echo "======================================================"

cd MechCore

# ── scripts/core/robot_controller.gd ────────────────────────
cat > scripts/core/robot_controller.gd << 'EOF'
class_name RobotController
extends CharacterBody3D

## Main robot controller. Handles movement, shooting, physics integration.
## Works for both player (input-driven) and AI (velocity injection).

@export var robot_data: RobotData

@onready var physics_comp: RobotPhysics = $RobotPhysics
@onready var socket_core:      Node3D   = $SocketCore
@onready var socket_legs:      Node3D   = $SocketLegs
@onready var socket_arm_left:  Node3D   = $SocketArmLeft
@onready var socket_arm_right: Node3D   = $SocketArmRight
@onready var socket_weapon:    Node3D   = $SocketWeapon
@onready var socket_head:      Node3D   = $SocketHead

## Part health tracking — key: slot name, value: current hp
var part_health: Dictionary = {}
var part_max_health: Dictionary = {}
var is_alive: bool = true

## Movement state
var move_direction: Vector3 = Vector3.ZERO
var is_shooting: bool = false
var shoot_cooldown: float = 0.0
var jump_requested: bool = false

const GRAVITY: float = 9.8

signal died()

func _ready() -> void:
	if robot_data == null:
		robot_data = RobotData.new()
	_init_part_health()
	physics_comp.initialize(robot_data, null)

func _init_part_health() -> void:
	var db: PartsDatabase = get_node("/root/PartsDatabase")
	var slots := {
		"core":      db.get_core(robot_data.core_id),
		"arm_left":  db.get_arm(robot_data.arm_left_id),
		"arm_right": db.get_arm(robot_data.arm_right_id),
		"legs":      db.get_legs(robot_data.legs_id)
	}
	for slot in slots:
		var armor: float = slots[slot].get("armor", 30.0)
		part_health[slot]     = armor
		part_max_health[slot] = armor

func _physics_process(delta: float) -> void:
	if not is_alive:
		return

	## Gravity
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	## Jump
	if jump_requested and is_on_floor() and robot_data.can_jump:
		if robot_data.current_energy >= 15.0:
			velocity.y = robot_data.jump_force
			robot_data.current_energy -= 15.0
	jump_requested = false

	## Movement
	var speed := robot_data.move_speed * physics_comp.speed_multiplier
	if robot_data.is_energy_empty:
		speed *= 0.4
	velocity.x = move_direction.x * speed
	velocity.z = move_direction.z * speed

	move_and_slide()

	## Physics tick
	var weapon_energy: float = 0.0
	if is_shooting:
		var wslot := socket_weapon.get_child(0) if socket_weapon.get_child_count() > 0 else null
		if wslot:
			weapon_energy = wslot.get_meta("energy_cost", 0.0)

	physics_comp.process_energy(delta, move_direction.length() > 0.1, weapon_energy)
	physics_comp.process_heat(delta, _current_heat_gen())

	## Shoot cooldown
	if shoot_cooldown > 0.0:
		shoot_cooldown -= delta

	## Shoot
	if is_shooting and shoot_cooldown <= 0.0:
		_fire_weapon()

func _current_heat_gen() -> float:
	var db: PartsDatabase = get_node("/root/PartsDatabase")
	var h := db.get_legs(robot_data.legs_id).get("heat_gen", 1.0)
	if is_shooting:
		h += db.get_weapon(robot_data.weapon_id).get("heat_gen", 8.0)
	return h

func _fire_weapon() -> void:
	if robot_data.is_overheated or robot_data.is_energy_empty:
		return
	var weapon_node = _get_weapon_node()
	if weapon_node and weapon_node.has_method("fire"):
		weapon_node.fire(self)
		var db: PartsDatabase = get_node("/root/PartsDatabase")
		var w_data := db.get_weapon(robot_data.weapon_id)
		shoot_cooldown = w_data.get("fire_rate", 0.3)

func _get_weapon_node() -> Node:
	if socket_weapon.get_child_count() > 0:
		return socket_weapon.get_child(0)
	return null

## Called by combat system
func receive_damage(damage: float, part_slot: String, hit_direction: Vector3) -> void:
	if not is_alive:
		return
	if not part_health.has(part_slot):
		part_slot = "core"

	part_health[part_slot] -= damage
	GameEvents.part_damaged.emit(self, part_slot, damage)

	## Knockback
	var kb_cfg: Dictionary = {}
	var file := FileAccess.open("res://data/balance_config.json", FileAccess.READ)
	if file:
		kb_cfg = JSON.parse_string(file.get_as_text()).get("combat", {})
		file.close()
	var impulse := hit_direction * kb_cfg.get("destruction_impulse", 8.0)
	impulse.y = 2.0
	velocity += impulse * (1.0 / max(robot_data.total_weight, 1.0))

	if part_health[part_slot] <= 0.0:
		_break_part(part_slot)

func _break_part(slot: String) -> void:
	GameEvents.part_destroyed.emit(self, slot)

	## Physically detach the part
	var socket_map := {
		"core":      socket_core,
		"legs":      socket_legs,
		"arm_left":  socket_arm_left,
		"arm_right": socket_arm_right
	}
	var socket: Node3D = socket_map.get(slot)
	if socket and socket.get_child_count() > 0:
		var part := socket.get_child(0)
		socket.remove_child(part)
		get_parent().add_child(part)
		part.global_position = global_position
		## Give it a physics body if possible
		if part is RigidBody3D:
			part.apply_central_impulse(Vector3(randf_range(-5,5), 5, randf_range(-5,5)))

	## Apply consequences
	match slot:
		"legs":
			robot_data.move_speed *= 0.3
		"arm_left", "arm_right":
			pass  ## Weapon may still fire from other arm
		"core":
			_destroy_robot()

func _destroy_robot() -> void:
	is_alive = false
	GameEvents.robot_destroyed.emit(self)
	died.emit()
	## Spawn explosion, then queue_free after delay
	await get_tree().create_timer(2.0).timeout
	queue_free()
EOF

echo "✅ robot_controller.gd"

# ── scripts/core/part_base.gd ────────────────────────────────
cat > scripts/core/part_base.gd << 'EOF'
class_name PartBase
extends Node3D

## Base class for all robot parts.
## Handles visual feedback on damage and destruction state.

@export var part_id: String = ""
@export var slot_type: String = ""   ## "core", "legs", "arm_left", etc.

var is_broken: bool = false

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D if has_node("MeshInstance3D") else null

func _ready() -> void:
	GameEvents.part_damaged.connect(_on_part_damaged)
	GameEvents.part_destroyed.connect(_on_part_destroyed)

func _on_part_damaged(robot: Node, slot: String, damage: float) -> void:
	## React only to damage on this specific part
	if robot != get_parent().get_parent():
		return
	if slot != slot_type:
		return
	_flash_damage()

func _on_part_destroyed(robot: Node, slot: String) -> void:
	if robot != get_parent().get_parent():
		return
	if slot != slot_type:
		return
	is_broken = true
	_show_destroyed()

func _flash_damage() -> void:
	if mesh_instance == null:
		return
	## Quick red flash tween
	var tween := create_tween()
	var mat := mesh_instance.get_surface_override_material(0)
	if mat == null:
		mat = StandardMaterial3D.new()
		mesh_instance.set_surface_override_material(0, mat)
	tween.tween_property(mat, "albedo_color", Color.RED, 0.05)
	tween.tween_property(mat, "albedo_color", Color.WHITE, 0.15)

func _show_destroyed() -> void:
	if mesh_instance:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.2, 0.2)
		mat.emission_enabled = true
		mat.emission = Color(1, 0.3, 0)
		mesh_instance.set_surface_override_material(0, mat)
EOF

echo "✅ part_base.gd"

# ── scripts/systems/combat_system.gd ────────────────────────
cat > scripts/systems/combat_system.gd << 'EOF'
class_name CombatSystem
extends Node

## Handles projectile-to-robot collision resolution.
## Register robots here; projectiles call resolve_hit().

var _active_robots: Array[RobotController] = []

func register_robot(robot: RobotController) -> void:
	_active_robots.append(robot)
	robot.died.connect(func(): _active_robots.erase(robot))

func resolve_hit(
	target: RobotController,
	damage: float,
	hit_position: Vector3,
	hit_direction: Vector3,
	attacker: RobotController = null
) -> void:
	if target == null or not target.is_alive:
		return

	## Determine which part was hit based on hit_position relative to robot
	var part_slot := _determine_part_hit(target, hit_position)
	target.receive_damage(damage, part_slot, hit_direction.normalized())

func _determine_part_hit(robot: RobotController, hit_pos: Vector3) -> String:
	## Simple vertical segmentation: head=top, core=mid, legs=bottom
	var local_y := hit_pos.y - robot.global_position.y
	if local_y > 1.2:
		return "head" if robot.robot_data.head_id != "" else "core"
	elif local_y > 0.3:
		## Left or right arm?
		var local_x := hit_pos.x - robot.global_position.x
		if local_x < -0.5:
			return "arm_left"
		elif local_x > 0.5:
			return "arm_right"
		return "core"
	else:
		return "legs"

func get_nearest_enemy(from_position: Vector3, exclude: RobotController) -> RobotController:
	var nearest: RobotController = null
	var min_dist := INF
	for robot in _active_robots:
		if robot == exclude or not robot.is_alive:
			continue
		var d := from_position.distance_to(robot.global_position)
		if d < min_dist:
			min_dist = d
			nearest = robot
	return nearest
EOF

echo "✅ combat_system.gd"

# ── scripts/ai/enemy_ai.gd ───────────────────────────────────
cat > scripts/ai/enemy_ai.gd << 'EOF'
class_name EnemyAI
extends Node

## Behavior-tree AI for enemy robots.
## States: IDLE → CHASE → ATTACK → RETREAT

enum State { IDLE, CHASE, ATTACK, RETREAT }

@export var archetype: String = "standard"   ## "tank", "spider", "sniper", "kamikaze"

var _robot: RobotController
var _target: RobotController
var _state: State = State.IDLE
var _path_timer: float = 0.0

const PATH_UPDATE_RATE := 0.3
const CHASE_RANGE      := 25.0
const ATTACK_RANGE     := 10.0
const RETREAT_THRESHOLD := 0.25

## Per-archetype behavior tweaks
const ARCHETYPE_PARAMS := {
	"tank":    { "attack_range": 6.0,  "aggression": 0.5, "retreat": true  },
	"spider":  { "attack_range": 4.0,  "aggression": 1.0, "retreat": false },
	"sniper":  { "attack_range": 22.0, "aggression": 0.3, "retreat": true  },
	"kamikaze":{ "attack_range": 2.0,  "aggression": 2.0, "retreat": false }
}

func initialize(robot: RobotController) -> void:
	_robot = robot

func set_target(target: RobotController) -> void:
	_target = target
	_state = State.CHASE

func _process(delta: float) -> void:
	if _robot == null or not _robot.is_alive:
		return

	_path_timer += delta
	if _path_timer >= PATH_UPDATE_RATE:
		_path_timer = 0.0
		_tick_behavior()

func _tick_behavior() -> void:
	if _target == null or not _target.is_alive:
		_state = State.IDLE
		_robot.move_direction = Vector3.ZERO
		return

	var params: Dictionary = ARCHETYPE_PARAMS.get(archetype, ARCHETYPE_PARAMS["tank"])
	var dist: float = _robot.global_position.distance_to(_target.global_position)
	var core_hp_ratio: float = _get_core_hp_ratio()

	## Retreat check
	if params.get("retreat", false) and core_hp_ratio < RETREAT_THRESHOLD:
		_state = State.RETREAT

	match _state:
		State.IDLE:
			if dist < CHASE_RANGE:
				_state = State.CHASE

		State.CHASE:
			var attack_range: float = params.get("attack_range", ATTACK_RANGE)
			if dist <= attack_range:
				_state = State.ATTACK
			else:
				_move_toward_target()

		State.ATTACK:
			var attack_range: float = params.get("attack_range", ATTACK_RANGE)
			if dist > attack_range * 1.3:
				_state = State.CHASE
			else:
				_face_target()
				_robot.is_shooting = true

		State.RETREAT:
			_move_away_from_target()
			_robot.is_shooting = false

func _move_toward_target() -> void:
	var dir := (_target.global_position - _robot.global_position)
	dir.y = 0.0
	_robot.move_direction = dir.normalized()
	_robot.is_shooting = false

func _move_away_from_target() -> void:
	var dir := (_robot.global_position - _target.global_position)
	dir.y = 0.0
	_robot.move_direction = dir.normalized()

func _face_target() -> void:
	var dir := (_target.global_position - _robot.global_position)
	dir.y = 0.0
	if dir.length() > 0.01:
		_robot.look_at(_robot.global_position + dir, Vector3.UP)

func _get_core_hp_ratio() -> float:
	var max_hp: float = _robot.part_max_health.get("core", 30.0)
	var cur_hp: float = _robot.part_health.get("core", 30.0)
	return cur_hp / max(max_hp, 1.0)
EOF

echo "✅ enemy_ai.gd"

# ── scripts/systems/arena_manager.gd ────────────────────────
cat > scripts/systems/arena_manager.gd << 'EOF'
class_name ArenaManager
extends Node

## Controls match lifecycle: countdown, timer, win condition.

@export var match_duration: float = 240.0
@export var countdown_time: float = 3.0

var _timer: float = 0.0
var _countdown: float = 0.0
var _match_active: bool = false
var _player_robot: RobotController
var _enemy_robots: Array[RobotController] = []

signal match_started_signal()
signal match_ended_signal(winner_label: String)
signal countdown_tick(n: int)
signal timer_update(seconds_left: float)

func _ready() -> void:
	GameEvents.robot_destroyed.connect(_on_robot_destroyed)

func start_match(player: RobotController, enemies: Array) -> void:
	_player_robot = player
	_enemy_robots.clear()
	for e in enemies:
		_enemy_robots.append(e)
	_countdown = countdown_time
	_match_active = false
	_timer = match_duration

func _process(delta: float) -> void:
	if _countdown > 0.0:
		_countdown -= delta
		countdown_tick.emit(int(ceil(_countdown)))
		if _countdown <= 0.0:
			_match_active = true
			GameEvents.match_started.emit()
			match_started_signal.emit()
		return

	if not _match_active:
		return

	_timer -= delta
	timer_update.emit(_timer)
	GameEvents.match_timer_tick.emit(_timer)

	if _timer <= 0.0:
		_end_match("TIME")

func _on_robot_destroyed(robot: Node) -> void:
	if not _match_active:
		return
	if robot == _player_robot:
		_end_match("ENEMY")
	else:
		_enemy_robots.erase(robot)
		if _enemy_robots.is_empty():
			_end_match("PLAYER")

func _end_match(winner: String) -> void:
	_match_active = false
	GameEvents.match_ended.emit(null)
	match_ended_signal.emit(winner)
EOF

echo "✅ arena_manager.gd"

echo ""
echo "🎉 Phase 3 Complete! Robot, Combat and AI scripts done."
echo "   Run mechcore_phase4.sh next."
