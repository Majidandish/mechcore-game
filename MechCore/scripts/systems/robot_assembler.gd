class_name RobotAssembler
extends Node

## Instantiates a full robot scene from a RobotData resource.
## Returns a ready-to-use Node3D robot.

const PART_SCENE_MAP := {
	"core_light_v1":  "res://scenes/parts/core_light.tscn",
	"core_heavy_v1":  "res://scenes/parts/core_heavy.tscn",
	"legs_biped_v1":  "res://scenes/parts/legs_biped.tscn",
	"legs_spider_v1": "res://scenes/parts/legs_spider.tscn",
	"legs_tank_v1":   "res://scenes/parts/legs_tank.tscn",
	"arm_light_v1":   "res://scenes/parts/arm_light.tscn",
	"arm_heavy_v1":   "res://scenes/parts/arm_heavy.tscn",
	"laser_mk1":      "res://scenes/weapons/laser_mk1.tscn",
	"cannon_mk1":     "res://scenes/weapons/cannon_mk1.tscn",
	"minigun_mk1":    "res://scenes/weapons/minigun_mk1.tscn",
	"head_sensor_v1": "res://scenes/parts/head_sensor.tscn"
}

func assemble(robot_data: RobotData, is_player: bool = true) -> Node3D:
	## Load the base robot scene
	var robot_scene: PackedScene = load("res://scenes/robot/robot_base.tscn")
	if robot_scene == null:
		push_error("RobotAssembler: robot_base.tscn not found")
		return null

	var robot: Node3D = robot_scene.instantiate()
	robot.set_meta("robot_data", robot_data)
	robot.set_meta("is_player", is_player)

	## Attach core
	_attach_part(robot, robot_data.core_id, "SocketCore")

	## Attach legs
	_attach_part(robot, robot_data.legs_id, "SocketLegs")

	## Attach arms
	_attach_part(robot, robot_data.arm_left_id,  "SocketArmLeft")
	_attach_part(robot, robot_data.arm_right_id, "SocketArmRight")

	## Attach weapon
	_attach_part(robot, robot_data.weapon_id, "SocketWeapon")

	## Attach head if present
	if robot_data.head_id != "":
		_attach_part(robot, robot_data.head_id, "SocketHead")

	## Initialize physics component
	var physics_node := robot.get_node_or_null("RobotPhysics")
	if physics_node:
		var body := robot.get_node_or_null("Body") as RigidBody3D
		physics_node.initialize(robot_data, body)

	return robot

func _attach_part(robot: Node3D, part_id: String, socket_name: String) -> void:
	if part_id == "":
		return
	var socket: Node3D = robot.get_node_or_null(socket_name)
	if socket == null:
		push_warning("RobotAssembler: Socket '%s' not found on robot" % socket_name)
		return

	var path: String = PART_SCENE_MAP.get(part_id, "")
	if path == "":
		push_warning("RobotAssembler: No scene mapped for part '%s'" % part_id)
		return

	var scene: PackedScene = load(path)
	if scene == null:
		push_warning("RobotAssembler: Scene not found: %s" % path)
		return

	var part_node: Node3D = scene.instantiate()
	part_node.set_meta("part_id", part_id)
	part_node.set_meta("socket_slot", socket_name)
	socket.add_child(part_node)
