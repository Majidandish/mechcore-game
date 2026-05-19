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
