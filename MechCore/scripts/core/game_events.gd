class_name GameEvents
extends Node

## Central event bus — decouples all systems.
## Usage: GameEvents.part_destroyed.emit(node, "arm_left")

signal part_destroyed(robot: Node, part_slot: String)
signal part_damaged(robot: Node, part_slot: String, damage: float)
signal robot_destroyed(robot: Node)
signal robot_overheated(robot: Node)
signal robot_energy_empty(robot: Node)
signal match_started()
signal match_ended(winner: Node)
signal match_timer_tick(seconds_left: float)
signal build_saved(build_name: String)
signal build_loaded(robot_data: RobotData)
