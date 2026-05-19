class_name RobotPhysics
extends Node

## Computes and applies physics-based stats for a robot.
## Attached to the robot's root node.

const BALANCE_CFG := "res://data/balance_config.json"

var _cfg: Dictionary = {}
var _robot_data: RobotData
var _body: RigidBody3D

## Per-frame computed
var speed_multiplier: float = 1.0
var is_overloaded: bool = false
var is_critical_overload: bool = false

func _ready() -> void:
	_load_config()

func _load_config() -> void:
	var file := FileAccess.open(BALANCE_CFG, FileAccess.READ)
	if file:
		_cfg = JSON.parse_string(file.get_as_text()).get("physics", {})
		file.close()

func initialize(robot_data: RobotData, body: RigidBody3D) -> void:
	_robot_data = robot_data
	_body = body
	_compute_stats()

func _compute_stats() -> void:
	if _robot_data == null:
		return

	var db: PartsDatabase = get_node("/root/PartsDatabase")
	var core   := db.get_core(_robot_data.core_id)
	var legs   := db.get_legs(_robot_data.legs_id)
	var arm_l  := db.get_arm(_robot_data.arm_left_id)
	var arm_r  := db.get_arm(_robot_data.arm_right_id)
	var weapon := db.get_weapon(_robot_data.weapon_id)

	_robot_data.total_weight = (
		core.get("weight", 20.0) +
		legs.get("weight", 15.0) +
		arm_l.get("weight", 8.0) +
		arm_r.get("weight", 8.0) +
		weapon.get("weight", 5.0)
	)

	_robot_data.max_energy       = core.get("max_energy", 100.0)
	_robot_data.energy_regen     = core.get("energy_regen", 5.0)
	_robot_data.max_heat         = core.get("max_heat", 80.0)
	_robot_data.heat_dissipation = core.get("heat_dissipation", 3.0)
	_robot_data.total_armor      = core.get("armor", 30.0) + arm_l.get("armor", 15.0) + arm_r.get("armor", 15.0)
	_robot_data.move_speed       = legs.get("speed", 8.0)
	_robot_data.stability        = legs.get("stability", 0.8)
	_robot_data.can_jump         = legs.get("can_jump", false)
	_robot_data.jump_force       = legs.get("jump_force", 0.0)
	_robot_data.current_energy   = _robot_data.max_energy
	_robot_data.current_heat     = 0.0

	## Apply mass to RigidBody
	if _body:
		_body.mass = _robot_data.total_weight

	_evaluate_load()

func _evaluate_load() -> void:
	var overload_t: float = _cfg.get("overload_threshold", 1.2)
	var critical_t: float = _cfg.get("critical_overload", 1.5)
	var legs_capacity := _robot_data.move_speed * 5.0  # proxy for load capacity

	var load_ratio := _robot_data.total_weight / max(legs_capacity, 1.0)
	is_overloaded = load_ratio > overload_t
	is_critical_overload = load_ratio > critical_t

	if is_critical_overload:
		speed_multiplier = _cfg.get("overload_speed_penalty", 0.4)
	elif is_overloaded:
		speed_multiplier = 0.7
	else:
		speed_multiplier = 1.0

func process_energy(delta: float, consuming: bool, weapon_cost: float = 0.0) -> void:
	if _robot_data == null:
		return
	var legs_cost: float = _cfg.get("energy_empty_penalty", 0.6) * 0.5
	if consuming:
		_robot_data.current_energy -= (legs_cost + weapon_cost) * delta
	_robot_data.current_energy += _robot_data.energy_regen * delta
	_robot_data.current_energy = clamp(_robot_data.current_energy, 0.0, _robot_data.max_energy)
	_robot_data.is_energy_empty = _robot_data.current_energy <= 0.0

func process_heat(delta: float, heat_input: float = 0.0) -> void:
	if _robot_data == null:
		return
	_robot_data.current_heat += heat_input * delta
	_robot_data.current_heat -= _robot_data.heat_dissipation * delta
	_robot_data.current_heat = clamp(_robot_data.current_heat, 0.0, _robot_data.max_heat)
	_robot_data.is_overheated = _robot_data.current_heat >= _robot_data.max_heat

func apply_knockback(impulse: Vector3) -> void:
	if _body:
		_body.apply_central_impulse(impulse)
