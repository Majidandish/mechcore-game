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
