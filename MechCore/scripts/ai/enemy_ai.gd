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
