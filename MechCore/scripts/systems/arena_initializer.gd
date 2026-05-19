class_name ArenaInitializer
extends Node

## Bootstraps the arena: assembles player + enemies, wires systems.

@onready var arena_manager: ArenaManager = $"../ArenaManager"
@onready var player_spawn:  Marker3D     = $"../SpawnPoints/PlayerSpawn"
@onready var enemy_spawn1:  Marker3D     = $"../SpawnPoints/EnemySpawn1"
@onready var enemy_spawn2:  Marker3D     = $"../SpawnPoints/EnemySpawn2"
@onready var camera_pivot:  Node3D       = $"../CameraPivot"
@onready var hud:           HUD          = $"../HUD"

var assembler:     RobotAssembler
var combat:        CombatSystem
var player_robot:  RobotController

func _ready() -> void:
	assembler = RobotAssembler.new()
	add_child(assembler)

	combat = get_node("/root/CombatSystem")

	## Build player robot from saved build or default
	var save_sys: SaveSystem = get_node("/root/SaveSystem")
	var builds := save_sys.list_builds()
	var player_data: RobotData
	if builds.size() > 0:
		player_data = save_sys.load_build(builds[0])
	else:
		player_data = _default_player_build()

	player_robot = assembler.assemble(player_data, true)
	player_robot.global_position = player_spawn.global_position
	get_parent().add_child(player_robot)
	combat.register_robot(player_robot)

	## Wire player input
	var input_node := PlayerInput.new()
	input_node.robot        = player_robot
	input_node.camera_pivot = camera_pivot
	player_robot.add_child(input_node)

	## Make camera follow player
	camera_pivot.get_parent().remove_child(camera_pivot)
	player_robot.add_child(camera_pivot)
	camera_pivot.position = Vector3(0, 3, 0)

	## Bind HUD
	hud.bind_robot(player_robot)

	## Spawn enemies
	var enemies: Array = []
	var enemy_spawns := [enemy_spawn1, enemy_spawn2]
	var enemy_builds := [_default_enemy_build("tank"), _default_enemy_build("spider")]

	for i in enemy_spawns.size():
		var edata := enemy_builds[i]
		var enemy := assembler.assemble(edata, false)
		enemy.global_position = enemy_spawns[i].global_position
		get_parent().add_child(enemy)
		combat.register_robot(enemy)

		var ai := EnemyAI.new()
		ai.archetype = edata.get_meta("archetype", "tank")
		enemy.add_child(ai)
		ai.initialize(enemy)
		ai.set_target(player_robot)
		enemies.append(enemy)

	## Start match
	arena_manager.start_match(player_robot, enemies)
	arena_manager.countdown_tick.connect(hud.show_countdown)

func _default_player_build() -> RobotData:
	var d         := RobotData.new()
	d.build_name   = "Default"
	d.core_id      = "core_light_v1"
	d.legs_id      = "legs_biped_v1"
	d.arm_left_id  = "arm_light_v1"
	d.arm_right_id = "arm_light_v1"
	d.weapon_id    = "laser_mk1"
	return d

func _default_enemy_build(archetype: String) -> RobotData:
	var d := RobotData.new()
	d.set_meta("archetype", archetype)
	match archetype:
		"tank":
			d.build_name   = "Tank Enemy"
			d.core_id      = "core_heavy_v1"
			d.legs_id      = "legs_tank_v1"
			d.arm_left_id  = "arm_heavy_v1"
			d.arm_right_id = "arm_heavy_v1"
			d.weapon_id    = "cannon_mk1"
		"spider":
			d.build_name   = "Spider Enemy"
			d.core_id      = "core_light_v1"
			d.legs_id      = "legs_spider_v1"
			d.arm_left_id  = "arm_light_v1"
			d.arm_right_id = "arm_light_v1"
			d.weapon_id    = "minigun_mk1"
	return d
