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
